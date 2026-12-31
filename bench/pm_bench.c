#include "pi_metal.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <unistd.h>

static uint64_t get_peak_rss_kb(void) {
    struct rusage ru;
#ifdef __APPLE__
    if (getrusage(RUSAGE_SELF, &ru) == 0) return (uint64_t)(ru.ru_maxrss / 1024);
#else
    if (getrusage(RUSAGE_SELF, &ru) == 0) return (uint64_t)ru.ru_maxrss;
#endif
    return 0;
}

static pm_tool_result_t bench_noop_tool(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb on_upd, void *uctx, void *ud) {
    (void)tcid; (void)cwd; (void)sig; (void)on_upd; (void)uctx; (void)ud;
    pm_str_t p = { "", 0 };
    pm_json_get_str(args, "path", &p);
    pm_tool_result_t r;
    memset(&r, 0, sizeof(r));
    r.text_len = p.len;
    return r;
}

static pm_message_t bench_subagent_stream(const pm_message_t *msgs, size_t cnt, pm_abort_signal_t *sig, void (*on_delta)(const char *, size_t, void *), void *dctx, void *ctx) {
    (void)msgs; (void)cnt; (void)sig; (void)on_delta; (void)dctx; (void)ctx;
    return pm_msg_assistant("done", PM_STOP_STOP);
}

static void bench_micro(void) {
    uint64_t freq = pm_cntfrq();
    printf("{\"section\":\"micro\",\"cntfrq_hz\":%llu,\"results\":[", (unsigned long long)freq);

    pm_arena_t arena;
    pm_arena_init(&arena, 64 * 1024 * 1024);
    const size_t n_arena = 1000000;
    uint64_t sink = 0;
    uint64_t t0 = pm_cntvct();
    for (size_t i = 0; i < n_arena; i++) {
        void *p = pm_arena_alloc(&arena, 32, 16);
        sink += (uintptr_t)p;
        if ((i & 65535u) == 65535u) pm_arena_reset(&arena);
    }
    uint64_t t1 = pm_cntvct();
    double ns_arena = pm_ticks_to_ns(t1 - t0) / (double)n_arena;
    pm_arena_destroy(&arena);

    pm_spsc_ring_t spsc;
    pm_spsc_init(&spsc, 1024);
    const size_t n_ring = 1000000;
    t0 = pm_cntvct();
    for (size_t i = 0; i < n_ring; i++) {
        uint64_t out = 0;
        pm_spsc_push(&spsc, i + 1);
        pm_spsc_pop(&spsc, &out);
        sink += out;
    }
    t1 = pm_cntvct();
    double ns_spsc = pm_ticks_to_ns(t1 - t0) / (double)n_ring;
    pm_spsc_destroy(&spsc);

    pm_tool_registry_t reg;
    pm_tool_registry_init(&reg);
    pm_register_builtin_tools(&reg);
    const char *names[8] = { "read", "write", "edit", "ls", "find", "grep", "bash", "subagent" };
    size_t lens[8];
    uint64_t hashes[8];
    for (int i = 0; i < 8; i++) {
        lens[i] = strlen(names[i]);
        hashes[i] = pm_fnv1a64(names[i], lens[i]);
    }
    const size_t n_disp = 1000000;
    t0 = pm_cntvct();
    for (size_t i = 0; i < n_disp; i++) {
        size_t k = i & 7u;
        sink += (uint64_t)pm_tool_dispatch_asm(&reg.table, hashes[k], names[k], (uint32_t)lens[k]);
    }
    t1 = pm_cntvct();
    double ns_disp = pm_ticks_to_ns(t1 - t0) / (double)n_disp;
    pm_tool_registry_destroy(&reg);

    const char *json_sample = "{\"id\":\"call_01\",\"name\":\"read\",\"arguments\":{\"path\":\"src/core/pm_agent.c\",\"offset\":1,\"limit\":200}}";
    size_t jlen = strlen(json_sample);
    pm_arena_init(&arena, 1024 * 1024);
    const size_t n_json = 200000;
    t0 = pm_cntvct();
    for (size_t i = 0; i < n_json; i++) {
        pm_arena_reset(&arena);
        const char *err = NULL;
        pm_json_val_t *v = pm_json_parse(&arena, json_sample, jlen, &err);
        if (v) sink += v->v.obj.count;
    }
    t1 = pm_cntvct();
    double ns_json = pm_ticks_to_ns(t1 - t0) / (double)n_json;
    pm_arena_destroy(&arena);

    const char *sse_sample = "event: message_delta\ndata: {\"type\":\"text_delta\",\"delta\":\"hello world\"}\n\n";
    size_t slen = strlen(sse_sample);
    pm_sse_decoder_t sse;
    pm_sse_init(&sse);
    const size_t n_sse = 200000;
    t0 = pm_cntvct();
    for (size_t i = 0; i < n_sse; i++) {
        pm_sse_event_t ev[2];
        size_t c = pm_sse_push(&sse, sse_sample, slen, ev, 2);
        for (size_t k = 0; k < c; k++) {
            sink += ev[k].data_len;
            pm_sse_event_free(&ev[k]);
        }
    }
    t1 = pm_cntvct();
    double ns_sse = pm_ticks_to_ns(t1 - t0) / (double)n_sse;
    pm_sse_free(&sse);

    printf("{\"name\":\"arena_alloc_32b\",\"ops\":%zu,\"ns_per_op\":%.3f,\"ps_per_op\":%.1f},", n_arena, ns_arena, ns_arena * 1000.0);
    printf("{\"name\":\"spsc_push_pop\",\"ops\":%zu,\"ns_per_op\":%.3f,\"ps_per_op\":%.1f},", n_ring, ns_spsc, ns_spsc * 1000.0);
    printf("{\"name\":\"tool_table_lookup_asm\",\"ops\":%zu,\"ns_per_op\":%.3f,\"ps_per_op\":%.1f},", n_disp, ns_disp, ns_disp * 1000.0);
    printf("{\"name\":\"json_parse_tool_call\",\"ops\":%zu,\"ns_per_op\":%.3f,\"ps_per_op\":%.1f},", n_json, ns_json, ns_json * 1000.0);
    printf("{\"name\":\"sse_frame_decode\",\"ops\":%zu,\"ns_per_op\":%.3f,\"ps_per_op\":%.1f}", n_sse, ns_sse, ns_sse * 1000.0);
    printf("],\"checksum\":%llu,\"peak_rss_kb\":%llu}\n", (unsigned long long)sink, (unsigned long long)get_peak_rss_kb());
}

