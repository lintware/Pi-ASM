#include "pi_metal.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static void print_help(void) {
    printf("pi-metal 1.4.0 (native ARM64 ASM + Metal port of Pi agent harness)\n");
    printf("Usage: pi-metal [options] [prompt...]\n");
    printf("  -v, --version         Print version\n");
    printf("  -h, --help            Show help\n");
    printf("  -p, --print [text]    Print mode (non-interactive)\n");
    printf("  --mode <text|json|rpc> Output or protocol mode\n");
    printf("  --tui                 Launch interactive native TUI\n");
    printf("  --subagents <N>       Run N concurrent subagents\n");
    printf("  --session <path>      Session JSONL file path\n");
    printf("  --no-session          Disable session persistence\n");
    printf("  --test                Run ported Pi test suite\n");
    printf("  --bench [args]        Run native micro and end-to-end benchmarks\n");
}

static pm_message_t cli_mock_stream(
    const pm_message_t *msgs,
    size_t msg_count,
    pm_abort_signal_t *sig,
    void (*on_delta)(const char *, size_t, void *),
    void *dctx,
    void *ctx)
{
    (void)sig;
    (void)ctx;
    const char *last = (msg_count > 0 && msgs[msg_count - 1].text) ? msgs[msg_count - 1].text : "";
    char out[512];
    snprintf(out, sizeof(out), "ok: %.*s", 240, last);
    if (on_delta) on_delta(out, strlen(out), dctx);
    return pm_msg_assistant(out, PM_STOP_STOP);
}

static void json_event_printer(const pm_agent_event_t *ev, pm_abort_signal_t *sig, void *ctx) {
    (void)sig;
    (void)ctx;
    static const char *names[] = {
        "agent_start", "agent_end", "turn_start", "turn_end",
        "message_start", "message_update", "message_end",
        "tool_execution_start", "tool_execution_update", "tool_execution_end"
    };
    pm_buf_t b;
    pm_buf_init(&b, 256);
    pm_buf_append_cstr(&b, "{\"type\":");
    pm_buf_append_json_str(&b, names[ev->type], strlen(names[ev->type]));
    if (ev->tool_call_id) {
        pm_buf_append_cstr(&b, ",\"toolCallId\":");
        pm_buf_append_json_str(&b, ev->tool_call_id, strlen(ev->tool_call_id));
    }
    if (ev->tool_name) {
        pm_buf_append_cstr(&b, ",\"toolName\":");
        pm_buf_append_json_str(&b, ev->tool_name, strlen(ev->tool_name));
    }
    if (ev->message && ev->message->text) {
        pm_buf_append_cstr(&b, ",\"text\":");
        pm_buf_append_json_str(&b, ev->message->text, ev->message->text_len);
    }
    pm_buf_append_cstr(&b, "}\n");
    fwrite(b.data, 1, b.len, stdout);
    fflush(stdout);
    pm_buf_free(&b);
}

typedef struct {
    pm_agent_t *agent;
    pm_arena_t *arena;
} rpc_ctx_t;

static void on_rpc_line(const char *line, size_t len, void *vctx) {
    if (len == 0) return;
    rpc_ctx_t *ctx = (rpc_ctx_t *)vctx;
    pm_arena_reset(ctx->arena);
    const char *err = NULL;
    pm_json_val_t *req = pm_json_parse(ctx->arena, line, len, &err);
    if (!req || req->type != PM_JSON_OBJECT) {
        printf("{\"type\":\"response\",\"success\":false,\"error\":\"invalid json\"}\n");
        fflush(stdout);
        return;
    }
    pm_str_t typ = {0};
    if (!pm_json_get_str(req, "type", &typ)) {
        printf("{\"type\":\"response\",\"success\":false,\"error\":\"missing type\"}\n");
        fflush(stdout);
        return;
    }
    if (typ.len == 6 && memcmp(typ.ptr, "prompt", 6) == 0) {
        pm_str_t msg = {0};
        pm_json_get_str(req, "message", &msg);
        char *mstr = strndup(msg.ptr ? msg.ptr : "", msg.len);
        pm_agent_prompt_text(ctx->agent, mstr);
        free(mstr);
        printf("{\"type\":\"response\",\"command\":\"prompt\",\"success\":true}\n");
        fflush(stdout);
    } else if (typ.len == 9 && memcmp(typ.ptr, "get_state", 9) == 0) {
        printf("{\"type\":\"response\",\"command\":\"get_state\",\"success\":true,\"data\":{\"messageCount\":%zu,\"isStreaming\":%s}}\n",
            ctx->agent->msg_count,
            atomic_load_explicit(&ctx->agent->is_streaming, memory_order_acquire) ? "true" : "false");
        fflush(stdout);
    } else if (typ.len == 5 && memcmp(typ.ptr, "abort", 5) == 0) {
        pm_agent_abort(ctx->agent);
        printf("{\"type\":\"response\",\"command\":\"abort\",\"success\":true}\n");
        fflush(stdout);
    } else {
        printf("{\"type\":\"response\",\"success\":false,\"error\":\"unknown command\"}\n");
        fflush(stdout);
    }
}

