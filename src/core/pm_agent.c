#include "pi_metal.h"
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

__attribute__((noinline))
static pm_message_t make_msg(pm_role_t role, const char *text, pm_stop_reason_t stop) {
    pm_message_t m;
    memset(&m, 0, sizeof(m));
    m.role = role;
    m.text = strdup(text ? text : "");
    m.text_len = strlen(m.text);
    m.stop_reason = stop;
    m.timestamp_ms = pm_now_ms();
    return m;
}

pm_message_t pm_msg_system(const char *text) { return make_msg(PM_ROLE_SYSTEM, text, PM_STOP_STOP); }
pm_message_t pm_msg_user(const char *text) { return make_msg(PM_ROLE_USER, text, PM_STOP_STOP); }
pm_message_t pm_msg_assistant(const char *text, pm_stop_reason_t stop) { return make_msg(PM_ROLE_ASSISTANT, text, stop); }

void pm_msg_add_tool_call(pm_message_t *m, const char *id, const char *name, const char *args_json) {
    m->tool_calls = (pm_tool_call_t *)realloc(m->tool_calls, (m->tool_call_count + 1) * sizeof(*m->tool_calls));
    pm_tool_call_t *tc = &m->tool_calls[m->tool_call_count++];
    tc->id = strdup(id ? id : "");
    tc->name = strdup(name ? name : "");
    tc->args_json = strdup(args_json ? args_json : "{}");
    tc->args_json_len = strlen(tc->args_json);
}

static char **clone_str_list(char *const *src, size_t n) {
    if (n == 0) return NULL;
    char **out = (char **)calloc(n, sizeof(char *));
    for (size_t i = 0; i < n; i++) out[i] = strdup(src[i]);
    return out;
}

static void free_str_list(char **arr, size_t n) {
    for (size_t i = 0; i < n; i++) free(arr[i]);
    free(arr);
}

static char *dup_opt(const char *s) { return s ? strdup(s) : NULL; }

pm_message_t pm_msg_clone(const pm_message_t *src) {
    pm_message_t m = *src;
    m.text = src->text ? strndup(src->text, src->text_len) : NULL;
    m.tool_call_id = dup_opt(src->tool_call_id);
    m.tool_name = dup_opt(src->tool_name);
    m.error_message = dup_opt(src->error_message);
    m.tool_calls = NULL;
    if (src->tool_call_count > 0) {
        m.tool_calls = (pm_tool_call_t *)calloc(src->tool_call_count, sizeof(*m.tool_calls));
        for (size_t i = 0; i < src->tool_call_count; i++) {
            m.tool_calls[i].id = strdup(src->tool_calls[i].id);
            m.tool_calls[i].name = strdup(src->tool_calls[i].name);
            m.tool_calls[i].args_json = strndup(src->tool_calls[i].args_json, src->tool_calls[i].args_json_len);
            m.tool_calls[i].args_json_len = src->tool_calls[i].args_json_len;
        }
    }
    m.tools_added = clone_str_list(src->tools_added, src->tools_added_count);
    m.tools_removed = clone_str_list(src->tools_removed, src->tools_removed_count);
    return m;
}

__attribute__((noinline))
void pm_msg_free(pm_message_t *m) {
    free(m->text);
    free(m->tool_call_id);
    free(m->tool_name);
    free(m->error_message);
    for (size_t i = 0; i < m->tool_call_count; i++) {
        free(m->tool_calls[i].id);
        free(m->tool_calls[i].name);
        free(m->tool_calls[i].args_json);
    }
    free(m->tool_calls);
    free_str_list(m->tools_added, m->tools_added_count);
    free_str_list(m->tools_removed, m->tools_removed_count);
    memset(m, 0, sizeof(*m));
}

static void emit_event(pm_agent_t *agent, const pm_agent_event_t *ev) {
    for (size_t i = 0; i < agent->listener_count; i++) {
        if (agent->listeners[i]) agent->listeners[i](ev, &agent->signal, agent->listener_ctxs[i]);
    }
}

__attribute__((noinline))
static void emit_simple(pm_agent_t *agent, pm_event_type_t type, const pm_message_t *msg) {
    pm_agent_event_t ev;
    memset(&ev, 0, sizeof(ev));
    ev.type = type;
    ev.message = msg;
    emit_event(agent, &ev);
}