static void bench_tool_dispatch(size_t batch_n) {
    pm_tool_registry_t reg;
    pm_tool_registry_init(&reg);
    pm_tool_def_t t = { "read", "read", "read", PM_TOOL_EXEC_PARALLEL, { "path" }, 1, NULL, bench_noop_tool, NULL };
    pm_tool_registry_add(&reg, t);
    pm_arena_t arena;
    pm_arena_init(&arena, 256 * 1024);

    const char *payload = "{\"name\":\"read\",\"arguments\":{\"path\":\"src/core/pm_agent.c\",\"offset\":1,\"limit\":100}}";
    size_t plen = strlen(payload);
    uint64_t sink = 0;

    for (size_t w = 0; w < 200; w++) {
        pm_arena_reset(&arena);
        const char *err = NULL;
        pm_json_val_t *root = pm_json_parse(&arena, payload, plen, &err);
        pm_str_t name = {0};
        pm_json_get_str(root, "name", &name);
        pm_json_val_t *args = pm_json_obj_get(root, "arguments");
        const pm_tool_def_t *td = pm_tool_registry_find(&reg, name.ptr, name.len);
        if (td && pm_json_obj_get(args, td->required_fields[0])) {
            pm_tool_result_t r = td->execute("w", args, ".", NULL, NULL, NULL, NULL);
            sink += r.text_len;
        }
    }
    sink = 0;

    uint64_t t0 = pm_cntvct();
    for (size_t i = 0; i < batch_n; i++) {
        pm_arena_reset(&arena);
        const char *err = NULL;
        pm_json_val_t *root = pm_json_parse(&arena, payload, plen, &err);
        pm_str_t name = {0};
        pm_json_get_str(root, "name", &name);
        pm_json_val_t *args = pm_json_obj_get(root, "arguments");
        const pm_tool_def_t *td = pm_tool_registry_find(&reg, name.ptr, name.len);
        if (td && pm_json_obj_get(args, td->required_fields[0])) {
            pm_tool_result_t r = td->execute("c1", args, ".", NULL, NULL, NULL, NULL);
            sink += r.text_len;
        }
    }
    uint64_t t1 = pm_cntvct();
    double total_ms = pm_ticks_to_ms(t1 - t0);
    double ns_op = pm_ticks_to_ns(t1 - t0) / (double)batch_n;
    printf("{\"section\":\"tool_dispatch\",\"ops\":%zu,\"total_ms\":%.4f,\"ns_per_op\":%.2f,\"ps_per_op\":%.1f,\"checksum\":%llu,\"peak_rss_kb\":%llu}\n",
        batch_n, total_ms, ns_op, ns_op * 1000.0, (unsigned long long)sink, (unsigned long long)get_peak_rss_kb());
    pm_arena_destroy(&arena);
    pm_tool_registry_destroy(&reg);
}

static void bench_file_tools(const char *work_dir) {
    uint64_t sink = 0;
    uint64_t t0 = pm_cntvct();
    for (int i = 0; i < 50; i++) {
        char fpath[512];
        snprintf(fpath, sizeof(fpath), "%s/file_%03d.txt", work_dir, i);
        pm_tool_result_t r = pm_exec_read(work_dir, fpath, 1, 200, true, true, NULL);
        sink += r.text_len;
        pm_tool_result_free(&r);
    }
    uint64_t t_read = pm_cntvct() - t0;

    t0 = pm_cntvct();
    pm_tool_result_t gr = pm_exec_grep(work_dir, "NEEDLE_TOKEN_42", ".", NULL, false, true, 0, 200, false, NULL);
    sink += gr.text_len;
    pm_tool_result_free(&gr);
    uint64_t t_grep = pm_cntvct() - t0;

    t0 = pm_cntvct();
    for (int i = 0; i < 20; i++) {
        char fpath[512];
        snprintf(fpath, sizeof(fpath), "%s/edit_%03d.txt", work_dir, i);
        pm_edit_op_t op1 = { { "MARKER_OLD_VAL", 14 }, { "MARKER_NEW_VAL", 14 } };
        pm_tool_result_t e1 = pm_exec_edit(work_dir, fpath, &op1, 1, NULL);
        sink += e1.text_len;
        pm_tool_result_free(&e1);
        pm_edit_op_t op2 = { { "MARKER_NEW_VAL", 14 }, { "MARKER_OLD_VAL", 14 } };
        pm_tool_result_t e2 = pm_exec_edit(work_dir, fpath, &op2, 1, NULL);
        sink += e2.text_len;
        pm_tool_result_free(&e2);
    }
    uint64_t t_edit = pm_cntvct() - t0;

    printf("{\"section\":\"file_tools\",\"read_50_ms\":%.3f,\"grep_ms\":%.3f,\"edit_40_ms\":%.3f,\"total_ms\":%.3f,\"checksum\":%llu,\"peak_rss_kb\":%llu}\n",
        pm_ticks_to_ms(t_read), pm_ticks_to_ms(t_grep), pm_ticks_to_ms(t_edit),
        pm_ticks_to_ms(t_read + t_grep + t_edit), (unsigned long long)sink, (unsigned long long)get_peak_rss_kb());
}

static size_t count_nonempty_lines(const char *s, size_t len) {
    if (!s || !len) return 0;
    size_t n = 0;
    for (size_t i = 0; i < len;) {
        size_t e = i;
        while (e < len && s[e] != '\n') e++;
        if (e > i && s[i] != '[') n++;
        i = e + 1;
    }
    return n;
}

static void bench_dir_walk(const char *work_dir) {
    uint64_t t0 = pm_cntvct();
    pm_tool_result_t r_ls = pm_exec_ls(work_dir, ".", 5000, NULL);
    uint64_t t_ls = pm_cntvct() - t0;
    size_t ls_cnt = count_nonempty_lines(r_ls.text, r_ls.text_len);
    pm_tool_result_free(&r_ls);

    t0 = pm_cntvct();
    pm_tool_result_t r_ts = pm_exec_find(work_dir, "*.ts", ".", 5000, NULL);
    uint64_t t_ts = pm_cntvct() - t0;
    size_t ts_cnt = count_nonempty_lines(r_ts.text, r_ts.text_len);
    pm_tool_result_free(&r_ts);

    t0 = pm_cntvct();
    pm_tool_result_t r_txt = pm_exec_find(work_dir, "**/*.txt", ".", 5000, NULL);
    uint64_t t_txt = pm_cntvct() - t0;
    size_t txt_cnt = count_nonempty_lines(r_txt.text, r_txt.text_len);
    pm_tool_result_free(&r_txt);

    printf("{\"section\":\"dir_walk\",\"ls_ms\":%.3f,\"find_ts_ms\":%.3f,\"find_txt_ms\":%.3f,\"total_ms\":%.3f,\"ls_count\":%zu,\"ts_count\":%zu,\"txt_count\":%zu,\"peak_rss_kb\":%llu}\n",
        pm_ticks_to_ms(t_ls), pm_ticks_to_ms(t_ts), pm_ticks_to_ms(t_txt),
        pm_ticks_to_ms(t_ls + t_ts + t_txt), ls_cnt, ts_cnt, txt_cnt, (unsigned long long)get_peak_rss_kb());
}

static void bench_multi_edit(const char *work_dir) {
    size_t ok_ops = 0;
    uint64_t diff_bytes = 0;
    uint64_t t0 = pm_cntvct();
    for (int i = 0; i < 30; i++) {
        char fpath[512];
        snprintf(fpath, sizeof(fpath), "%s/medit_%03d.ts", work_dir, i);
        pm_edit_op_t apply_ops[3] = {
            { { "const ALPHA = 100;", 18 }, { "const ALPHA = 101;", 18 } },
            { { "const BETA = 200;", 17 }, { "const BETA = 202;", 17 } },
            { { "const GAMMA = 300;", 18 }, { "const GAMMA = 303;", 18 } }
        };
        pm_tool_result_t e1 = pm_exec_edit(work_dir, fpath, apply_ops, 3, NULL);
        if (!e1.is_error) {
            ok_ops++;
            if (e1.diff) diff_bytes += strlen(e1.diff);
        }
        pm_tool_result_free(&e1);

        pm_edit_op_t rev_ops[3] = {
            { { "const ALPHA = 101;", 18 }, { "const ALPHA = 100;", 18 } },
            { { "const BETA = 202;", 17 }, { "const BETA = 200;", 17 } },
            { { "const GAMMA = 303;", 18 }, { "const GAMMA = 300;", 18 } }
        };
        pm_tool_result_t e2 = pm_exec_edit(work_dir, fpath, rev_ops, 3, NULL);
        if (!e2.is_error) {
            ok_ops++;
            if (e2.diff) diff_bytes += strlen(e2.diff);
        }
        pm_tool_result_free(&e2);
    }
    uint64_t t1 = pm_cntvct();
    printf("{\"section\":\"multi_edit\",\"files\":30,\"ops\":%zu,\"hunks\":180,\"total_ms\":%.3f,\"ms_per_edit\":%.3f,\"diff_bytes\":%llu,\"peak_rss_kb\":%llu}\n",
        ok_ops, pm_ticks_to_ms(t1 - t0), pm_ticks_to_ms(t1 - t0) / 60.0, (unsigned long long)diff_bytes, (unsigned long long)get_peak_rss_kb());
}

