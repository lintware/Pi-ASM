#include "pi_metal.h"
#include <pthread.h>
#include <sched.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

typedef struct {
    const pm_subagent_spec_t *spec;
    pm_subagent_result_t *res;
    pm_abort_signal_t *signal;
    _Atomic(size_t) *remaining;
    _Atomic(size_t) *active;
    size_t max_concurrency;
    pthread_mutex_t *done_mu;
    pthread_cond_t *done_cv;
} subagent_job_t;

typedef struct {
    pm_subagent_pool_t *pool;
    size_t worker_id;
} worker_arg_t;

struct pm_subagent_pool {
    size_t worker_count;
    pthread_t *threads;
    worker_arg_t *wargs;
    pm_ws_deque_t *deques;
    pm_mpmc_ring_t global_q;
    pm_slab_t job_slab;
    _Atomic(bool) shutdown;
    _Atomic(uint64_t) queued_hint;
    pthread_mutex_t wake_mu;
    pthread_cond_t wake_cv;
};

static void execute_subagent_job(subagent_job_t *job) {
    pm_subagent_result_t *res = job->res;
    const pm_subagent_spec_t *spec = job->spec;
    res->id = spec->id;
    res->start_ticks = pm_cntvct();

    if (pm_is_aborted(job->signal)) {
        atomic_store_explicit(&res->status, PM_SUB_ABORTED, memory_order_release);
        res->end_ticks = pm_cntvct();
        return;
    }

    atomic_store_explicit(&res->status, PM_SUB_RUNNING, memory_order_release);

    pm_agent_config_t cfg;
    memset(&cfg, 0, sizeof(cfg));
    cfg.cwd = spec->cwd ? spec->cwd : ".";
    cfg.stream_fn = spec->stream_fn;
    cfg.stream_ctx = spec->stream_ctx;
    cfg.tool_execution = PM_TOOL_EXEC_PARALLEL;

    pm_agent_t agent;
    pm_agent_init(&agent, &cfg);
    for (size_t i = 0; i < spec->extra_tool_count; i++) {
        pm_tool_registry_add(&agent.tools, spec->extra_tools[i]);
    }
    if (pm_is_aborted(job->signal)) {
        pm_agent_abort(&agent);
    }

    int rc = pm_agent_prompt_text(&agent, spec->prompt ? spec->prompt : "");
    uint64_t end_t = pm_cntvct();
    res->end_ticks = end_t;

    if (pm_is_aborted(job->signal)) {
        atomic_store_explicit(&res->status, PM_SUB_ABORTED, memory_order_release);
    } else if (rc != 0 || agent.error_message != NULL) {
        atomic_store_explicit(&res->status, PM_SUB_FAILED, memory_order_release);
        res->error = strdup(agent.error_message ? agent.error_message : "subagent failed");
    } else {
        atomic_store_explicit(&res->status, PM_SUB_COMPLETED, memory_order_release);
        for (size_t i = agent.msg_count; i > 0; i--) {
            if (agent.messages[i - 1].role == PM_ROLE_ASSISTANT) {
                res->output = strndup(agent.messages[i - 1].text ? agent.messages[i - 1].text : "", agent.messages[i - 1].text_len);
                res->output_len = agent.messages[i - 1].text_len;
                break;
            }
        }
    }

    uint32_t turns = 0;
    uint32_t tcalls = 0;
    for (size_t i = 0; i < agent.msg_count; i++) {
        if (agent.messages[i].role == PM_ROLE_ASSISTANT) {
            turns++;
            tcalls += (uint32_t)agent.messages[i].tool_call_count;
        }
    }
    res->turns = turns;
    res->tool_calls = tcalls;
    res->tokens = pm_estimate_context_tokens(agent.messages, agent.msg_count);
    pm_agent_destroy(&agent);
}

static bool try_pop_any(pm_subagent_pool_t *pool, size_t wid, uint64_t *out_ptr) {
    if (pm_ws_pop(&pool->deques[wid], out_ptr)) return true;
    if (pm_mpmc_pop(&pool->global_q, out_ptr)) return true;
    for (size_t i = 1; i < pool->worker_count; i++) {
        size_t victim = (wid + i) % pool->worker_count;
        if (pm_ws_steal(&pool->deques[victim], out_ptr)) return true;
    }
    return false;
}

