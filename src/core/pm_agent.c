#include "pi_metal.h"
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

pm_message_t pm_msg_system(const char *text) {
    pm_message_t m;
    memset(&m, 0, sizeof(m));
    m.role = PM_ROLE_SYSTEM;
    m.text = strdup(text ? text : "");
    m.text_len = strlen(m.text);
    m.timestamp_ms = pm_now_ms();
    return m;
}

pm_message_t pm_msg_user(const char *text) {
    pm_message_t m;
    memset(&m, 0, sizeof(m));
    m.role = PM_ROLE_USER;
    m.text = strdup(text ? text : "");
    m.text_len = strlen(m.text);
    m.timestamp_ms = pm_now_ms();
    return m;
}

pm_message_t pm_msg_assistant(const char *text, pm_stop_reason_t stop) {
    pm_message_t m;
    memset(&m, 0, sizeof(m));
    m.role = PM_ROLE_ASSISTANT;
    m.text = strdup(text ? text : "");
    m.text_len = strlen(m.text);
    m.stop_reason = stop;
    m.timestamp_ms = pm_now_ms();
    return m;
}

void pm_msg_add_tool_call(pm_message_t *m, const char *id, const char *name, const char *args_json) {
    size_t n = m->tool_call_count + 1;
    m->tool_calls = (pm_tool_call_t *)realloc(m->tool_calls, n * sizeof(pm_tool_call_t));
    pm_tool_call_t *tc = &m->tool_calls[m->tool_call_count++];
    tc->id = strdup(id ? id : "");
    tc->name = strdup(name ? name : "");
    tc->args_json = strdup(args_json ? args_json : "{}");
    tc->args_json_len = strlen(tc->args_json);
}

pm_message_t pm_msg_clone(const pm_message_t *src) {
    pm_message_t m;
    memset(&m, 0, sizeof(m));
    m.role = src->role;
    m.text = src->text ? strndup(src->text, src->text_len) : NULL;
    m.text_len = src->text_len;
    m.tool_call_id = src->tool_call_id ? strdup(src->tool_call_id) : NULL;
    m.tool_name = src->tool_name ? strdup(src->tool_name) : NULL;
    m.is_error = src->is_error;
    m.duration_ms = src->duration_ms;
    m.has_duration = src->has_duration;
    m.stop_reason = src->stop_reason;
    m.error_message = src->error_message ? strdup(src->error_message) : NULL;
    m.usage = src->usage;
    m.timestamp_ms = src->timestamp_ms;
    if (src->tool_call_count > 0) {
        m.tool_calls = (pm_tool_call_t *)calloc(src->tool_call_count, sizeof(pm_tool_call_t));
        m.tool_call_count = src->tool_call_count;
        for (size_t i = 0; i < src->tool_call_count; i++) {
            m.tool_calls[i].id = strdup(src->tool_calls[i].id);
            m.tool_calls[i].name = strdup(src->tool_calls[i].name);
            m.tool_calls[i].args_json = strndup(src->tool_calls[i].args_json, src->tool_calls[i].args_json_len);
            m.tool_calls[i].args_json_len = src->tool_calls[i].args_json_len;
        }
    }
    if (src->tools_added_count > 0) {
        m.tools_added = (char **)calloc(src->tools_added_count, sizeof(char *));
        m.tools_added_count = src->tools_added_count;
        for (size_t i = 0; i < src->tools_added_count; i++) m.tools_added[i] = strdup(src->tools_added[i]);
    }
    if (src->tools_removed_count > 0) {
        m.tools_removed = (char **)calloc(src->tools_removed_count, sizeof(char *));
        m.tools_removed_count = src->tools_removed_count;
        for (size_t i = 0; i < src->tools_removed_count; i++) m.tools_removed[i] = strdup(src->tools_removed[i]);
    }
    return m;
}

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
    for (size_t i = 0; i < m->tools_added_count; i++) free(m->tools_added[i]);
    free(m->tools_added);
    for (size_t i = 0; i < m->tools_removed_count; i++) free(m->tools_removed[i]);
    free(m->tools_removed);
    memset(m, 0, sizeof(*m));
}