static void bench_bash_exec(size_t runs) {
    size_t ok = 0;
    uint64_t bytes = 0;
    uint64_t t0 = pm_cntvct();
    for (size_t i = 0; i < runs; i++) {
        char cmd[64];
        snprintf(cmd, sizeof(cmd), "echo ok_%zu", i);
        pm_tool_result_t r = pm_exec_bash("/tmp", cmd, 5.0, NULL, NULL);
        if (!r.is_error && r.text && strstr(r.text, "ok_")) {
            ok++;
            bytes += r.text_len;
        }
        pm_tool_result_free(&r);
    }
    uint64_t t1 = pm_cntvct();
    double total_ms = pm_ticks_to_ms(t1 - t0);
    printf("{\"section\":\"bash_exec\",\"runs\":%zu,\"completed\":%zu,\"total_ms\":%.3f,\"ms_per_exec\":%.3f,\"bytes\":%llu,\"peak_rss_kb\":%llu}\n",
        runs, ok, total_ms, total_ms / (double)runs, (unsigned long long)bytes, (unsigned long long)get_peak_rss_kb());
}

static void bench_events(size_t count) {
    char path[] = "/tmp/pi-metal-bench-ev-XXXXXX";
    int fd = mkstemp(path);
    if (fd >= 0) close(fd);

    pm_session_t sess;
    pm_session_init(&sess, "/tmp", path, true);
    pm_message_t m = pm_msg_assistant("streaming event payload for transcript append and jsonl serialization", PM_STOP_STOP);

    uint64_t t0 = pm_cntvct();
    for (size_t i = 0; i < count; i++) pm_session_append_message(&sess, &m);
    uint64_t t1 = pm_cntvct();

    struct stat st;
    size_t fbytes = (stat(path, &st) == 0) ? (size_t)st.st_size : 0;
    printf("{\"section\":\"events\",\"count\":%zu,\"total_ms\":%.3f,\"ns_per_event\":%.1f,\"bytes\":%zu,\"peak_rss_kb\":%llu}\n",
        count, pm_ticks_to_ms(t1 - t0), pm_ticks_to_ns(t1 - t0) / (double)count, fbytes, (unsigned long long)get_peak_rss_kb());

    pm_msg_free(&m);
    pm_session_destroy(&sess);
    unlink(path);
}

static void bench_session_tree(void) {
    char path[] = "/tmp/pi-metal-bench-tree-XXXXXX";
    int fd = mkstemp(path);
    if (fd >= 0) close(fd);

    uint64_t t0 = pm_cntvct();
    pm_session_t s;
    pm_session_init(&s, "/tmp", path, true);
    char id200[40] = "";
    for (int i = 0; i < 500; i++) {
        char txt[96];
        snprintf(txt, sizeof(txt), "session tree entry %d with transcript content", i);
        pm_message_t m = (i & 1) ? pm_msg_assistant(txt, PM_STOP_STOP) : pm_msg_user(txt);
        const char *eid = pm_session_append_message(&s, &m);
        if (i == 199 && eid) strncpy(id200, eid, sizeof(id200) - 1);
        pm_msg_free(&m);
    }
    pm_session_destroy(&s);
    uint64_t t_write = pm_cntvct() - t0;

    uint64_t t1 = pm_cntvct();
    pm_session_t loaded;
    pm_session_load(&loaded, path);
    uint64_t t_load = pm_cntvct() - t1;

    uint64_t t2 = pm_cntvct();
    pm_session_branch_to(&loaded, id200);
    char bids[50][40];
    for (int i = 0; i < 50; i++) {
        char txt[96];
        snprintf(txt, sizeof(txt), "branch entry %d after fork", i);
        pm_message_t m = (i & 1) ? pm_msg_assistant(txt, PM_STOP_STOP) : pm_msg_user(txt);
        const char *eid = pm_session_append_message(&loaded, &m);
        bids[i][0] = '\0';
        if (eid) strncpy(bids[i], eid, 39);
        bids[i][39] = '\0';
        pm_msg_free(&m);
    }
    for (int i = 15; i < 25; i++) pm_session_append_context_edit(&loaded, bids[i], NULL);
    for (int i = 25; i < 35; i++) pm_session_append_context_edit(&loaded, bids[i], "edited replacement payload");
    pm_session_append_compaction(&loaded, "Compacted summary of earlier branch turns", bids[10], 12000);
    pm_message_t *proj = NULL;
    size_t proj_cnt = pm_session_project(&loaded, &proj);
    uint64_t t_branch = pm_cntvct() - t2;

    for (size_t i = 0; i < proj_cnt; i++) pm_msg_free(&proj[i]);
    free(proj);
    pm_session_destroy(&loaded);
    unlink(path);

    printf("{\"section\":\"session_tree\",\"write_500_ms\":%.3f,\"reload_ms\":%.3f,\"branch_compact_ms\":%.3f,\"total_ms\":%.3f,\"projected\":%zu,\"peak_rss_kb\":%llu}\n",
        pm_ticks_to_ms(t_write), pm_ticks_to_ms(t_load), pm_ticks_to_ms(t_branch),
        pm_ticks_to_ms(t_write + t_load + t_branch), proj_cnt, (unsigned long long)get_peak_rss_kb());
}

static void bench_mem_scaling(size_t count) {
    uint64_t rss0 = get_peak_rss_kb();
    pm_session_t s;
    pm_session_init(&s, "/tmp", NULL, false);
    pm_message_t m = pm_msg_assistant("message body payload for memory scaling benchmark across large transcripts 0123456789", PM_STOP_STOP);

    uint64_t t0 = pm_cntvct();
    for (size_t i = 0; i < count; i++) pm_session_append_message(&s, &m);
    uint64_t t1 = pm_cntvct();
    uint64_t rss1 = get_peak_rss_kb();
    uint64_t chars = 0;
    for (size_t i = 0; i < s.count; i++) chars += s.entries[i].msg.text_len;

    printf("{\"section\":\"mem_scaling\",\"count\":%zu,\"total_ms\":%.3f,\"rss_before_kb\":%llu,\"peak_rss_kb\":%llu,\"bytes_per_msg\":%.1f,\"chars\":%llu}\n",
        count, pm_ticks_to_ms(t1 - t0), (unsigned long long)rss0, (unsigned long long)rss1,
        (double)(rss1 * 1024u) / (double)count, (unsigned long long)chars);

    pm_msg_free(&m);
    pm_session_destroy(&s);
}

typedef struct {
    size_t target_turns;
    size_t turns;
    size_t tool_calls;
} multi_turn_ctx_t;

static pm_tool_result_t mt_noop_tool(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb on_upd, void *uctx, void *ud) {
    (void)tcid; (void)args; (void)cwd; (void)sig; (void)on_upd; (void)uctx;
    multi_turn_ctx_t *mc = (multi_turn_ctx_t *)ud;
    mc->tool_calls++;
    return pm_tool_result_ok("ok", 2);
}

static pm_message_t mt_stream(const pm_message_t *msgs, size_t cnt, pm_abort_signal_t *sig, void (*on_delta)(const char *, size_t, void *), void *dctx, void *vctx) {
    (void)msgs; (void)cnt; (void)sig; (void)on_delta; (void)dctx;
    multi_turn_ctx_t *mc = (multi_turn_ctx_t *)vctx;
    mc->turns++;
    if (mc->turns < mc->target_turns) {
        pm_message_t m = pm_msg_assistant("", PM_STOP_TOOL_USE);
        char id[32];
        snprintf(id, sizeof(id), "tc-%zu", mc->turns);
        pm_msg_add_tool_call(&m, id, "noop", "{\"path\":\"a.c\"}");
        return m;
    }
    return pm_msg_assistant("finished", PM_STOP_STOP);
}