static void *pool_worker_main(void *arg) {
    worker_arg_t *wa = (worker_arg_t *)arg;
    pm_subagent_pool_t *pool = wa->pool;
    size_t wid = wa->worker_id;

    for (;;) {
        uint64_t raw = 0;
        if (try_pop_any(pool, wid, &raw)) {
            atomic_fetch_sub_explicit(&pool->queued_hint, 1, memory_order_relaxed);
            subagent_job_t *job = (subagent_job_t *)(uintptr_t)raw;
            if (job->max_concurrency > 0) {
                while (!pm_is_aborted(job->signal)) {
                    size_t cur = atomic_load_explicit(job->active, memory_order_acquire);
                    if (cur < job->max_concurrency &&
                        atomic_compare_exchange_weak_explicit(job->active, &cur, cur + 1, memory_order_acq_rel, memory_order_relaxed)) {
                        break;
                    }
                    sched_yield();
                }
                if (pm_is_aborted(job->signal)) {
                    job->res->id = job->spec->id;
                    atomic_store_explicit(&job->res->status, PM_SUB_ABORTED, memory_order_release);
                    job->res->start_ticks = pm_cntvct();
                    job->res->end_ticks = job->res->start_ticks;
                } else {
                    execute_subagent_job(job);
                    atomic_fetch_sub_explicit(job->active, 1, memory_order_release);
                }
            } else {
                execute_subagent_job(job);
            }
            size_t prev = atomic_fetch_sub_explicit(job->remaining, 1, memory_order_acq_rel);
            pthread_mutex_t *dmu = job->done_mu;
            pthread_cond_t *dcv = job->done_cv;
            pm_slab_free(&pool->job_slab, job);
            if (prev == 1) {
                pthread_mutex_lock(dmu);
                pthread_cond_broadcast(dcv);
                pthread_mutex_unlock(dmu);
            }
            continue;
        }

        if (atomic_load_explicit(&pool->shutdown, memory_order_acquire)) break;

        pthread_mutex_lock(&pool->wake_mu);
        if (!atomic_load_explicit(&pool->shutdown, memory_order_acquire) &&
            atomic_load_explicit(&pool->queued_hint, memory_order_acquire) == 0) {
            pthread_cond_wait(&pool->wake_cv, &pool->wake_mu);
        }
        pthread_mutex_unlock(&pool->wake_mu);
    }
    return NULL;
}

pm_subagent_pool_t *pm_subagent_pool_create(size_t worker_threads) {
    if (worker_threads == 0) {
        long n = sysconf(_SC_NPROCESSORS_ONLN);
        worker_threads = n > 0 ? (size_t)n : 4u;
        if (worker_threads > 16u) worker_threads = 16u;
    }
    void *pmem = NULL;
    if (posix_memalign(&pmem, PM_CACHELINE, sizeof(pm_subagent_pool_t)) != 0) return NULL;
    pm_subagent_pool_t *pool = (pm_subagent_pool_t *)pmem;
    memset(pool, 0, sizeof(*pool));
    pool->worker_count = worker_threads;
    pool->threads = (pthread_t *)calloc(worker_threads, sizeof(pthread_t));
    pool->wargs = (worker_arg_t *)calloc(worker_threads, sizeof(worker_arg_t));
    void *dmem = NULL;
    if (posix_memalign(&dmem, PM_CACHELINE, worker_threads * sizeof(pm_ws_deque_t)) != 0) {
        free(pool->threads);
        free(pool->wargs);
        free(pool);
        return NULL;
    }
    pool->deques = (pm_ws_deque_t *)dmem;
    for (size_t i = 0; i < worker_threads; i++) {
        pm_ws_init(&pool->deques[i], 4096);
    }
    pm_mpmc_init(&pool->global_q, 16384);
    pm_slab_init(&pool->job_slab, sizeof(subagent_job_t), 16384);
    atomic_store_explicit(&pool->shutdown, false, memory_order_release);
    atomic_store_explicit(&pool->queued_hint, 0, memory_order_release);
    pthread_mutex_init(&pool->wake_mu, NULL);
    pthread_cond_init(&pool->wake_cv, NULL);

    for (size_t i = 0; i < worker_threads; i++) {
        pool->wargs[i].pool = pool;
        pool->wargs[i].worker_id = i;
        pthread_create(&pool->threads[i], NULL, pool_worker_main, &pool->wargs[i]);
    }
    return pool;
}

