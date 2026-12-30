#include "pi_metal.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static const char k_help[] =
    "Pi-ASM 1.4.0\npi-metal [-v|-h|-p|--mode text|json|rpc|--tui|--subagents N|--session F] [prompt]";

pm_message_t pm_default_mock_stream(
    const pm_message_t *msgs, size_t msg_count, pm_abort_signal_t *sig,
    void (*on_delta)(const char *, size_t, void *), void *dctx, void *ctx)
{
    (void)sig; (void)ctx;
    const char *last = (msg_count > 0 && msgs[msg_count - 1].text) ? msgs[msg_count - 1].text : "";
    char out[260];
    int n = snprintf(out, sizeof(out), "ok: %.*s", 220, last);
    if (on_delta && n > 0) on_delta(out, (size_t)n, dctx);
    return pm_msg_assistant(out, PM_STOP_STOP);
}

static void rpc_reply(const char *s) {
    pm_write_all(1, s, strlen(s));
    pm_write_all(1, "\n", 1);
}

static void append_opt_cstr(pm_buf_t *b, const char *k, const char *v) {
    if (!v) return;
    pm_buf_append_cstr(b, k);
    pm_buf_append_json_str(b, v, strlen(v));
}

static void json_event_printer(const pm_agent_event_t *ev, pm_abort_signal_t *sig, void *ctx) {
    (void)sig; (void)ctx;
    static const char names[] =
        "agent_start\0agent_end\0turn_start\0turn_end\0"
        "message_start\0message_update\0message_end\0"
        "tool_execution_start\0tool_execution_update\0tool_execution_end";
    const char *nm = names;
    for (int i = 0; i < (int)ev->type; i++) nm += strlen(nm) + 1;
    pm_buf_t b;
    pm_buf_init(&b, 256);
    append_opt_cstr(&b, "{\"type\":", nm);
    append_opt_cstr(&b, ",\"toolCallId\":", ev->tool_call_id);
    append_opt_cstr(&b, ",\"toolName\":", ev->tool_name);
    if (ev->message && ev->message->text) {
        pm_buf_append_cstr(&b, ",\"text\":");
        pm_buf_append_json_str(&b, ev->message->text, ev->message->text_len);
    }
    pm_buf_append(&b, "}\n", 2);
    pm_write_all(1, b.data, b.len);
    pm_buf_free(&b);
}

typedef struct {
    pm_agent_t *agent;
    pm_arena_t *arena;
} rpc_ctx_t;

static void rpc_send(const char *cmd, bool ok, const char *tail) {
    char buf[192];
    int n = cmd
        ? snprintf(buf, sizeof(buf), "{\"type\":\"response\",\"command\":\"%s\",\"success\":%s%s}\n", cmd, ok ? "true" : "false", tail ? tail : "")
        : snprintf(buf, sizeof(buf), "{\"type\":\"response\",\"success\":false,\"error\":\"%s\"}\n", tail);
    if (n > 0) pm_write_all(1, buf, (size_t)n);
}

static void on_rpc_line(const char *line, size_t len, void *vctx) {
    if (len == 0) return;
    rpc_ctx_t *ctx = (rpc_ctx_t *)vctx;
    pm_arena_reset(ctx->arena);
    const char *err = NULL;
    pm_json_val_t *req = pm_json_parse(ctx->arena, line, len, &err);
    pm_str_t typ = {0};
    if (!req || req->type != PM_JSON_OBJECT || !pm_json_get_str(req, "type", &typ)) {
        rpc_send(NULL, false, "invalid request");
        return;
    }
    if (typ.len == 6 && !memcmp(typ.ptr, "prompt", 6)) {
        pm_str_t msg = {0};
        pm_json_get_str(req, "message", &msg);
        char *mstr = strndup(msg.ptr ? msg.ptr : "", msg.len);
        pm_agent_prompt_text(ctx->agent, mstr);
        free(mstr);
        rpc_send("prompt", true, NULL);
    } else if (typ.len == 9 && !memcmp(typ.ptr, "get_state", 9)) {
        char tail[96];
        snprintf(tail, sizeof(tail), ",\"data\":{\"messageCount\":%zu,\"isStreaming\":%s}",
            ctx->agent->msg_count,
            atomic_load_explicit(&ctx->agent->is_streaming, memory_order_acquire) ? "true" : "false");
        rpc_send("get_state", true, tail);
    } else if (typ.len == 5 && !memcmp(typ.ptr, "abort", 5)) {
        pm_agent_abort(ctx->agent);
        rpc_send("abort", true, NULL);
    } else {
        rpc_send(NULL, false, "unknown command");
    }
}