static void bench_multi_turn(size_t target_turns) {
    multi_turn_ctx_t mc = { target_turns, 0, 0 };
    pm_agent_config_t cfg;
    memset(&cfg, 0, sizeof(cfg));
    cfg.cwd = ".";
    cfg.stream_fn = mt_stream;
    cfg.stream_ctx = &mc;
    cfg.tool_execution = PM_TOOL_EXEC_SEQUENTIAL;
    pm_agent_t ag;
    pm_agent_init(&ag, &cfg);
    pm_tool_def_t td = { "noop", "noop", "noop", PM_TOOL_EXEC_SEQUENTIAL, { "path" }, 1, NULL, mt_noop_tool, &mc };
    pm_tool_registry_add(&ag.tools, td);

    uint64_t t0 = pm_cntvct();
    pm_agent_prompt_text(&ag, "start multi turn loop");
    uint64_t t1 = pm_cntvct();

    double total_ms = pm_ticks_to_ms(t1 - t0);
    printf("{\"section\":\"multi_turn\",\"turns\":%zu,\"tool_calls\":%zu,\"messages\":%zu,\"total_ms\":%.3f,\"us_per_turn\":%.2f,\"peak_rss_kb\":%llu}\n",
        mc.turns, mc.tool_calls, ag.msg_count, total_ms, (total_ms * 1000.0) / (double)target_turns, (unsigned long long)get_peak_rss_kb());
    pm_agent_destroy(&ag);
}

static void bench_subagents(size_t count) {
    pm_subagent_pool_t *pool = pm_subagent_pool_create(0);
    pm_subagent_spec_t *specs = (pm_subagent_spec_t *)calloc(count, sizeof(*specs));
    pm_subagent_result_t *res = (pm_subagent_result_t *)calloc(count, sizeof(*res));
    for (size_t i = 0; i < count; i++) {
        specs[i].id = (uint32_t)i;
        specs[i].prompt = "subagent orchestration benchmark task";
        specs[i].stream_fn = bench_subagent_stream;
    }

    uint64_t t0 = pm_cntvct();
    pm_subagent_run_batch(pool, specs, count, count, NULL, res);
    uint64_t t1 = pm_cntvct();

    size_t completed = 0;
    for (size_t i = 0; i < count; i++) if (atomic_load(&res[i].status) == PM_SUB_COMPLETED) completed++;
    printf("{\"section\":\"subagents\",\"count\":%zu,\"completed\":%zu,\"total_ms\":%.3f,\"us_per_subagent\":%.2f,\"peak_rss_kb\":%llu}\n",
        count, completed, pm_ticks_to_ms(t1 - t0), (pm_ticks_to_ns(t1 - t0) / 1000.0) / (double)count, (unsigned long long)get_peak_rss_kb());

    pm_subagent_results_free(res, count);
    free(specs);
    free(res);
    pm_subagent_pool_destroy(pool);
}

typedef struct {
    const uint8_t *buf;
    size_t len;
    _Atomic(uint64_t) *hash_xor;
} skew_ctx_t;

static pm_message_t skew_stream(const pm_message_t *msgs, size_t cnt, pm_abort_signal_t *sig, void (*on_delta)(const char *, size_t, void *), void *dctx, void *vctx) {
    (void)msgs; (void)cnt; (void)sig; (void)on_delta; (void)dctx;
    skew_ctx_t *sc = (skew_ctx_t *)vctx;
    uint64_t h = pm_fnv1a64(sc->buf, sc->len);
    atomic_fetch_xor_explicit(sc->hash_xor, h, memory_order_relaxed);
    return pm_msg_assistant("ok", PM_STOP_STOP);
}

static void bench_subagents_skewed(void) {
    const size_t n = 256;
    uint8_t *work_buf = (uint8_t *)malloc(160000);
    for (size_t i = 0; i < 160000; i++) work_buf[i] = (uint8_t)(i * 31u + 7u);
    _Atomic(uint64_t) hxor = 0;

    pm_subagent_pool_t *pool = pm_subagent_pool_create(0);
    pm_subagent_spec_t *specs = (pm_subagent_spec_t *)calloc(n, sizeof(*specs));
    skew_ctx_t *ctxs = (skew_ctx_t *)calloc(n, sizeof(*ctxs));
    pm_subagent_result_t *res = (pm_subagent_result_t *)calloc(n, sizeof(*res));
    for (size_t i = 0; i < n; i++) {
        ctxs[i] = (skew_ctx_t){ work_buf, (i % 8 == 0) ? 160000u : 16000u, &hxor };
        specs[i].id = (uint32_t)i;
        specs[i].prompt = "skewed";
        specs[i].stream_fn = skew_stream;
        specs[i].stream_ctx = &ctxs[i];
    }

    uint64_t t0 = pm_cntvct();
    pm_subagent_run_batch(pool, specs, n, n, NULL, res);
    uint64_t t1 = pm_cntvct();

    size_t completed = 0;
    for (size_t i = 0; i < n; i++) if (atomic_load(&res[i].status) == PM_SUB_COMPLETED) completed++;
    printf("{\"section\":\"subagents_skewed\",\"count\":%zu,\"completed\":%zu,\"total_ms\":%.3f,\"hash_xor\":\"%016llx\",\"peak_rss_kb\":%llu}\n",
        n, completed, pm_ticks_to_ms(t1 - t0), (unsigned long long)atomic_load(&hxor), (unsigned long long)get_peak_rss_kb());

    pm_subagent_results_free(res, n);
    free(specs);
    free(ctxs);
    free(res);
    free(work_buf);
    pm_subagent_pool_destroy(pool);
}

typedef struct {
    _Atomic(size_t) started;
    _Atomic(size_t) active;
    _Atomic(size_t) peak;
    pm_abort_signal_t *sig;
    size_t abort_after;
} ctl_ctx_t;

static pm_message_t ctl_stream(const pm_message_t *msgs, size_t cnt, pm_abort_signal_t *sig, void (*on_delta)(const char *, size_t, void *), void *dctx, void *vctx) {
    (void)msgs; (void)cnt; (void)sig; (void)on_delta; (void)dctx;
    ctl_ctx_t *cc = (ctl_ctx_t *)vctx;
    size_t cur = atomic_fetch_add(&cc->active, 1) + 1;
    size_t prev = atomic_load(&cc->peak);
    while (cur > prev && !atomic_compare_exchange_weak(&cc->peak, &prev, cur)) {}
    size_t st = atomic_fetch_add(&cc->started, 1) + 1;
    if (cc->abort_after && st >= cc->abort_after && cc->sig) pm_abort_trigger(cc->sig);
    atomic_fetch_sub(&cc->active, 1);
    return pm_msg_assistant("ok", PM_STOP_STOP);
}

static void bench_subagents_cancel(void) {
    const size_t n = 512;
    pm_subagent_pool_t *pool = pm_subagent_pool_create(0);
    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    ctl_ctx_t cc = { 0, 0, 0, &sig, 8 };
    pm_subagent_spec_t *specs = (pm_subagent_spec_t *)calloc(n, sizeof(*specs));
    pm_subagent_result_t *res = (pm_subagent_result_t *)calloc(n, sizeof(*res));
    for (size_t i = 0; i < n; i++) {
        specs[i].id = (uint32_t)i;
        specs[i].prompt = "cancel";
        specs[i].stream_fn = ctl_stream;
        specs[i].stream_ctx = &cc;
    }

    uint64_t t0 = pm_cntvct();
    pm_subagent_run_batch(pool, specs, n, 8, &sig, res);
    uint64_t t1 = pm_cntvct();

    size_t aborted = 0, completed = 0;
    for (size_t i = 0; i < n; i++) {
        int st = atomic_load(&res[i].status);
        if (st == PM_SUB_ABORTED) aborted++;
        else if (st == PM_SUB_COMPLETED) completed++;
    }
    printf("{\"section\":\"subagents_cancel\",\"count\":%zu,\"completed\":%zu,\"aborted\":%zu,\"total_ms\":%.3f,\"peak_rss_kb\":%llu}\n",
        n, completed, aborted, pm_ticks_to_ms(t1 - t0), (unsigned long long)get_peak_rss_kb());

    pm_subagent_results_free(res, n);
    free(specs);
    free(res);
    pm_subagent_pool_destroy(pool);
}