static void agent_push_msg(pm_agent_t *agent, pm_message_t msg) {
    if (agent->msg_count == agent->msg_cap) {
        size_t ncap = agent->msg_cap ? agent->msg_cap * 2 : 16;
        agent->messages = (pm_message_t *)realloc(agent->messages, ncap * sizeof(*agent->messages));
        agent->msg_cap = ncap;
    }
    agent->messages[agent->msg_count++] = msg;
}

__attribute__((noinline))
static void push_and_emit_msg(pm_agent_t *agent, pm_message_t msg) {
    agent_push_msg(agent, msg);
    const pm_message_t *stored = &agent->messages[agent->msg_count - 1];
    emit_simple(agent, PM_EV_MESSAGE_START, stored);
    emit_simple(agent, PM_EV_MESSAGE_END, stored);
}

static void queue_push(pm_message_t **q, size_t *cnt, size_t *cap, pm_message_t msg) {
    if (*cnt == *cap) {
        size_t ncap = *cap ? (*cap) * 2 : 8;
        *q = (pm_message_t *)realloc(*q, ncap * sizeof(**q));
        *cap = ncap;
    }
    (*q)[(*cnt)++] = msg;
}

__attribute__((noinline))
static size_t queue_drain(pm_message_t **q, size_t *cnt, pm_queue_mode_t mode, pm_message_t **out) {
    if (*cnt == 0) {
        *out = NULL;
        return 0;
    }
    size_t take = (mode == PM_QUEUE_ALL) ? *cnt : 1;
    pm_message_t *res = (pm_message_t *)malloc(take * sizeof(*res));
    memcpy(res, *q, take * sizeof(*res));
    if (take < *cnt) memmove(*q, *q + take, (*cnt - take) * sizeof(*res));
    *cnt -= take;
    *out = res;
    return take;
}

static bool name_in_list(char *const *list, size_t n, const char *name) {
    for (size_t i = 0; i < n; i++) {
        if (strcmp(list[i], name) == 0) return true;
    }
    return false;
}

static void push_str_item(char ***arr, size_t *n, const char *s) {
    *arr = (char **)realloc(*arr, (*n + 1) * sizeof(char *));
    (*arr)[(*n)++] = strdup(s);
}

static void declare_tool_changes_if_needed(pm_agent_t *agent) {
    char **added = NULL, **removed = NULL;
    size_t added_n = 0, removed_n = 0;
    for (size_t i = 0; i < agent->tools.count; i++) {
        if (!name_in_list(agent->declared_tools, agent->declared_tool_count, agent->tools.tools[i].name)) {
            push_str_item(&added, &added_n, agent->tools.tools[i].name);
        }
    }
    for (size_t i = 0; i < agent->declared_tool_count; i++) {
        const char *dn = agent->declared_tools[i];
        if (!pm_tool_registry_find(&agent->tools, dn, strlen(dn))) push_str_item(&removed, &removed_n, dn);
    }
    if (!added_n && !removed_n) return;
    pm_message_t sys = pm_msg_system("");
    sys.tools_added = added;
    sys.tools_added_count = added_n;
    sys.tools_removed = removed;
    sys.tools_removed_count = removed_n;
    free_str_list(agent->declared_tools, agent->declared_tool_count);
    agent->declared_tools = (char **)calloc(agent->tools.count ? agent->tools.count : 1, sizeof(char *));
    agent->declared_tool_count = agent->tools.count;
    for (size_t i = 0; i < agent->tools.count; i++) agent->declared_tools[i] = strdup(agent->tools.tools[i].name);
    push_and_emit_msg(agent, sys);
}

void pm_agent_init(pm_agent_t *agent, const pm_agent_config_t *cfg) {
    memset(agent, 0, sizeof(*agent));
    if (cfg) agent->cfg = *cfg;
    if (!agent->cfg.cwd) agent->cfg.cwd = ".";
    if (agent->cfg.tool_execution == PM_TOOL_EXEC_DEFAULT) agent->cfg.tool_execution = PM_TOOL_EXEC_PARALLEL;
    pm_tool_registry_init(&agent->tools);
    pm_abort_init(&agent->signal);
    atomic_store_explicit(&agent->is_streaming, false, memory_order_release);
    if (agent->cfg.system_prompt && agent->cfg.system_prompt[0]) {
        pm_message_t sys = pm_msg_system(agent->cfg.system_prompt);
        sys.timestamp_ms = 0;
        agent_push_msg(agent, sys);
    }
}