int pm_run_cli(int argc, char **argv) {
    bool want_help = false;
    bool want_version = false;
    bool want_test = false;
    bool want_bench = false;
    bool want_tui = false;
    bool print_mode = false;
    bool no_session = false;
    const char *mode = "text";
    const char *session_path = NULL;
    const char *prompt_text = NULL;
    int subagents_n = 0;

    for (int i = 1; i < argc; i++) {
        const char *a = argv[i];
        if (strcmp(a, "--version") == 0 || strcmp(a, "-v") == 0) {
            want_version = true;
        } else if (strcmp(a, "--help") == 0 || strcmp(a, "-h") == 0) {
            want_help = true;
        } else if (strcmp(a, "--test") == 0) {
            want_test = true;
        } else if (strcmp(a, "--bench") == 0) {
            want_bench = true;
            return pm_run_benchmarks(argc - i, argv + i);
        } else if (strcmp(a, "--tui") == 0) {
            want_tui = true;
        } else if (strcmp(a, "--no-session") == 0) {
            no_session = true;
        } else if (strcmp(a, "--session") == 0 && i + 1 < argc) {
            session_path = argv[++i];
        } else if (strcmp(a, "--mode") == 0 && i + 1 < argc) {
            mode = argv[++i];
        } else if ((strcmp(a, "--print") == 0 || strcmp(a, "-p") == 0)) {
            print_mode = true;
            if (i + 1 < argc && argv[i + 1][0] != '-') prompt_text = argv[++i];
        } else if (strcmp(a, "--subagents") == 0 && i + 1 < argc) {
            subagents_n = atoi(argv[++i]);
        } else if (a[0] != '-') {
            prompt_text = a;
        }
    }

    if (want_version) {
        printf("1.4.0\n");
        return 0;
    }
    if (want_help) {
        print_help();
        return 0;
    }
    if (want_test) {
        return pm_run_all_tests();
    }
    if (want_bench) {
        return pm_run_benchmarks(argc, argv);
    }

    char cwd[512];
    if (!getcwd(cwd, sizeof(cwd))) strcpy(cwd, ".");

    if (subagents_n > 0) {
        pm_subagent_pool_t *pool = pm_subagent_pool_create(0);
        pm_subagent_spec_t *specs = (pm_subagent_spec_t *)calloc((size_t)subagents_n, sizeof(pm_subagent_spec_t));
        pm_subagent_result_t *res = (pm_subagent_result_t *)calloc((size_t)subagents_n, sizeof(pm_subagent_result_t));
        for (int i = 0; i < subagents_n; i++) {
            specs[i].id = (uint32_t)i;
            specs[i].prompt = prompt_text ? prompt_text : "subagent task";
            specs[i].cwd = cwd;
            specs[i].stream_fn = cli_mock_stream;
        }
        uint64_t t0 = pm_cntvct();
        pm_subagent_run_batch(pool, specs, (size_t)subagents_n, (size_t)subagents_n, NULL, res);
        uint64_t t1 = pm_cntvct();
        int ok = 0;
        for (int i = 0; i < subagents_n; i++) {
            if (atomic_load_explicit(&res[i].status, memory_order_acquire) == PM_SUB_COMPLETED) ok++;
        }
        printf("subagents=%d completed=%d elapsed_ms=%.3f\n", subagents_n, ok, pm_ticks_to_ms(t1 - t0));
        pm_subagent_results_free(res, (size_t)subagents_n);
        free(specs);
        free(res);
        pm_subagent_pool_destroy(pool);
        return 0;
    }

    if (strcmp(mode, "rpc") == 0) {
        pm_agent_config_t cfg;
        memset(&cfg, 0, sizeof(cfg));
        cfg.cwd = cwd;
        cfg.stream_fn = cli_mock_stream;
        pm_agent_t agent;
        pm_agent_init(&agent, &cfg);
        pm_register_builtin_tools(&agent.tools);
        pm_agent_subscribe(&agent, json_event_printer, NULL);

        pm_arena_t arena;
        pm_arena_init(&arena, 1024 * 1024);
        pm_jsonl_reader_t jr;
        pm_jsonl_init(&jr);
        rpc_ctx_t rctx = { &agent, &arena };
        char buf[4096];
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

    if (want_tui || (!print_mode && !prompt_text && isatty(STDIN_FILENO))) {
        return pm_tui_run_interactive(cwd, true);
    }

    pm_agent_config_t cfg;
    memset(&cfg, 0, sizeof(cfg));
    cfg.cwd = cwd;
    cfg.stream_fn = cli_mock_stream;
    pm_agent_t agent;
    pm_agent_init(&agent, &cfg);
    pm_register_builtin_tools(&agent.tools);
    if (strcmp(mode, "json") == 0) {
        pm_agent_subscribe(&agent, json_event_printer, NULL);
    }
    pm_session_t sess;
    if (!no_session && session_path) {
        pm_session_init(&sess, cwd, session_path, true);
    }

    if (prompt_text) {
        pm_agent_prompt_text(&agent, prompt_text);
        if (!no_session && session_path) {
            for (size_t i = 0; i < agent.msg_count; i++) {
                pm_session_append_message(&sess, &agent.messages[i]);
            }
        }
        if (strcmp(mode, "text") == 0 && agent.msg_count > 0 && agent.messages[agent.msg_count - 1].text) {
            printf("%s\n", agent.messages[agent.msg_count - 1].text);
        }
    }

    if (!no_session && session_path) pm_session_destroy(&sess);
    pm_agent_destroy(&agent);
    return 0;
}