static void bench_subagents_backpressure(void) {
    const size_t n = 1024;
    const size_t max_c = 32;
    pm_subagent_pool_t *pool = pm_subagent_pool_create(0);
    ctl_ctx_t cc = { 0, 0, 0, NULL, 0 };
    pm_subagent_spec_t *specs = (pm_subagent_spec_t *)calloc(n, sizeof(*specs));
    pm_subagent_result_t *res = (pm_subagent_result_t *)calloc(n, sizeof(*res));
    for (size_t i = 0; i < n; i++) {
        specs[i].id = (uint32_t)i;
        specs[i].prompt = "bp";
        specs[i].stream_fn = ctl_stream;
        specs[i].stream_ctx = &cc;
    }

    uint64_t t0 = pm_cntvct();
    pm_subagent_run_batch(pool, specs, n, max_c, NULL, res);
    uint64_t t1 = pm_cntvct();

    size_t completed = 0;
    for (size_t i = 0; i < n; i++) if (atomic_load(&res[i].status) == PM_SUB_COMPLETED) completed++;
    printf("{\"section\":\"subagents_backpressure\",\"count\":%zu,\"max_concurrency\":%zu,\"completed\":%zu,\"peak_active\":%zu,\"total_ms\":%.3f,\"peak_rss_kb\":%llu}\n",
        n, max_c, completed, atomic_load(&cc.peak), pm_ticks_to_ms(t1 - t0), (unsigned long long)get_peak_rss_kb());

    pm_subagent_results_free(res, n);
    free(specs);
    free(res);
    pm_subagent_pool_destroy(pool);
}

static void bench_tui(void) {
    const uint32_t cols = 100, rows = 30;
    const size_t frames = 300;
    pm_tui_screen_t s;
    pm_tui_screen_init(&s, cols, rows);

    for (uint32_t y = 0; y < 25; y++) {
        char ln[128];
        snprintf(ln, sizeof(ln), "assistant %u plain response line with enough text to represent a transcript row", y + 125);
        pm_tui_draw_text(&s, 1, y, cols - 2, ln, strlen(ln), 0x00F2F3F5u, 0x0017181Au, 0);
    }
    pm_tui_draw_text(&s, 1, 25, cols - 2, "status: idle", 12, 0x008B9099u, 0x0017181Au, PM_ATTR_DIM);
    pm_tui_draw_text(&s, 1, 27, cols - 2, " > ", 3, 0x00FF8A3Du, 0x001E2023u, PM_ATTR_BOLD);
    pm_tui_draw_text(&s, 1, 29, cols - 2, "~/workspaces/pi  main  100k tokens", 34, 0x008B9099u, 0x0017181Au, PM_ATTR_DIM);
    for (int w = 0; w < 20; w++) pm_tui_diff_and_emit(&s);

    size_t static_bytes = 0;
    uint64_t t0 = pm_cntvct();
    for (size_t f = 0; f < frames; f++) static_bytes += pm_tui_diff_and_emit(&s);
    uint64_t t1 = pm_cntvct();
    double static_ms = pm_ticks_to_ms(t1 - t0) / (double)frames;
    double static_ns = pm_ticks_to_ns(t1 - t0) / (double)frames;

    size_t editor_bytes = 0;
    t0 = pm_cntvct();
    for (size_t f = 0; f < frames; f++) {
        uint32_t col = 4u + (uint32_t)(f % 90u);
        pm_tui_put_cell(&s, col, 27, (uint32_t)('a' + (f % 26)), 0x00F2F3F5u, 0x001E2023u, 0);
        editor_bytes += pm_tui_diff_and_emit(&s);
    }
    t1 = pm_cntvct();
    double editor_ms = pm_ticks_to_ms(t1 - t0) / (double)frames;
    double editor_ns = pm_ticks_to_ns(t1 - t0) / (double)frames;

    printf("{\"section\":\"tui\",\"viewport\":\"100x30\",\"frames\":%zu,\"static_ms_per_frame\":%.6f,\"static_ns_per_frame\":%.1f,\"static_bytes_per_frame\":%.1f,\"editor_ms_per_frame\":%.6f,\"editor_ns_per_frame\":%.1f,\"editor_bytes_per_frame\":%.1f,\"peak_rss_kb\":%llu}\n",
        frames, static_ms, static_ns, (double)static_bytes / (double)frames,
        editor_ms, editor_ns, (double)editor_bytes / (double)frames, (unsigned long long)get_peak_rss_kb());

    pm_tui_screen_destroy(&s);
}