void pm_agent_destroy(pm_agent_t *agent) {
    pm_tool_registry_destroy(&agent->tools);
    for (size_t i = 0; i < agent->msg_count; i++) pm_msg_free(&agent->messages[i]);
    free(agent->messages);
    pm_agent_clear_queues(agent);
    free(agent->steering_q);
    free(agent->followup_q);
    free_str_list(agent->declared_tools, agent->declared_tool_count);
    for (size_t i = 0; i < agent->tool_gate_count; i++) free(agent->tool_gates[i]);
    free(agent->tool_gates);
    free(agent->error_message);
    memset(agent, 0, sizeof(*agent));
}

int pm_agent_subscribe(pm_agent_t *agent, pm_event_listener_fn fn, void *ctx) {
    for (size_t i = 0; i < 16; i++) {
        if (i >= agent->listener_count || agent->listeners[i] == NULL) {
            agent->listeners[i] = fn;
            agent->listener_ctxs[i] = ctx;
            if (i >= agent->listener_count) agent->listener_count = i + 1;
            return (int)i;
        }
    }
    return -1;
}

void pm_agent_unsubscribe(pm_agent_t *agent, int sub_id) {
    if (sub_id < 0 || (size_t)sub_id >= agent->listener_count) return;
    agent->listeners[sub_id] = NULL;
    agent->listener_ctxs[sub_id] = NULL;
}

void pm_agent_steer(pm_agent_t *agent, pm_message_t msg) {
    queue_push(&agent->steering_q, &agent->steering_count, &agent->steering_cap, msg);
}

void pm_agent_follow_up(pm_agent_t *agent, pm_message_t msg) {
    queue_push(&agent->followup_q, &agent->followup_count, &agent->followup_cap, msg);
}

void pm_agent_clear_queues(pm_agent_t *agent) {
    for (size_t i = 0; i < agent->steering_count; i++) pm_msg_free(&agent->steering_q[i]);
    agent->steering_count = 0;
    for (size_t i = 0; i < agent->followup_count; i++) pm_msg_free(&agent->followup_q[i]);
    agent->followup_count = 0;
}

void pm_agent_abort(pm_agent_t *agent) { pm_abort_trigger(&agent->signal); }

int pm_agent_reset(pm_agent_t *agent) {
    if (atomic_load_explicit(&agent->is_streaming, memory_order_acquire)) return -1;
    pm_message_t baseline;
    bool has_base = (agent->msg_count > 0 && agent->messages[0].role == PM_ROLE_SYSTEM);
    if (has_base) baseline = pm_msg_clone(&agent->messages[0]);
    for (size_t i = 0; i < agent->msg_count; i++) pm_msg_free(&agent->messages[i]);
    agent->msg_count = 0;
    if (has_base) agent_push_msg(agent, baseline);
    free(agent->error_message);
    agent->error_message = NULL;
    pm_agent_clear_queues(agent);
    return 0;
}

typedef struct {
    pm_agent_t *agent;
    const pm_tool_call_t *tc;
    _Atomic(bool) settled;
    pthread_mutex_t *emit_lock;
} tool_update_gate_t;

__attribute__((noinline))
static void opt_lock(pthread_mutex_t *m, bool lk) {
    if (!m) return;
    if (lk) pthread_mutex_lock(m);
    else pthread_mutex_unlock(m);
}

static void guarded_tool_update(const pm_tool_result_t *partial, void *vctx) {
    tool_update_gate_t *g = (tool_update_gate_t *)vctx;
    if (atomic_load_explicit(&g->settled, memory_order_acquire)) return;
    opt_lock(g->emit_lock, true);
    if (!atomic_load_explicit(&g->settled, memory_order_acquire)) {
        pm_agent_event_t ev = { .type = PM_EV_TOOL_EXEC_UPDATE, .tool_call_id = g->tc->id, .tool_name = g->tc->name, .tool_result = partial };
        emit_event(g->agent, &ev);
    }
    opt_lock(g->emit_lock, false);
}