void pm_subagent_pool_destroy(pm_subagent_pool_t *pool) {
    if (!pool) return;
    atomic_store_explicit(&pool->shutdown, true, memory_order_release);
    pthread_mutex_lock(&pool->wake_mu);
    pthread_cond_broadcast(&pool->wake_cv);
    pthread_mutex_unlock(&pool->wake_mu);
    for (size_t i = 0; i < pool->worker_count; i++) {
        pthread_join(pool->threads[i], NULL);
        pm_ws_destroy(&pool->deques[i]);
    }
    pm_mpmc_destroy(&pool->global_q);
    pm_slab_destroy(&pool->job_slab);
    pthread_mutex_destroy(&pool->wake_mu);
    pthread_cond_destroy(&pool->wake_cv);
    free(pool->deques);
    free(pool->threads);
    free(pool->wargs);
    free(pool);
}

int pm_subagent_run_batch(
    pm_subagent_pool_t *pool,
    const pm_subagent_spec_t *specs,
    size_t count,
    size_t max_concurrency,
    pm_abort_signal_t *signal,
    pm_subagent_result_t *results_out)
{
    if (!pool || !results_out) return -1;
    if (count == 0) return 0;

    memset(results_out, 0, count * sizeof(pm_subagent_result_t));
    if (pm_is_aborted(signal)) {
        uint64_t now = pm_cntvct();
        for (size_t i = 0; i < count; i++) {
            results_out[i].id = specs[i].id;
            atomic_store_explicit(&results_out[i].status, PM_SUB_ABORTED, memory_order_release);
            results_out[i].start_ticks = now;
            results_out[i].end_ticks = now;
        }
        return 0;
    }

    _Atomic(size_t) remaining;
    _Atomic(size_t) active;
    atomic_store_explicit(&remaining, count, memory_order_release);
    atomic_store_explicit(&active, 0, memory_order_release);
    pthread_mutex_t done_mu = PTHREAD_MUTEX_INITIALIZER;
    pthread_cond_t done_cv = PTHREAD_COND_INITIALIZER;

    for (size_t i = 0; i < count; i++) {
        atomic_store_explicit(&results_out[i].status, PM_SUB_PENDING, memory_order_release);
        subagent_job_t *job = NULL;
        while ((job = (subagent_job_t *)pm_slab_alloc(&pool->job_slab)) == NULL) {
            pthread_mutex_lock(&pool->wake_mu);
            pthread_cond_broadcast(&pool->wake_cv);
            pthread_mutex_unlock(&pool->wake_mu);
            sched_yield();
        }
        job->spec = &specs[i];
        job->res = &results_out[i];
        job->signal = signal;
        job->remaining = &remaining;
        job->active = &active;
        job->max_concurrency = max_concurrency;
        job->done_mu = &done_mu;
        job->done_cv = &done_cv;

        while (!pm_mpmc_push(&pool->global_q, (uint64_t)(uintptr_t)job)) {
            pthread_mutex_lock(&pool->wake_mu);
            pthread_cond_broadcast(&pool->wake_cv);
            pthread_mutex_unlock(&pool->wake_mu);
            sched_yield();
        }
        atomic_fetch_add_explicit(&pool->queued_hint, 1, memory_order_release);
    }

    pthread_mutex_lock(&pool->wake_mu);
    pthread_cond_broadcast(&pool->wake_cv);
    pthread_mutex_unlock(&pool->wake_mu);

    pthread_mutex_lock(&done_mu);
    while (atomic_load_explicit(&remaining, memory_order_acquire) > 0) {
        pthread_cond_wait(&done_cv, &done_mu);
    }
    pthread_mutex_unlock(&done_mu);
    pthread_mutex_destroy(&done_mu);
    pthread_cond_destroy(&done_cv);
    return 0;
}

void pm_subagent_results_free(pm_subagent_result_t *results, size_t count) {
    if (!results) return;
    for (size_t i = 0; i < count; i++) {
        free(results[i].output);
        free(results[i].error);
    }
}