static void bench_tui_ext(const char *sub) {
    pm_tui_screen_t s;
    pm_tui_screen_init(&s, 100, 30);

    if (strcmp(sub, "resize") == 0) {
        const uint32_t dims[4][2] = { {80, 24}, {120, 40}, {160, 50}, {100, 30} };
        const size_t cycles = 40;
        size_t bytes = 0;
        uint64_t t0 = pm_cntvct();
        for (size_t i = 0; i < cycles; i++) {
            uint32_t c = dims[i & 3][0], r = dims[i & 3][1];
            pm_tui_screen_resize(&s, c, r);
            pm_tui_draw_box(&s, 0, 0, c, r - 3, 0x0030333Au, 0x001E2023u, "TRANSCRIPT");
            for (uint32_t y = 1; y + 4 < r; y++) {
                char ln[96];
                snprintf(ln, sizeof(ln), "resized row %u in viewport %ux%u", y, c, r);
                pm_tui_draw_text(&s, 2, y, c - 4, ln, strlen(ln), 0x00F2F3F5u, 0x001E2023u, 0);
            }
            bytes += pm_tui_diff_and_emit(&s);
        }
        uint64_t t1 = pm_cntvct();
        printf("{\"section\":\"tui_resize\",\"frames\":%zu,\"total_ms\":%.4f,\"ms_per_frame\":%.6f,\"bytes\":%zu,\"peak_rss_kb\":%llu}\n",
            cycles, pm_ticks_to_ms(t1 - t0), pm_ticks_to_ms(t1 - t0) / (double)cycles, bytes, (unsigned long long)get_peak_rss_kb());
    } else if (strcmp(sub, "scroll") == 0) {
        const size_t total_lines = 10000;
        char **lines = (char **)malloc(total_lines * sizeof(char *));
        size_t *lens = (size_t *)malloc(total_lines * sizeof(size_t));
        for (size_t i = 0; i < total_lines; i++) {
            char tmp[96];
            int n = snprintf(tmp, sizeof(tmp), "line %05zu: transcript row with deterministic payload content for scroll test", i);
            lines[i] = strndup(tmp, (size_t)n);
            lens[i] = (size_t)n;
        }
        const size_t steps = 300;
        size_t bytes = 0;
        uint64_t t0 = pm_cntvct();
        for (size_t st = 0; st < steps; st++) {
            size_t top = (st * 30u) % (total_lines - 28u);
            pm_tui_clear(&s, 0x0017181Au);
            for (uint32_t y = 0; y < 28; y++) {
                pm_tui_draw_text(&s, 1, y, 98, lines[top + y], lens[top + y], 0x00F2F3F5u, 0x0017181Au, 0);
            }
            bytes += pm_tui_diff_and_emit(&s);
        }
        uint64_t t1 = pm_cntvct();
        printf("{\"section\":\"tui_scroll_10k\",\"lines\":%zu,\"frames\":%zu,\"total_ms\":%.4f,\"ms_per_frame\":%.6f,\"bytes\":%zu,\"peak_rss_kb\":%llu}\n",
            total_lines, steps, pm_ticks_to_ms(t1 - t0), pm_ticks_to_ms(t1 - t0) / (double)steps, bytes, (unsigned long long)get_peak_rss_kb());
        for (size_t i = 0; i < total_lines; i++) free(lines[i]);
        free(lines);
        free(lens);
    } else if (strcmp(sub, "stream") == 0) {
        const size_t frames = 500;
        pm_buf_t txt;
        pm_buf_init(&txt, 4096);
        size_t bytes = 0;
        uint64_t t0 = pm_cntvct();
        for (size_t f = 0; f < frames; f++) {
            pm_buf_append(&txt, "token ", 6);
            size_t rows_used = (txt.len + 95u) / 96u;
            size_t start_row = rows_used > 24 ? rows_used - 24 : 0;
            for (uint32_t y = 0; y < 24 && start_row + y < rows_used; y++) {
                size_t off = (start_row + y) * 96u;
                size_t l = txt.len - off;
                if (l > 96u) l = 96u;
                pm_tui_draw_text(&s, 2, y + 1, 96, txt.data + off, l, 0x00F2F3F5u, 0x001E2023u, 0);
            }
            bytes += pm_tui_diff_and_emit(&s);
        }
        uint64_t t1 = pm_cntvct();
        printf("{\"section\":\"tui_stream\",\"frames\":%zu,\"total_ms\":%.4f,\"ms_per_frame\":%.6f,\"bytes\":%zu,\"peak_rss_kb\":%llu}\n",
            frames, pm_ticks_to_ms(t1 - t0), pm_ticks_to_ms(t1 - t0) / (double)frames, bytes, (unsigned long long)get_peak_rss_kb());
        pm_buf_free(&txt);
    } else if (strcmp(sub, "markdown") == 0) {
        static const char *md[12] = {
            "# Native ARM64 Harness Report",
            "Benchmarks show **zero-copy JSON** and `NEON` cell diffing.",
            "## Hot Path Breakdown",
            "Use `pm_arena_alloc` for **sub-nanosecond** bump allocations.",
            "```c",
            "uint64_t h = pm_fnv1a64(ptr, len);",
            "int32_t idx = pm_tool_dispatch_asm(tbl, h, ptr, len);",
            "```",
            "Results stay **deterministic** under `cntvct_el0` sampling.",
            "## Metal 3 and Metal 4 Crossover",
            "Resident UMA scans saturate **GPU bandwidth** at `64 MB`.",
            "All **17 ported test suites** pass with `0 warnings`."
        };
        const size_t frames = 200;
        size_t bytes = 0;
        uint64_t t0 = pm_cntvct();
        for (size_t f = 0; f < frames; f++) {
            bool in_code = false;
            for (uint32_t i = 0; i < 12; i++) {
                const char *ln = md[(i + f) % 12];
                size_t ll = strlen(ln);
                if (ll >= 3 && !memcmp(ln, "```", 3)) in_code = !in_code;
                pm_tui_draw_markdown_line(&s, 2, i + 1, 96, ln, ll, in_code, 0x001E2023u);
            }
            bytes += pm_tui_diff_and_emit(&s);
        }
        uint64_t t1 = pm_cntvct();
        printf("{\"section\":\"tui_markdown\",\"frames\":%zu,\"total_ms\":%.4f,\"ms_per_frame\":%.6f,\"bytes\":%zu,\"peak_rss_kb\":%llu}\n",
            frames, pm_ticks_to_ms(t1 - t0), pm_ticks_to_ms(t1 - t0) / (double)frames, bytes, (unsigned long long)get_peak_rss_kb());
    } else if (strcmp(sub, "dashboard") == 0) {
        const size_t frames = 200;
        uint8_t states[64];
        size_t bytes = 0;
        uint64_t t0 = pm_cntvct();
        for (size_t f = 0; f < frames; f++) {
            for (size_t i = 0; i < 64; i++) states[i] = (uint8_t)((i + f) % 5u);
            pm_tui_draw_box(&s, 0, 0, 62, 27, 0x0030333Au, 0x001E2023u, "TRANSCRIPT");
            pm_tui_draw_subagent_grid(&s, 63, 0, 37, 27, states, 64);
            char hdr[96];
            int n = snprintf(hdr, sizeof(hdr), "active=%zu completed=%zu frame=%zu", (f % 16) + 1, f, f);
            pm_tui_draw_text(&s, 1, 28, 98, hdr, (size_t)n, 0x00FF8A3Du, 0x0017181Au, PM_ATTR_BOLD);
            bytes += pm_tui_diff_and_emit(&s);
        }
        uint64_t t1 = pm_cntvct();
        printf("{\"section\":\"tui_dashboard_64\",\"frames\":%zu,\"total_ms\":%.4f,\"ms_per_frame\":%.6f,\"bytes\":%zu,\"peak_rss_kb\":%llu}\n",
            frames, pm_ticks_to_ms(t1 - t0), pm_ticks_to_ms(t1 - t0) / (double)frames, bytes, (unsigned long long)get_peak_rss_kb());
    }

    pm_tui_screen_destroy(&s);
}

static size_t cpu_grep_count(const uint8_t *corpus, size_t len, const uint8_t *pat, size_t plen) {
    size_t hits = 0;
    size_t pos = 0;
    while (pos + plen <= len) {
        int64_t rel = pm_neon_find_substr(corpus + pos, len - pos, pat, plen);
        if (rel < 0) break;
        hits++;
        pos += (size_t)rel + 1;
    }
    return hits;
}

static size_t cpu_grep_ci_count(const uint8_t *corpus, size_t len, const uint8_t *pat_lo, size_t plen) {
    size_t hits = 0;
    const size_t chunk = 65536;
    uint8_t *tmp = (uint8_t *)malloc(chunk + plen);
    for (size_t off = 0; off < len;) {
        size_t take = len - off;
        if (take > chunk) take = chunk;
        size_t scan = take + (off + take < len ? plen - 1 : 0);
        if (off + scan > len) scan = len - off;
        pm_neon_to_lower(tmp, corpus + off, scan);
        size_t pos = 0;
        while (pos + plen <= scan) {
            int64_t rel = pm_neon_find_substr(tmp + pos, scan - pos, pat_lo, plen);
            if (rel < 0) break;
            if (pos + (size_t)rel < take) hits++;
            pos += (size_t)rel + 1;
        }
        off += take;
    }
    free(tmp);
    return hits;
}