__attribute__((noinline))
static void emit_tool_ev(pm_agent_t *agent, pm_event_type_t type, const pm_tool_call_t *tc, const pm_tool_result_t *res) {
    pm_agent_event_t ev;
    memset(&ev, 0, sizeof(ev));
    ev.type = type;
    ev.tool_call_id = tc->id;
    ev.tool_name = tc->name;
    if (res) {
        ev.tool_result = res;
        ev.is_error = res->is_error;
        ev.duration_ms = res->duration_ms;
        ev.has_duration = res->has_duration;
    }
    emit_event(agent, &ev);
}

typedef struct {
    pm_agent_t *agent;
    const pm_tool_call_t *tc;
    const pm_tool_def_t *tool;
    pm_arena_t arena;
    pm_json_val_t *args;
    pm_tool_result_t result;
    bool immediate, spawned;
    pthread_t thread;
    pthread_mutex_t *emit_lock;
} prepared_call_t;

__attribute__((noinline))
static void prepare_one_call(pm_agent_t *agent, const pm_tool_call_t *tc, bool truncated_stop, prepared_call_t *out) {
    memset(out, 0, sizeof(*out));
    out->agent = agent;
    out->tc = tc;
    pm_arena_init(&out->arena, 65536);

    char msg[256];
    const char *emsg = NULL;
    bool term = false;
    if (truncated_stop) { snprintf(msg, sizeof(msg), "Tool \"%s\" skipped: output token limit", tc->name); emsg = msg; goto fail; }
    if (pm_is_aborted(&agent->signal)) { emsg = "Operation aborted"; goto fail; }
    const pm_tool_def_t *tool = pm_tool_registry_find(&agent->tools, tc->name, strlen(tc->name));
    if (!tool) {
        emsg = agent->cfg.missing_tool_error ? agent->cfg.missing_tool_error(tc->name, agent->cfg.hooks_ctx) : NULL;
        if (!emsg) { snprintf(msg, sizeof(msg), "Tool %s not found", tc->name); emsg = msg; }
        goto fail;
    }
    const char *perr = NULL;
    pm_json_val_t *parsed = pm_json_parse(&out->arena, tc->args_json, tc->args_json_len, &perr);
    if (!parsed || parsed->type != PM_JSON_OBJECT) { emsg = perr ? perr : "Invalid tool arguments JSON"; goto fail; }
    if (tool->prepare_args) parsed = tool->prepare_args(&out->arena, parsed);
    for (size_t i = 0; i < tool->required_count; i++) {
        if (!pm_json_obj_get(parsed, tool->required_fields[i])) {
            snprintf(msg, sizeof(msg), "Missing required argument: %s", tool->required_fields[i]);
            emsg = msg;
            goto fail;
        }
    }
    if (agent->cfg.before_tool_call) {
        pm_before_tool_res_t b = agent->cfg.before_tool_call(tc, parsed, &agent->signal, agent->cfg.hooks_ctx);
        if (pm_is_aborted(&agent->signal) || b.block) {
            emsg = pm_is_aborted(&agent->signal) ? "Operation aborted" : (b.reason ? b.reason : "Tool blocked");
            term = b.terminate;
            goto fail;
        }
    }
    out->tool = tool;
    out->args = parsed;
    return;
fail:
    out->immediate = true;
    out->result = pm_tool_result_err(emsg);
    out->result.terminate = term;
}