static void emit_event(pm_agent_t *agent, const pm_agent_event_t *ev) {
    for (size_t i = 0; i < agent->listener_count; i++) {
        if (agent->listeners[i]) {
            agent->listeners[i](ev, &agent->signal, agent->listener_ctxs[i]);
        }
    }
}

static void agent_push_msg(pm_agent_t *agent, pm_message_t msg) {
    if (agent->msg_count == agent->msg_cap) {
        size_t ncap = agent->msg_cap ? agent->msg_cap * 2 : 16;
        agent->messages = (pm_message_t *)realloc(agent->messages, ncap * sizeof(pm_message_t));
        agent->msg_cap = ncap;
    }
    agent->messages[agent->msg_count++] = msg;
}

static void queue_push(pm_message_t **q, size_t *cnt, size_t *cap, pm_message_t msg) {
    if (*cnt == *cap) {
        size_t ncap = *cap ? (*cap) * 2 : 8;
        *q = (pm_message_t *)realloc(*q, ncap * sizeof(pm_message_t));
        *cap = ncap;
    }
    (*q)[(*cnt)++] = msg;
}

static size_t queue_drain(pm_message_t **q, size_t *cnt, pm_queue_mode_t mode, pm_message_t **out) {
    if (*cnt == 0) {
        *out = NULL;
        return 0;
    }
    size_t take = (mode == PM_QUEUE_ALL) ? *cnt : 1;
    pm_message_t *res = (pm_message_t *)malloc(take * sizeof(pm_message_t));
    memcpy(res, *q, take * sizeof(pm_message_t));
    if (take < *cnt) {
        memmove(*q, *q + take, (*cnt - take) * sizeof(pm_message_t));
    }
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

static void declare_tool_changes_if_needed(pm_agent_t *agent) {
    char **added = NULL;
    size_t added_n = 0;
    char **removed = NULL;
    size_t removed_n = 0;

    for (size_t i = 0; i < agent->tools.count; i++) {
        if (!name_in_list(agent->declared_tools, agent->declared_tool_count, agent->tools.tools[i].name)) {
            added = (char **)realloc(added, (added_n + 1) * sizeof(char *));
            added[added_n++] = strdup(agent->tools.tools[i].name);
        }
    }
    for (size_t i = 0; i < agent->declared_tool_count; i++) {
        if (!pm_tool_registry_find(&agent->tools, agent->declared_tools[i], strlen(agent->declared_tools[i]))) {
            removed = (char **)realloc(removed, (removed_n + 1) * sizeof(char *));
            removed[removed_n++] = strdup(agent->declared_tools[i]);
        }
    }

    if (added_n == 0 && removed_n == 0) return;

    pm_message_t sys = pm_msg_system("");
    sys.tools_added = added;
    sys.tools_added_count = added_n;
    sys.tools_removed = removed;
    sys.tools_removed_count = removed_n;

    for (size_t i = 0; i < agent->declared_tool_count; i++) free(agent->declared_tools[i]);
    free(agent->declared_tools);
    agent->declared_tool_count = agent->tools.count;
    agent->declared_tools = (char **)calloc(agent->tools.count ? agent->tools.count : 1, sizeof(char *));
    for (size_t i = 0; i < agent->tools.count; i++) {
        agent->declared_tools[i] = strdup(agent->tools.tools[i].name);
    }

    agent_push_msg(agent, sys);
    pm_agent_event_t ev1 = { .type = PM_EV_MESSAGE_START, .message = &agent->messages[agent->msg_count - 1] };
    pm_agent_event_t ev2 = { .type = PM_EV_MESSAGE_END, .message = &agent->messages[agent->msg_count - 1] };
    emit_event(agent, &ev1);
    emit_event(agent, &ev2);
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
    for (size_t i = 0; i < agent->steering_count; i++) pm_msg_free(&agent->steering_q[i]);
    free(agent->steering_q);
    for (size_t i = 0; i < agent->followup_count; i++) pm_msg_free(&agent->followup_q[i]);
    free(agent->followup_q);
    for (size_t i = 0; i < agent->declared_tool_count; i++) free(agent->declared_tools[i]);
    free(agent->declared_tools);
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

void pm_agent_abort(pm_agent_t *agent) {
    pm_abort_trigger(&agent->signal);
}

int pm_agent_reset(pm_agent_t *agent) {
    if (atomic_load_explicit(&agent->is_streaming, memory_order_acquire)) {
        return -1;
    }
    pm_message_t baseline;
    bool has_base = false;
    if (agent->msg_count > 0 && agent->messages[0].role == PM_ROLE_SYSTEM) {
        baseline = pm_msg_clone(&agent->messages[0]);
        has_base = true;
    }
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

static void guarded_tool_update(const pm_tool_result_t *partial, void *vctx) {
    tool_update_gate_t *g = (tool_update_gate_t *)vctx;
    if (atomic_load_explicit(&g->settled, memory_order_acquire)) return;
    if (g->emit_lock) pthread_mutex_lock(g->emit_lock);
    if (!atomic_load_explicit(&g->settled, memory_order_acquire)) {
        pm_agent_event_t ev = {
            .type = PM_EV_TOOL_EXEC_UPDATE,
            .tool_call_id = g->tc->id,
            .tool_name = g->tc->name,
            .tool_result = partial
        };
        emit_event(g->agent, &ev);
    }
    if (g->emit_lock) pthread_mutex_unlock(g->emit_lock);
}

typedef struct {
    pm_agent_t *agent;
    const pm_tool_call_t *tc;
    const pm_tool_def_t *tool;
    pm_arena_t arena;
    pm_json_val_t *args;
    pm_tool_result_t result;
    bool immediate;
    pthread_mutex_t *emit_lock;
} prepared_call_t;

static void prepare_one_call(pm_agent_t *agent, const pm_tool_call_t *tc, prepared_call_t *out) {
    memset(out, 0, sizeof(*out));
    out->agent = agent;
    out->tc = tc;
    pm_arena_init(&out->arena, 65536);

    if (pm_is_aborted(&agent->signal)) {
        out->immediate = true;
        out->result = pm_tool_result_err("Operation aborted");
        return;
    }

    const pm_tool_def_t *tool = pm_tool_registry_find(&agent->tools, tc->name, strlen(tc->name));
    if (!tool) {
        out->immediate = true;
        const char *custom_err = agent->cfg.missing_tool_error ? agent->cfg.missing_tool_error(tc->name, agent->cfg.hooks_ctx) : NULL;
        if (custom_err) {
            out->result = pm_tool_result_err(custom_err);
        } else {
            char msg[256];
            snprintf(msg, sizeof(msg), "Tool %s not found", tc->name);
            out->result = pm_tool_result_err(msg);
        }
        return;
    }

    const char *perr = NULL;
    pm_json_val_t *parsed = pm_json_parse(&out->arena, tc->args_json, tc->args_json_len, &perr);
    if (!parsed || parsed->type != PM_JSON_OBJECT) {
        out->immediate = true;
        out->result = pm_tool_result_err(perr ? perr : "Invalid tool arguments JSON");
        return;
    }

    if (tool->prepare_args) {
        parsed = tool->prepare_args(&out->arena, parsed);
    }

    for (size_t i = 0; i < tool->required_count; i++) {
        if (!pm_json_obj_get(parsed, tool->required_fields[i])) {
            char msg[256];
            snprintf(msg, sizeof(msg), "Missing required argument: %s", tool->required_fields[i]);
            out->immediate = true;
            out->result = pm_tool_result_err(msg);
            return;
        }
    }

    if (agent->cfg.before_tool_call) {
        pm_before_tool_res_t b = agent->cfg.before_tool_call(tc, parsed, &agent->signal, agent->cfg.hooks_ctx);
        if (pm_is_aborted(&agent->signal)) {
            out->immediate = true;
            out->result = pm_tool_result_err("Operation aborted");
            return;
        }
        if (b.block) {
            out->immediate = true;
            out->result = pm_tool_result_err(b.reason ? b.reason : "Tool execution was blocked");
            out->result.terminate = b.terminate;
            return;
        }
    }

    out->tool = tool;
    out->args = parsed;
    out->immediate = false;
}

static void execute_and_finalize_call(prepared_call_t *pc) {
    if (pm_is_aborted(&pc->agent->signal)) {
        pc->result = pm_tool_result_err("Operation aborted");
    } else {
        tool_update_gate_t *gate = (tool_update_gate_t *)calloc(1, sizeof(tool_update_gate_t));
        gate->agent = pc->agent;
        gate->tc = pc->tc;
        atomic_store_explicit(&gate->settled, false, memory_order_release);
        gate->emit_lock = pc->emit_lock;
        if (pc->emit_lock) pthread_mutex_lock(pc->emit_lock);
        pc->agent->tool_gates = (void **)realloc(pc->agent->tool_gates, (pc->agent->tool_gate_count + 1) * sizeof(void *));
        pc->agent->tool_gates[pc->agent->tool_gate_count++] = gate;
        if (pc->emit_lock) pthread_mutex_unlock(pc->emit_lock);
        uint64_t t0 = pm_cntvct();
        pc->result = pc->tool->execute(
            pc->tc->id,
            pc->args,
            pc->agent->cfg.cwd,
            &pc->agent->signal,
            guarded_tool_update,
            gate,
            pc->tool->user_data);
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
            if (a.override_usage) {
                pc->result.has_usage = true;
                pc->result.usage_total = a.usage_total;
            }
        }
    }

    if (pc->emit_lock) pthread_mutex_lock(pc->emit_lock);
    pm_agent_event_t ev = {
        .type = PM_EV_TOOL_EXEC_END,
        .tool_call_id = pc->tc->id,
        .tool_name = pc->tc->name,
        .tool_result = &pc->result,
        .is_error = pc->result.is_error,
        .duration_ms = pc->result.duration_ms,
        .has_duration = pc->result.has_duration
    };
    emit_event(pc->agent, &ev);
    if (pc->emit_lock) pthread_mutex_unlock(pc->emit_lock);
}

static void *parallel_tool_worker(void *arg) {
    execute_and_finalize_call((prepared_call_t *)arg);
    return NULL;
}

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
    pm_agent_event_t ev = {
        .type = PM_EV_MESSAGE_UPDATE,
        .message = dc->partial,
        .delta_text = delta
    };
    emit_event(dc->agent, &ev);
}

static int run_loop_core(pm_agent_t *agent, bool emit_initial_prompts, const pm_message_t *prompts, size_t prompt_count) {
    atomic_store_explicit(&agent->is_streaming, true, memory_order_release);
    pm_abort_init(&agent->signal);
    free(agent->error_message);
    agent->error_message = NULL;

    pm_agent_event_t ev_start = { .type = PM_EV_AGENT_START };
    emit_event(agent, &ev_start);
    pm_agent_event_t ev_turn = { .type = PM_EV_TURN_START };
    emit_event(agent, &ev_turn);

    declare_tool_changes_if_needed(agent);

    if (emit_initial_prompts) {
        for (size_t i = 0; i < prompt_count; i++) {
            agent_push_msg(agent, pm_msg_clone(&prompts[i]));
            pm_agent_event_t ms = { .type = PM_EV_MESSAGE_START, .message = &agent->messages[agent->msg_count - 1] };
            pm_agent_event_t me = { .type = PM_EV_MESSAGE_END, .message = &agent->messages[agent->msg_count - 1] };
            emit_event(agent, &ms);
            emit_event(agent, &me);
        }
    }

    pm_message_t *pending = NULL;
    size_t pending_count = queue_drain(&agent->steering_q, &agent->steering_count, agent->cfg.steering_mode, &pending);
    bool first_turn = true;
    bool explicit_cont = false;

    for (;;) {
        bool has_more_tools = true;
        while (has_more_tools || pending_count > 0) {
            if (!first_turn) {
                pm_agent_event_t ts = { .type = PM_EV_TURN_START };
                emit_event(agent, &ts);
            }
            first_turn = false;

            declare_tool_changes_if_needed(agent);
            for (size_t i = 0; i < pending_count; i++) {
                agent_push_msg(agent, pending[i]);
                pm_agent_event_t ms = { .type = PM_EV_MESSAGE_START, .message = &agent->messages[agent->msg_count - 1] };
                pm_agent_event_t me = { .type = PM_EV_MESSAGE_END, .message = &agent->messages[agent->msg_count - 1] };
                emit_event(agent, &ms);
                emit_event(agent, &me);
            }
            free(pending);
            pending = NULL;
            pending_count = 0;

            size_t llm_cap = agent->msg_count ? agent->msg_count : 1;
            pm_message_t *llm_msgs = (pm_message_t *)calloc(llm_cap, sizeof(pm_message_t));
            size_t llm_count = 0;
            for (size_t i = 0; i < agent->msg_count; i++) {
                llm_msgs[llm_count++] = pm_msg_clone(&agent->messages[i]);
            }
            if (agent->cfg.transform_context) {
                size_t kept = agent->cfg.transform_context(llm_msgs, llm_count, &agent->signal, agent->cfg.hooks_ctx);
                for (size_t i = kept; i < llm_count; i++) pm_msg_free(&llm_msgs[i]);
                llm_count = kept;
            }
            size_t filt_count = 0;
            for (size_t i = 0; i < llm_count; i++) {
                bool keep = agent->cfg.filter_llm_message
                    ? agent->cfg.filter_llm_message(&llm_msgs[i], agent->cfg.hooks_ctx)
                    : (llm_msgs[i].role != PM_ROLE_CUSTOM);
                if (keep) {
                    if (filt_count != i) llm_msgs[filt_count] = llm_msgs[i];
                    filt_count++;
                } else {
                    pm_msg_free(&llm_msgs[i]);
                }
            }

            pm_message_t partial = pm_msg_assistant("", PM_STOP_STOP);
            pm_agent_event_t ms_a = { .type = PM_EV_MESSAGE_START, .message = &partial };
            emit_event(agent, &ms_a);
            delta_ctx_t dctx = { agent, &partial };

            pm_message_t assistant = agent->cfg.stream_fn
                ? agent->cfg.stream_fn(llm_msgs, filt_count, &agent->signal, on_stream_delta, &dctx, agent->cfg.stream_ctx)
                : pm_msg_assistant("mock response", PM_STOP_STOP);

            for (size_t i = 0; i < filt_count; i++) pm_msg_free(&llm_msgs[i]);
            free(llm_msgs);
            pm_msg_free(&partial);

            agent_push_msg(agent, assistant);
            pm_message_t *stored_a = &agent->messages[agent->msg_count - 1];
            pm_agent_event_t me_a = { .type = PM_EV_MESSAGE_END, .message = stored_a };
            emit_event(agent, &me_a);

            if (stored_a->stop_reason == PM_STOP_ERROR || stored_a->stop_reason == PM_STOP_ABORTED) {
                if (stored_a->error_message) {
                    free(agent->error_message);
                    agent->error_message = strdup(stored_a->error_message);
                }
                if (agent->cfg.finish_turn) {
                    agent->cfg.finish_turn(stored_a, 0, &agent->signal, agent->cfg.hooks_ctx);
                }
                pm_agent_event_t te = { .type = PM_EV_TURN_END, .message = stored_a };
                emit_event(agent, &te);
                pm_agent_event_t ae = { .type = PM_EV_AGENT_END };
                emit_event(agent, &ae);
                atomic_store_explicit(&agent->is_streaming, false, memory_order_release);
                return 0;
            }

            size_t tc_count = stored_a->tool_call_count;
            has_more_tools = false;
            size_t assistant_idx = agent->msg_count - 1;

            if (tc_count > 0) {
                if (stored_a->stop_reason == PM_STOP_LENGTH) {
                    for (size_t i = 0; i < tc_count; i++) {
                        pm_tool_call_t tc = agent->messages[assistant_idx].tool_calls[i];
                        pm_agent_event_t ts_e = { .type = PM_EV_TOOL_EXEC_START, .tool_call_id = tc.id, .tool_name = tc.name };
                        emit_event(agent, &ts_e);
                        char msg[384];
                        snprintf(msg, sizeof(msg),
                            "Tool call \"%s\" was not executed: the response hit the output token limit, so its arguments may be truncated. Re-issue the tool call with complete arguments.",
                            tc.name);
                        pm_tool_result_t err_res = pm_tool_result_err(msg);
                        pm_agent_event_t te_e = { .type = PM_EV_TOOL_EXEC_END, .tool_call_id = tc.id, .tool_name = tc.name, .tool_result = &err_res, .is_error = true };
                        emit_event(agent, &te_e);
                        pm_message_t trm = make_tool_result_msg(&tc, &err_res);
                        agent_push_msg(agent, trm);
                        pm_agent_event_t trs = { .type = PM_EV_MESSAGE_START, .message = &agent->messages[agent->msg_count - 1] };
                        pm_agent_event_t tre = { .type = PM_EV_MESSAGE_END, .message = &agent->messages[agent->msg_count - 1] };
                        emit_event(agent, &trs);
                        emit_event(agent, &tre);
                        pm_tool_result_free(&err_res);
                    }
                    has_more_tools = true;
                } else {
                    bool run_seq = (agent->cfg.tool_execution == PM_TOOL_EXEC_SEQUENTIAL) || (tc_count == 1);
                    if (!run_seq) {
                        for (size_t i = 0; i < tc_count; i++) {
                            const pm_tool_call_t *tc = &agent->messages[assistant_idx].tool_calls[i];
                            const pm_tool_def_t *td = pm_tool_registry_find(&agent->tools, tc->name, strlen(tc->name));
                            if (td && td->exec_mode == PM_TOOL_EXEC_SEQUENTIAL) {
                                run_seq = true;
                                break;
                            }
                        }
                    }

                    prepared_call_t *calls = (prepared_call_t *)calloc(tc_count, sizeof(prepared_call_t));
                    bool all_terminate = true;

                    if (run_seq) {
                        for (size_t i = 0; i < tc_count; i++) {
                            const pm_tool_call_t *tc = &agent->messages[assistant_idx].tool_calls[i];
                            pm_agent_event_t ts_e = { .type = PM_EV_TOOL_EXEC_START, .tool_call_id = tc->id, .tool_name = tc->name };
                            emit_event(agent, &ts_e);
                            prepare_one_call(agent, tc, &calls[i]);
                            if (calls[i].immediate) {
                                pm_agent_event_t te_e = { .type = PM_EV_TOOL_EXEC_END, .tool_call_id = tc->id, .tool_name = tc->name, .tool_result = &calls[i].result, .is_error = calls[i].result.is_error };
                                emit_event(agent, &te_e);
                            } else {
                                execute_and_finalize_call(&calls[i]);
                            }
                            if (!calls[i].result.terminate) all_terminate = false;
                            pm_message_t trm = make_tool_result_msg(tc, &calls[i].result);
                            agent_push_msg(agent, trm);
                            pm_agent_event_t trs = { .type = PM_EV_MESSAGE_START, .message = &agent->messages[agent->msg_count - 1] };
                            pm_agent_event_t tre = { .type = PM_EV_MESSAGE_END, .message = &agent->messages[agent->msg_count - 1] };
                            emit_event(agent, &trs);
                            emit_event(agent, &tre);
                        }
                    } else {
                        pthread_mutex_t emit_lock = PTHREAD_MUTEX_INITIALIZER;
                        pthread_t *threads = (pthread_t *)calloc(tc_count, sizeof(pthread_t));
                        bool *spawned = (bool *)calloc(tc_count, sizeof(bool));
                        for (size_t i = 0; i < tc_count; i++) {
                            const pm_tool_call_t *tc = &agent->messages[assistant_idx].tool_calls[i];
                            pm_agent_event_t ts_e = { .type = PM_EV_TOOL_EXEC_START, .tool_call_id = tc->id, .tool_name = tc->name };
                            emit_event(agent, &ts_e);
                            prepare_one_call(agent, tc, &calls[i]);
                            calls[i].emit_lock = &emit_lock;
                            if (calls[i].immediate) {
                                pm_agent_event_t te_e = { .type = PM_EV_TOOL_EXEC_END, .tool_call_id = tc->id, .tool_name = tc->name, .tool_result = &calls[i].result, .is_error = calls[i].result.is_error };
                                emit_event(agent, &te_e);
                            }
                        }
                        for (size_t i = 0; i < tc_count; i++) {
                            if (!calls[i].immediate) {
                                if (pthread_create(&threads[i], NULL, parallel_tool_worker, &calls[i]) == 0) {
                                    spawned[i] = true;
                                } else {
                                    execute_and_finalize_call(&calls[i]);
                                }
                            }
                        }
                        for (size_t i = 0; i < tc_count; i++) {
                            if (spawned[i]) pthread_join(threads[i], NULL);
                        }
                        pthread_mutex_destroy(&emit_lock);
                        free(threads);
                        free(spawned);

                        for (size_t i = 0; i < tc_count; i++) {
                            const pm_tool_call_t *tc = &agent->messages[assistant_idx].tool_calls[i];
                            if (!calls[i].result.terminate) all_terminate = false;
                            pm_message_t trm = make_tool_result_msg(tc, &calls[i].result);
                            agent_push_msg(agent, trm);
                            pm_agent_event_t trs = { .type = PM_EV_MESSAGE_START, .message = &agent->messages[agent->msg_count - 1] };
                            pm_agent_event_t tre = { .type = PM_EV_MESSAGE_END, .message = &agent->messages[agent->msg_count - 1] };
                            emit_event(agent, &trs);
                            emit_event(agent, &tre);
                        }
                    }

                    has_more_tools = !all_terminate;
                    for (size_t i = 0; i < tc_count; i++) {
                        pm_tool_result_free(&calls[i].result);
                        pm_arena_destroy(&calls[i].arena);
                    }
                    free(calls);
                }
            }

            pm_turn_decision_t dec = PM_TURN_NORMAL;
            if (agent->cfg.finish_turn) {
                dec = agent->cfg.finish_turn(&agent->messages[assistant_idx], tc_count, &agent->signal, agent->cfg.hooks_ctx);
            }
            pm_agent_event_t te = { .type = PM_EV_TURN_END, .message = &agent->messages[assistant_idx] };
            emit_event(agent, &te);

            if (dec == PM_TURN_END) {
                pm_agent_event_t ae = { .type = PM_EV_AGENT_END };
                emit_event(agent, &ae);
                atomic_store_explicit(&agent->is_streaming, false, memory_order_release);
                return 0;
            }

            explicit_cont = (dec == PM_TURN_CONTINUE);
            pending_count = queue_drain(&agent->steering_q, &agent->steering_count, agent->cfg.steering_mode, &pending);
            if (has_more_tools || pending_count > 0) explicit_cont = false;
        }

        pending_count = queue_drain(&agent->followup_q, &agent->followup_count, agent->cfg.follow_up_mode, &pending);
        if (pending_count > 0) {
            explicit_cont = false;
            continue;
        }
        if (explicit_cont) {
            explicit_cont = false;
            continue;
        }
        break;
    }

    pm_agent_event_t ae = { .type = PM_EV_AGENT_END };
    emit_event(agent, &ae);
    atomic_store_explicit(&agent->is_streaming, false, memory_order_release);
    return 0;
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
    pm_message_t *last = &agent->messages[agent->msg_count - 1];
    if (last->role == PM_ROLE_ASSISTANT) {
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