static void bench_metal(void) {
    pm_metal_info_t info;
    int mrc = pm_metal_init(&info);
    bool avail = (mrc == 0 && info.available);
    printf("{\"section\":\"metal\",\"available\":%s,\"metal4\":%s,\"device\":\"%s\",\"grep\":[",
        avail ? "true" : "false", info.metal4_active ? "true" : "false", info.device_name);

    const size_t sizes[7] = {
        4u * 1024u, 64u * 1024u, 1024u * 1024u, 16u * 1024u * 1024u,
        64u * 1024u * 1024u, 128u * 1024u * 1024u, 256u * 1024u * 1024u
    };
    const char *pat = "PI_METAL_BENCH_NEEDLE";
    size_t plen = strlen(pat);

    for (int s = 0; s < 7; s++) {
        size_t sz = sizes[s];
        pm_metal_buf_t *rbuf = avail ? pm_metal_buf_create(sz) : NULL;
        uint8_t *buf = rbuf ? (uint8_t *)pm_metal_buf_data(rbuf) : (uint8_t *)malloc(sz);
        if (!buf) continue;
        memset(buf, 'x', sz);
        size_t stride = sz / 32;
        for (size_t i = 0; i < 32; i++) {
            size_t off = i * stride + 13;
            if (off + plen < sz) memcpy(buf + off, pat, plen);
        }

        size_t cpu_hits = cpu_grep_count(buf, sz, (const uint8_t *)pat, plen);
        uint64_t t0 = pm_cntvct();
        cpu_hits = cpu_grep_count(buf, sz, (const uint8_t *)pat, plen);
        uint64_t t1 = pm_cntvct();
        double cpu_ms = pm_ticks_to_ms(t1 - t0);

        double gpu_ms = -1.0;
        size_t gpu_hits = 0;
        if (rbuf) {
            pm_gpu_match_t out[64];
            pm_metal_grep_resident(rbuf, sz, (const uint8_t *)pat, plen, false, out, 64, &gpu_hits);
            t0 = pm_cntvct();
            pm_metal_grep_resident(rbuf, sz, (const uint8_t *)pat, plen, false, out, 64, &gpu_hits);
            t1 = pm_cntvct();
            gpu_ms = pm_ticks_to_ms(t1 - t0);
        }

        if (s > 0) printf(",");
        printf("{\"bytes\":%zu,\"cpu_neon_ms\":%.4f,\"cpu_hits\":%zu,\"metal_ms\":%.4f,\"metal_hits\":%zu,\"cpu_gbps\":%.2f,\"metal_gbps\":%.2f}",
            sz, cpu_ms, cpu_hits, gpu_ms, gpu_hits,
            ((double)sz / 1e9) / (cpu_ms / 1000.0),
            gpu_ms > 0.0 ? (((double)sz / 1e9) / (gpu_ms / 1000.0)) : 0.0);
        if (rbuf) pm_metal_buf_destroy(rbuf);
        else free(buf);
    }

    printf("],\"grep_ci\":[");
    const size_t ci_sizes[2] = { 16u * 1024u * 1024u, 64u * 1024u * 1024u };
    const char *pat_lo = "pi_metal_bench_needle";
    for (int s = 0; s < 2; s++) {
        size_t sz = ci_sizes[s];
        pm_metal_buf_t *rbuf = avail ? pm_metal_buf_create(sz) : NULL;
        uint8_t *buf = rbuf ? (uint8_t *)pm_metal_buf_data(rbuf) : (uint8_t *)malloc(sz);
        memset(buf, 'X', sz);
        size_t stride = sz / 32;
        for (size_t i = 0; i < 32; i++) {
            size_t off = i * stride + 13;
            if (off + plen < sz) memcpy(buf + off, (i & 1) ? pat : pat_lo, plen);
        }
        size_t cpu_hits = cpu_grep_ci_count(buf, sz, (const uint8_t *)pat_lo, plen);
        uint64_t t0 = pm_cntvct();
        cpu_hits = cpu_grep_ci_count(buf, sz, (const uint8_t *)pat_lo, plen);
        uint64_t t1 = pm_cntvct();
        double cpu_ms = pm_ticks_to_ms(t1 - t0);

        double gpu_ms = -1.0;
        size_t gpu_hits = 0;
        if (rbuf) {
            pm_gpu_match_t out[64];
            pm_metal_grep_resident(rbuf, sz, (const uint8_t *)pat, plen, true, out, 64, &gpu_hits);
            t0 = pm_cntvct();
            pm_metal_grep_resident(rbuf, sz, (const uint8_t *)pat, plen, true, out, 64, &gpu_hits);
            t1 = pm_cntvct();
            gpu_ms = pm_ticks_to_ms(t1 - t0);
        }
        if (s > 0) printf(",");
        printf("{\"bytes\":%zu,\"cpu_neon_ms\":%.4f,\"cpu_hits\":%zu,\"metal_ms\":%.4f,\"metal_hits\":%zu}",
            sz, cpu_ms, cpu_hits, gpu_ms, gpu_hits);
        if (rbuf) pm_metal_buf_destroy(rbuf);
        else free(buf);
    }

    size_t msz = 64u * 1024u * 1024u;
    const uint8_t *mpats[8] = {
        (const uint8_t *)"ALPHA_TOK_01", (const uint8_t *)"BRAVO_TOK_02",
        (const uint8_t *)"CHARL_TOK_03", (const uint8_t *)"DELTA_TOK_04",
        (const uint8_t *)"ECHO__TOK_05", (const uint8_t *)"FOXTR_TOK_06",
        (const uint8_t *)"GOLF__TOK_07", (const uint8_t *)"HOTEL_TOK_08"
    };
    uint32_t mlens[8] = { 12, 12, 12, 12, 12, 12, 12, 12 };
    pm_metal_buf_t *mrb = avail ? pm_metal_buf_create(msz) : NULL;
    uint8_t *mbuf = mrb ? (uint8_t *)pm_metal_buf_data(mrb) : (uint8_t *)malloc(msz);
    memset(mbuf, 'z', msz);
    for (size_t i = 0; i < 64; i++) {
        size_t off = i * (msz / 64u) + 37u;
        memcpy(mbuf + off, mpats[i & 7u], 12);
    }
    size_t cpu_mhits = 0;
    uint64_t t0m = pm_cntvct();
    for (int k = 0; k < 8; k++) cpu_mhits += cpu_grep_count(mbuf, msz, mpats[k], mlens[k]);
    uint64_t t1m = pm_cntvct();
    double cpu_multi_ms = pm_ticks_to_ms(t1m - t0m);

    double gpu_multi_ms = -1.0;
    size_t gpu_mhits = 0;
    if (mrb) {
        pm_gpu_match_t mout[128];
        pm_metal_multi_grep_resident(mrb, msz, mpats, mlens, 8, false, mout, 128, &gpu_mhits);
        t0m = pm_cntvct();
        pm_metal_multi_grep_resident(mrb, msz, mpats, mlens, 8, false, mout, 128, &gpu_mhits);
        t1m = pm_cntvct();
        gpu_multi_ms = pm_ticks_to_ms(t1m - t0m);
        pm_metal_buf_destroy(mrb);
    } else free(mbuf);

    printf("],\"multi_grep_8pat_64m\":{\"bytes\":%zu,\"patterns\":8,\"cpu_neon_ms\":%.4f,\"cpu_hits\":%zu,\"metal_ms\":%.4f,\"metal_hits\":%zu},\"batch_hash\":[",
        msz, cpu_multi_ms, cpu_mhits, gpu_multi_ms, gpu_mhits);

    const size_t doc_tiers[3] = { 1024u, 16384u, 65536u };
    const char *q = "context_needle";
    size_t qlen = strlen(q);
    for (int ti = 0; ti < 3; ti++) {
        size_t doc_n = doc_tiers[ti], doc_len = 1024u, corp_bytes = doc_n * doc_len;
        void *hmem = NULL;
        if (posix_memalign(&hmem, 16384, corp_bytes) != 0) continue;
        uint8_t *hc = (uint8_t *)hmem;
        uint32_t *offs = (uint32_t *)malloc(doc_n * 4);
        uint32_t *lens = (uint32_t *)malloc(doc_n * 4);
        uint64_t *gpu_h = (uint64_t *)calloc(doc_n, 8);
        uint32_t *gpu_s = (uint32_t *)calloc(doc_n, 4);
        memset(hc, 'a', corp_bytes);
        for (size_t i = 0; i < doc_n; i++) {
            offs[i] = (uint32_t)(i * doc_len);
            lens[i] = (uint32_t)doc_len;
            hc[offs[i]] = (uint8_t)('a' + (i % 26));
            if ((i & 7u) == 0) memcpy(hc + offs[i] + 128, q, qlen);
        }
        uint64_t t0h = pm_cntvct();
        uint64_t cpu_xor = 0;
        uint32_t cpu_sc = 0;
        for (size_t i = 0; i < doc_n; i++) {
            cpu_xor ^= pm_fnv1a64(hc + offs[i], lens[i]);
            if (pm_neon_find_substr(hc + offs[i], lens[i], (const uint8_t *)q, qlen) >= 0) cpu_sc++;
        }
        uint64_t t1h = pm_cntvct();
        double cpu_h_ms = pm_ticks_to_ms(t1h - t0h);

        double gpu_h_ms = -1.0;
        uint64_t gpu_xor = 0;
        uint32_t gpu_sc = 0;
        if (avail) {
            pm_metal_batch_hash_score(hc, offs, lens, doc_n, (const uint8_t *)q, qlen, gpu_h, gpu_s);
            t0h = pm_cntvct();
            pm_metal_batch_hash_score(hc, offs, lens, doc_n, (const uint8_t *)q, qlen, gpu_h, gpu_s);
            t1h = pm_cntvct();
            gpu_h_ms = pm_ticks_to_ms(t1h - t0h);
            for (size_t i = 0; i < doc_n; i++) { gpu_xor ^= gpu_h[i]; gpu_sc += gpu_s[i]; }
        }
        if (ti > 0) printf(",");
        printf("{\"docs\":%zu,\"bytes\":%zu,\"cpu_ms\":%.4f,\"metal_ms\":%.4f,\"cpu_scores\":%u,\"metal_scores\":%u,\"hash_parity\":%s}",
            doc_n, corp_bytes, cpu_h_ms, gpu_h_ms, cpu_sc, gpu_sc, (cpu_xor == gpu_xor) ? "true" : "false");
        free(hc); free(offs); free(lens); free(gpu_h); free(gpu_s);
    }

    size_t scnt = 65536;
    pm_gpu_subagent_slot_t *slots = (pm_gpu_subagent_slot_t *)calloc(scnt, sizeof(*slots));
    for (size_t i = 0; i < scnt; i++) {
        slots[i].status = (i % 8 == 0) ? PM_SUB_FAILED : PM_SUB_COMPLETED;
        slots[i].tool_calls = (uint32_t)(i % 5);
        slots[i].tokens = 256 + (i & 1023u);
        slots[i].latency_ticks = 1000 + i;
    }
    uint64_t t0 = pm_cntvct();
    uint64_t cpu_tok = 0, cpu_max = 0;
    uint32_t cpu_comp = 0;
    for (size_t i = 0; i < scnt; i++) {
        if (slots[i].status == PM_SUB_COMPLETED) cpu_comp++;
        cpu_tok += slots[i].tokens;
        if (slots[i].latency_ticks > cpu_max) cpu_max = slots[i].latency_ticks;
    }
    uint64_t t1 = pm_cntvct();
    double cpu_red_ms = pm_ticks_to_ms(t1 - t0);

    pm_gpu_subagent_summary_t gsum;
    memset(&gsum, 0, sizeof(gsum));
    double gpu_red_ms = -1.0;
    if (avail) {
        pm_metal_subagent_reduce(slots, scnt, &gsum);
        t0 = pm_cntvct();
        pm_metal_subagent_reduce(slots, scnt, &gsum);
        t1 = pm_cntvct();
        gpu_red_ms = pm_ticks_to_ms(t1 - t0);
    }
    free(slots);

    printf("],\"reduce_65536\":{\"cpu_ms\":%.4f,\"metal_ms\":%.4f,\"cpu_completed\":%u,\"metal_completed\":%u,\"cpu_tokens\":%llu,\"metal_tokens\":%llu},\"peak_rss_kb\":%llu}\n",
        cpu_red_ms, gpu_red_ms, cpu_comp, gsum.total_completed, (unsigned long long)cpu_tok, (unsigned long long)gsum.total_tokens, (unsigned long long)get_peak_rss_kb());
}