static void execute_and_finalize_call(prepared_call_t *pc) {
    if (pm_is_aborted(&pc->agent->signal)) {
        pc->result = pm_tool_result_err("Operation aborted");
    } else {
        tool_update_gate_t *gate = (tool_update_gate_t *)calloc(1, sizeof(*gate));
        gate->agent = pc->agent;
        gate->tc = pc->tc;
        gate->emit_lock = pc->emit_lock;
        opt_lock(pc->emit_lock, true);
        pc->agent->tool_gates = (void **)realloc(pc->agent->tool_gates, (pc->agent->tool_gate_count + 1) * sizeof(void *));
        pc->agent->tool_gates[pc->agent->tool_gate_count++] = gate;
        opt_lock(pc->emit_lock, false);
        uint64_t t0 = pm_cntvct();
        pc->result = pc->tool->execute(pc->tc->id, pc->args, pc->agent->cfg.cwd, &pc->agent->signal, guarded_tool_update, gate, pc->tool->user_data);
        uint64_t t1 = pm_cntvct();
        atomic_store_explicit(&gate->settled, true, memory_order_release);
        pc->result.duration_ms = pm_ticks_to_ms(t1 - t0);
        pc->result.has_duration = true;
        if (pc->agent->cfg.after_tool_call) {
            pm_after_tool_res_t a = pc->agent->cfg.after_tool_call(pc->tc, &pc->result, &pc->agent->signal, pc->agent->cfg.hooks_ctx);
            if (a.override_content) {
                free(pc->result.text);
                pc->result.text = strdup(a.content ? a.content : "");
                pc->result.text_len = strlen(pc->result.text);
            }
            if (a.override_is_error) pc->result.is_error = a.is_error;
            if (a.override_terminate) pc->result.terminate = a.terminate;
            if (a.override_usage) { pc->result.has_usage = true; pc->result.usage_total = a.usage_total; }
        }
    }
    opt_lock(pc->emit_lock, true);
    emit_tool_ev(pc->agent, PM_EV_TOOL_EXEC_END, pc->tc, &pc->result);
    opt_lock(pc->emit_lock, false);
}

static void *parallel_tool_worker(void *arg) {
    execute_and_finalize_call((prepared_call_t *)arg);
    return NULL;
}

__attribute__((noinline))
static pm_message_t make_tool_result_msg(const pm_tool_call_t *tc, const pm_tool_result_t *res) {
    pm_message_t m;
    memset(&m, 0, sizeof(m));
    m.role = PM_ROLE_TOOL_RESULT;
    m.tool_call_id = strdup(tc->id);
    m.tool_name = strdup(tc->name);
    m.text = strndup(res->text ? res->text : "", res->text_len);
    m.text_len = res->text_len;
    m.is_error = res->is_error;
    m.duration_ms = res->duration_ms;
    m.has_duration = res->has_duration;
    if (res->has_usage) m.usage.total_tokens = res->usage_total;
    m.timestamp_ms = pm_now_ms();
    return m;
}

typedef struct {
    pm_agent_t *agent;
    pm_message_t *partial;
} delta_ctx_t;

static void on_stream_delta(const char *delta, size_t len, void *vctx) {
    delta_ctx_t *dc = (delta_ctx_t *)vctx;
    char *nt = (char *)realloc(dc->partial->text, dc->partial->text_len + len + 1);
    if (!nt) return;
    memcpy(nt + dc->partial->text_len, delta, len);
    dc->partial->text_len += len;
    nt[dc->partial->text_len] = '\0';
    dc->partial->text = nt;
    pm_agent_event_t ev = { .type = PM_EV_MESSAGE_UPDATE, .message = dc->partial, .delta_text = delta };
    emit_event(dc->agent, &ev);
}

__attribute__((noinline))
static int finish_agent_loop(pm_agent_t *agent) {
    emit_simple(agent, PM_EV_AGENT_END, NULL);
    atomic_store_explicit(&agent->is_streaming, false, memory_order_release);
    return 0;
}