static void init_cli_agent(pm_agent_t *agent, const char *cwd, bool emit_json) {
    pm_agent_config_t cfg;
    memset(&cfg, 0, sizeof(cfg));
    cfg.cwd = cwd;
    cfg.stream_fn = pm_default_mock_stream;
    pm_agent_init(agent, &cfg);
    pm_register_builtin_tools(&agent->tools);
    if (emit_json) pm_agent_subscribe(agent, json_event_printer, NULL);
}

int pm_run_cli(int argc, char **argv) {
    bool want_tui = false, print_mode = false, no_session = false;
    const char *mode = "text", *session_path = NULL, *prompt_text = NULL;
    int subagents_n = 0;

    for (int i = 1; i < argc; i++) {
        const char *a = argv[i];
        if (!strcmp(a, "--version") || !strcmp(a, "-v")) { rpc_reply("1.4.0"); return 0; }
        if (!strcmp(a, "--help") || !strcmp(a, "-h")) { rpc_reply(k_help); return 0; }
        if (!strcmp(a, "--tui")) want_tui = true;
        else if (!strcmp(a, "--no-session")) no_session = true;
        else if (!strcmp(a, "--session") && i + 1 < argc) session_path = argv[++i];
        else if (!strcmp(a, "--mode") && i + 1 < argc) mode = argv[++i];
        else if (!strcmp(a, "--print") || !strcmp(a, "-p")) print_mode = true;
        else if (!strcmp(a, "--subagents") && i + 1 < argc) {
            subagents_n = 0;
            for (const char *p = argv[++i]; *p >= '0' && *p <= '9'; p++) subagents_n = subagents_n * 10 + (*p - '0');
        } else if (a[0] != '-') prompt_text = a;
    }

    char cwd[512];
    if (!getcwd(cwd, sizeof(cwd))) strcpy(cwd, ".");

    if (subagents_n > 0) {
        pm_subagent_pool_t *pool = pm_subagent_pool_create(0);
        double ms = 0;
        size_t ok = pm_subagent_run_demo(pool, cwd, prompt_text ? prompt_text : "task", (size_t)subagents_n, pm_default_mock_stream, &ms);
        char out[96];
        int n = snprintf(out, sizeof(out), "subagents=%d completed=%zu elapsed_ms=%.3f\n", subagents_n, ok, ms);
        if (n > 0) pm_write_all(1, out, (size_t)n);
        pm_subagent_pool_destroy(pool);
        return 0;
    }

    if (want_tui || (!print_mode && !prompt_text && strcmp(mode, "rpc") != 0 && isatty(STDIN_FILENO))) {
        return pm_tui_run_interactive(cwd, true);
    }

    pm_agent_t agent;
    bool is_rpc = (strcmp(mode, "rpc") == 0);
    init_cli_agent(&agent, cwd, is_rpc || strcmp(mode, "json") == 0);

    if (is_rpc) {
        pm_arena_t arena;
        pm_arena_init(&arena, 1024 * 1024);
        pm_jsonl_reader_t jr;
        pm_jsonl_init(&jr);
        rpc_ctx_t rctx = { &agent, &arena };
        char buf[2048];
        ssize_t n;
        while ((n = read(STDIN_FILENO, buf, sizeof(buf))) > 0) {
            pm_jsonl_push(&jr, buf, (size_t)n, on_rpc_line, &rctx);
        }
        pm_jsonl_end(&jr, on_rpc_line, &rctx);
        pm_jsonl_free(&jr);
        pm_arena_destroy(&arena);
        pm_agent_destroy(&agent);
        return 0;
    }

    pm_session_t sess;
    bool use_sess = (!no_session && session_path);
    if (use_sess) pm_session_init(&sess, cwd, session_path, true);
    if (prompt_text) {
        pm_agent_prompt_text(&agent, prompt_text);
        if (use_sess) {
            for (size_t i = 0; i < agent.msg_count; i++) pm_session_append_message(&sess, &agent.messages[i]);
        }
        if (strcmp(mode, "text") == 0 && agent.msg_count > 0 && agent.messages[agent.msg_count - 1].text) {
            rpc_reply(agent.messages[agent.msg_count - 1].text);
        }
    }
    if (use_sess) pm_session_destroy(&sess);
    pm_agent_destroy(&agent);
    return 0;
}