static void bench_stream_delta_cb(const char *delta, size_t len, void *dctx) {
    (void)delta;
    size_t *acc = (size_t *)dctx;
    *acc += len;
}

static void bench_stream_api(const char *provider, const char *base_url, size_t turns) {
    bool is_anth = (provider && strcmp(provider, "anthropic") == 0);
    pm_provider_config_t cfg;
    memset(&cfg, 0, sizeof(cfg));
    cfg.kind = is_anth ? PM_PROV_ANTHROPIC : PM_PROV_OPENAI;
    cfg.base_url = base_url;
    cfg.model = is_anth ? "claude-bench" : "gpt-bench";
    cfg.max_tokens = 1024;
    pm_message_t user = pm_msg_user("read Makefile");
    size_t text_chars = 0;
    size_t tool_calls = 0;
    uint64_t t0 = pm_cntvct();
    for (size_t i = 0; i < turns; i++) {
        pm_message_t m = pm_provider_stream(&user, 1, NULL, bench_stream_delta_cb, &text_chars, &cfg);
        tool_calls += m.tool_call_count;
        pm_msg_free(&m);
    }
    uint64_t t1 = pm_cntvct();
    double ms = pm_ticks_to_ms(t1 - t0);
    printf("{\"section\":\"stream_api\",\"provider\":\"%s\",\"turns\":%zu,\"text_chars\":%zu,\"tool_calls\":%zu,\"total_ms\":%.4f,\"ms_per_turn\":%.4f,\"peak_rss_kb\":%llu}\n",
        is_anth ? "anthropic" : "openai", turns, text_chars, tool_calls, ms, turns ? (ms / (double)turns) : 0.0, (unsigned long long)get_peak_rss_kb());
    pm_msg_free(&user);
}

int pm_run_benchmarks(int argc, char **argv) {
    const char *mode = (argc > 1) ? argv[1] : "all";
    if (!strcmp(mode, "micro")) { bench_micro(); return 0; }
    if (!strcmp(mode, "tool_dispatch")) { bench_tool_dispatch(argc > 2 ? (size_t)strtoull(argv[2], NULL, 10) : 100000u); return 0; }
    if (!strcmp(mode, "file_tools")) { bench_file_tools(argc > 2 ? argv[2] : "."); return 0; }
    if (!strcmp(mode, "dir_walk")) { bench_dir_walk(argc > 2 ? argv[2] : "."); return 0; }
    if (!strcmp(mode, "multi_edit")) { bench_multi_edit(argc > 2 ? argv[2] : "."); return 0; }
    if (!strcmp(mode, "bash_exec")) { bench_bash_exec(argc > 2 ? (size_t)strtoull(argv[2], NULL, 10) : 20u); return 0; }
    if (!strcmp(mode, "events")) { bench_events(argc > 2 ? (size_t)strtoull(argv[2], NULL, 10) : 10000u); return 0; }
    if (!strcmp(mode, "session_tree")) { bench_session_tree(); return 0; }
    if (!strcmp(mode, "mem_scaling")) { bench_mem_scaling(argc > 2 ? (size_t)strtoull(argv[2], NULL, 10) : 10000u); return 0; }
    if (!strcmp(mode, "multi_turn")) { bench_multi_turn(argc > 2 ? (size_t)strtoull(argv[2], NULL, 10) : 100u); return 0; }
    if (!strcmp(mode, "subagents")) { bench_subagents(argc > 2 ? (size_t)strtoull(argv[2], NULL, 10) : 256u); return 0; }
    if (!strcmp(mode, "subagents_skewed")) { bench_subagents_skewed(); return 0; }
    if (!strcmp(mode, "subagents_cancel")) { bench_subagents_cancel(); return 0; }
    if (!strcmp(mode, "subagents_backpressure")) { bench_subagents_backpressure(); return 0; }
    if (!strcmp(mode, "tui")) { bench_tui(); return 0; }
    if (!strcmp(mode, "tui_ext")) { bench_tui_ext(argc > 2 ? argv[2] : "resize"); return 0; }
    if (!strcmp(mode, "metal")) { bench_metal(); return 0; }
    if (!strcmp(mode, "stream_api")) { bench_stream_api(argc > 2 ? argv[2] : "openai", argc > 3 ? argv[3] : "", argc > 4 ? (size_t)strtoull(argv[4], NULL, 10) : 20u); return 0; }

    bench_micro();
    bench_tool_dispatch(100000);
    bench_events(10000);
    bench_session_tree();
    bench_multi_turn(100);
    bench_subagents(256);
    bench_tui();
    bench_metal();
    return 0;
}