static int run_loop_core(pm_agent_t *agent, bool emit_initial_prompts, const pm_message_t *prompts, size_t prompt_count) {
    atomic_store_explicit(&agent->is_streaming, true, memory_order_release);
    pm_abort_init(&agent->signal);
    free(agent->error_message);
    agent->error_message = NULL;

    emit_simple(agent, PM_EV_AGENT_START, NULL);
    emit_simple(agent, PM_EV_TURN_START, NULL);
    declare_tool_changes_if_needed(agent);

    if (emit_initial_prompts) {
        for (size_t i = 0; i < prompt_count; i++) push_and_emit_msg(agent, pm_msg_clone(&prompts[i]));
    }

    pm_message_t *pending = NULL;
    size_t pending_count = queue_drain(&agent->steering_q, &agent->steering_count, agent->cfg.steering_mode, &pending);
    bool first_turn = true, explicit_cont = false;

    for (;;) {
        bool has_more_tools = true;
        while (has_more_tools || pending_count > 0) {
            if (!first_turn) emit_simple(agent, PM_EV_TURN_START, NULL);
            first_turn = false;
            declare_tool_changes_if_needed(agent);
            for (size_t i = 0; i < pending_count; i++) push_and_emit_msg(agent, pending[i]);
            free(pending);
            pending = NULL;
            pending_count = 0;

            pm_message_t *llm_msgs = NULL;
            const pm_message_t *call_msgs = agent->messages;
            size_t call_count = agent->msg_count;
            bool need_copy = (agent->cfg.transform_context != NULL || agent->cfg.filter_llm_message != NULL);
            for (size_t i = 0; !need_copy && i < agent->msg_count; i++) if (agent->messages[i].role == PM_ROLE_CUSTOM) need_copy = true;
            if (need_copy) {
                llm_msgs = (pm_message_t *)calloc(agent->msg_count ? agent->msg_count : 1, sizeof(*llm_msgs));
                size_t lc = agent->msg_count;
                for (size_t i = 0; i < lc; i++) llm_msgs[i] = pm_msg_clone(&agent->messages[i]);
                if (agent->cfg.transform_context) {
                    size_t kept = agent->cfg.transform_context(llm_msgs, lc, &agent->signal, agent->cfg.hooks_ctx);
                    for (size_t i = kept; i < lc; i++) pm_msg_free(&llm_msgs[i]);
                    lc = kept;
                }
                call_count = 0;
                for (size_t i = 0; i < lc; i++) {
                    bool keep = agent->cfg.filter_llm_message ? agent->cfg.filter_llm_message(&llm_msgs[i], agent->cfg.hooks_ctx) : (llm_msgs[i].role != PM_ROLE_CUSTOM);
                    if (keep) { if (call_count != i) llm_msgs[call_count] = llm_msgs[i]; call_count++; }
                    else pm_msg_free(&llm_msgs[i]);
                }
                call_msgs = llm_msgs;
            }

            pm_message_t partial = pm_msg_assistant("", PM_STOP_STOP);
            emit_simple(agent, PM_EV_MESSAGE_START, &partial);
            delta_ctx_t dctx = { agent, &partial };
            pm_message_t assistant = agent->cfg.stream_fn
                ? agent->cfg.stream_fn(call_msgs, call_count, &agent->signal, on_stream_delta, &dctx, agent->cfg.stream_ctx)
                : pm_msg_assistant("mock response", PM_STOP_STOP);

            if (llm_msgs) {
                for (size_t i = 0; i < call_count; i++) pm_msg_free(&llm_msgs[i]);
                free(llm_msgs);
            }
            pm_msg_free(&partial);

            agent_push_msg(agent, assistant);
            size_t assistant_idx = agent->msg_count - 1;
            pm_message_t *stored_a = &agent->messages[assistant_idx];
            emit_simple(agent, PM_EV_MESSAGE_END, stored_a);

            if (stored_a->stop_reason == PM_STOP_ERROR || stored_a->stop_reason == PM_STOP_ABORTED) {
                if (stored_a->error_message) {
                    free(agent->error_message);
                    agent->error_message = strdup(stored_a->error_message);
                }
                if (agent->cfg.finish_turn) agent->cfg.finish_turn(stored_a, 0, &agent->signal, agent->cfg.hooks_ctx);
                emit_simple(agent, PM_EV_TURN_END, stored_a);
                return finish_agent_loop(agent);
            }

            size_t tc_count = stored_a->tool_call_count;
            has_more_tools = false;
            if (tc_count > 0) {
                bool trunc_stop = (stored_a->stop_reason == PM_STOP_LENGTH);
                bool run_seq = trunc_stop || (agent->cfg.tool_execution == PM_TOOL_EXEC_SEQUENTIAL) || (tc_count == 1);
                for (size_t i = 0; !run_seq && i < tc_count; i++) {
                    const pm_tool_call_t *tc = &agent->messages[assistant_idx].tool_calls[i];
                    const pm_tool_def_t *td = pm_tool_registry_find(&agent->tools, tc->name, strlen(tc->name));
                    if (td && td->exec_mode == PM_TOOL_EXEC_SEQUENTIAL) run_seq = true;
                }

                prepared_call_t *calls = (prepared_call_t *)calloc(tc_count, sizeof(*calls));
                pthread_mutex_t emit_lock = PTHREAD_MUTEX_INITIALIZER;
                bool all_terminate = !trunc_stop;

                for (size_t i = 0; i < tc_count; i++) {
                    const pm_tool_call_t *tc = &agent->messages[assistant_idx].tool_calls[i];
                    emit_tool_ev(agent, PM_EV_TOOL_EXEC_START, tc, NULL);
                    prepare_one_call(agent, tc, trunc_stop, &calls[i]);
                    if (!run_seq) calls[i].emit_lock = &emit_lock;
                    if (calls[i].immediate) emit_tool_ev(agent, PM_EV_TOOL_EXEC_END, tc, &calls[i].result);
                    else if (run_seq) execute_and_finalize_call(&calls[i]);
                }
                if (!run_seq) {
                    for (size_t i = 0; i < tc_count; i++) {
                        if (!calls[i].immediate) {
                            if (pthread_create(&calls[i].thread, NULL, parallel_tool_worker, &calls[i]) == 0) calls[i].spawned = true;
                            else execute_and_finalize_call(&calls[i]);
                        }
                    }
                    for (size_t i = 0; i < tc_count; i++) if (calls[i].spawned) pthread_join(calls[i].thread, NULL);
                }
                pthread_mutex_destroy(&emit_lock);
                for (size_t i = 0; i < tc_count; i++) {
                    const pm_tool_call_t *tc = &agent->messages[assistant_idx].tool_calls[i];
                    if (!calls[i].result.terminate) all_terminate = false;
                    push_and_emit_msg(agent, make_tool_result_msg(tc, &calls[i].result));
                    pm_tool_result_free(&calls[i].result);
                    pm_arena_destroy(&calls[i].arena);
                }
                has_more_tools = !all_terminate;
                free(calls);
            }

            pm_turn_decision_t dec = agent->cfg.finish_turn ? agent->cfg.finish_turn(&agent->messages[assistant_idx], tc_count, &agent->signal, agent->cfg.hooks_ctx) : PM_TURN_NORMAL;
            emit_simple(agent, PM_EV_TURN_END, &agent->messages[assistant_idx]);
            if (dec == PM_TURN_END) return finish_agent_loop(agent);
            explicit_cont = (dec == PM_TURN_CONTINUE);
            pending_count = queue_drain(&agent->steering_q, &agent->steering_count, agent->cfg.steering_mode, &pending);
            if (has_more_tools || pending_count > 0) explicit_cont = false;
        }

        pending_count = queue_drain(&agent->followup_q, &agent->followup_count, agent->cfg.follow_up_mode, &pending);
        if (pending_count > 0 || explicit_cont) {
            explicit_cont = false;
            continue;
        }
        break;
    }
    return finish_agent_loop(agent);
}

int pm_agent_prompt_messages(pm_agent_t *agent, const pm_message_t *msgs, size_t count) {
    if (atomic_load_explicit(&agent->is_streaming, memory_order_acquire)) return -1;
    return run_loop_core(agent, true, msgs, count);
}

int pm_agent_prompt_text(pm_agent_t *agent, const char *text) {
    pm_message_t u = pm_msg_user(text);
    int rc = pm_agent_prompt_messages(agent, &u, 1);
    pm_msg_free(&u);
    return rc;
}

int pm_agent_continue(pm_agent_t *agent) {
    if (atomic_load_explicit(&agent->is_streaming, memory_order_acquire)) return -1;
    if (agent->msg_count == 0) return -2;
    if (agent->messages[agent->msg_count - 1].role == PM_ROLE_ASSISTANT) {
        pm_message_t *q = NULL;
        size_t n = queue_drain(&agent->steering_q, &agent->steering_count, agent->cfg.steering_mode, &q);
        if (n == 0) n = queue_drain(&agent->followup_q, &agent->followup_count, agent->cfg.follow_up_mode, &q);
        if (n == 0) return -3;
        int rc = run_loop_core(agent, true, q, n);
        for (size_t i = 0; i < n; i++) pm_msg_free(&q[i]);
        free(q);
        return rc;
    }
    return run_loop_core(agent, false, NULL, 0);
}
