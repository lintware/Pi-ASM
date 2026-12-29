#include "pi_metal.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <unistd.h>

static uint64_t get_peak_rss_kb(void) {
    struct rusage ru;
    if (getrusage(RUSAGE_SELF, &ru) == 0) {
        return (uint64_t)(ru.ru_maxrss / 1024);
    }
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
    const char *names[7] = { "read", "write", "edit", "ls", "find", "grep", "bash" };
    size_t lens[7];
    uint64_t hashes[7];
    for (int i = 0; i < 7; i++) {
        lens[i] = strlen(names[i]);
        hashes[i] = pm_fnv1a64(names[i], lens[i]);
    }
    const size_t n_disp = 1000000;
    t0 = pm_cntvct();
    for (size_t i = 0; i < n_disp; i++) {
        size_t k = i % 7;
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

static void bench_events(size_t count) {
    char path[] = "/tmp/pi-metal-bench-ev-XXXXXX";
    int fd = mkstemp(path);
    if (fd >= 0) close(fd);

    pm_session_t sess;
    pm_session_init(&sess, "/tmp", path, true);
    pm_message_t m = pm_msg_assistant("streaming event payload for transcript append and jsonl serialization", PM_STOP_STOP);

    uint64_t t0 = pm_cntvct();
    for (size_t i = 0; i < count; i++) {
        pm_session_append_message(&sess, &m);
    }
    uint64_t t1 = pm_cntvct();

    struct stat st;
    size_t fbytes = (stat(path, &st) == 0) ? (size_t)st.st_size : 0;
    printf("{\"section\":\"events\",\"count\":%zu,\"total_ms\":%.3f,\"ns_per_event\":%.1f,\"bytes\":%zu,\"peak_rss_kb\":%llu}\n",
        count, pm_ticks_to_ms(t1 - t0), pm_ticks_to_ns(t1 - t0) / (double)count, fbytes, (unsigned long long)get_peak_rss_kb());

    pm_msg_free(&m);
    pm_session_destroy(&sess);
    unlink(path);
}

static void bench_subagents(size_t count) {
    pm_subagent_pool_t *pool = pm_subagent_pool_create(0);
    pm_subagent_spec_t *specs = (pm_subagent_spec_t *)calloc(count, sizeof(pm_subagent_spec_t));
    pm_subagent_result_t *res = (pm_subagent_result_t *)calloc(count, sizeof(pm_subagent_result_t));
    for (size_t i = 0; i < count; i++) {
        specs[i].id = (uint32_t)i;
        specs[i].prompt = "subagent orchestration benchmark task";
        specs[i].stream_fn = bench_subagent_stream;
    }

    uint64_t t0 = pm_cntvct();
    pm_subagent_run_batch(pool, specs, count, count, NULL, res);
    uint64_t t1 = pm_cntvct();

    size_t completed = 0;
    for (size_t i = 0; i < count; i++) {
        if (atomic_load(&res[i].status) == PM_SUB_COMPLETED) completed++;
    }
    printf("{\"section\":\"subagents\",\"count\":%zu,\"completed\":%zu,\"total_ms\":%.3f,\"us_per_subagent\":%.2f,\"peak_rss_kb\":%llu}\n",
        count, completed, pm_ticks_to_ms(t1 - t0), (pm_ticks_to_ns(t1 - t0) / 1000.0) / (double)count, (unsigned long long)get_peak_rss_kb());

    pm_subagent_results_free(res, count);
    free(specs);
    free(res);
    pm_subagent_pool_destroy(pool);
}

static void bench_tui(void) {
    const uint32_t cols = 100;
    const uint32_t rows = 30;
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
    for (size_t f = 0; f < frames; f++) {
        static_bytes += pm_tui_diff_and_emit(&s);
    }
    uint64_t t1 = pm_cntvct();
    double static_ms_frame = pm_ticks_to_ms(t1 - t0) / (double)frames;
    double static_ns_frame = pm_ticks_to_ns(t1 - t0) / (double)frames;

    size_t editor_bytes = 0;
    t0 = pm_cntvct();
    for (size_t f = 0; f < frames; f++) {
        uint32_t col = 4u + (uint32_t)(f % 90u);
        pm_tui_put_cell(&s, col, 27, (uint32_t)('a' + (f % 26)), 0x00F2F3F5u, 0x001E2023u, 0);
        editor_bytes += pm_tui_diff_and_emit(&s);
    }
    t1 = pm_cntvct();
    double editor_ms_frame = pm_ticks_to_ms(t1 - t0) / (double)frames;
    double editor_ns_frame = pm_ticks_to_ns(t1 - t0) / (double)frames;

    printf("{\"section\":\"tui\",\"viewport\":\"100x30\",\"frames\":%zu,\"static_ms_per_frame\":%.6f,\"static_ns_per_frame\":%.1f,\"static_bytes_per_frame\":%.1f,\"editor_ms_per_frame\":%.6f,\"editor_ns_per_frame\":%.1f,\"editor_bytes_per_frame\":%.1f,\"peak_rss_kb\":%llu}\n",
        frames, static_ms_frame, static_ns_frame, (double)static_bytes / (double)frames,
        editor_ms_frame, editor_ns_frame, (double)editor_bytes / (double)frames, (unsigned long long)get_peak_rss_kb());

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

static void bench_metal(void) {
    pm_metal_info_t info;
    int mrc = pm_metal_init(&info);
    printf("{\"section\":\"metal\",\"available\":%s,\"metal4\":%s,\"device\":\"%s\",\"grep\":[",
        (mrc == 0 && info.available) ? "true" : "false",
        info.metal4_active ? "true" : "false",
        info.device_name);

    const size_t sizes[5] = { 64u * 1024u, 1024u * 1024u, 16u * 1024u * 1024u, 64u * 1024u * 1024u, 128u * 1024u * 1024u };
    const char *pat = "PI_METAL_BENCH_NEEDLE";
    size_t plen = strlen(pat);

    for (int s = 0; s < 5; s++) {
        size_t sz = sizes[s];
        void *mem = NULL;
        if (posix_memalign(&mem, 16384, sz) != 0) continue;
        uint8_t *buf = (uint8_t *)mem;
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
        if (mrc == 0 && info.available) {
            pm_gpu_match_t out[64];
            pm_metal_buf_t *rbuf = pm_metal_buf_create(sz);
            if (rbuf) {
                memcpy(pm_metal_buf_data(rbuf), buf, sz);
                pm_metal_grep_resident(rbuf, sz, (const uint8_t *)pat, plen, false, out, 64, &gpu_hits);
                t0 = pm_cntvct();
                pm_metal_grep_resident(rbuf, sz, (const uint8_t *)pat, plen, false, out, 64, &gpu_hits);
                t1 = pm_cntvct();
                gpu_ms = pm_ticks_to_ms(t1 - t0);
                pm_metal_buf_destroy(rbuf);
            }
        }

        if (s > 0) printf(",");
        printf("{\"bytes\":%zu,\"cpu_neon_ms\":%.4f,\"cpu_hits\":%zu,\"metal_ms\":%.4f,\"metal_hits\":%zu,\"cpu_gbps\":%.2f,\"metal_gbps\":%.2f}",
            sz, cpu_ms, cpu_hits, gpu_ms, gpu_hits,
            ((double)sz / 1e9) / (cpu_ms / 1000.0),
            gpu_ms > 0.0 ? (((double)sz / 1e9) / (gpu_ms / 1000.0)) : 0.0);
        free(buf);
    }

    size_t doc_n = 16384;
    size_t doc_len = 1024;
    size_t corp_bytes = doc_n * doc_len;
    void *hmem = NULL;
    if (posix_memalign(&hmem, 16384, corp_bytes) == 0) {
        uint8_t *hc = (uint8_t *)hmem;
        uint32_t *offs = (uint32_t *)malloc(doc_n * sizeof(uint32_t));
        uint32_t *lens = (uint32_t *)malloc(doc_n * sizeof(uint32_t));
        uint64_t *cpu_h = (uint64_t *)malloc(doc_n * sizeof(uint64_t));
        uint32_t *cpu_s = (uint32_t *)malloc(doc_n * sizeof(uint32_t));
        uint64_t *gpu_h = (uint64_t *)calloc(doc_n, sizeof(uint64_t));
        uint32_t *gpu_s = (uint32_t *)calloc(doc_n, sizeof(uint32_t));
        memset(hc, 'a', corp_bytes);
        const char *q = "context_needle";
        size_t qlen = strlen(q);
        for (size_t i = 0; i < doc_n; i++) {
            offs[i] = (uint32_t)(i * doc_len);
            lens[i] = (uint32_t)doc_len;
            hc[offs[i]] = (uint8_t)('a' + (i % 26));
            if ((i & 7u) == 0) memcpy(hc + offs[i] + 128, q, qlen);
        }

        uint64_t t0h = pm_cntvct();
        uint64_t cpu_xor = 0;
        uint32_t cpu_score_sum = 0;
        for (size_t i = 0; i < doc_n; i++) {
            cpu_h[i] = pm_fnv1a64(hc + offs[i], lens[i]);
            cpu_xor ^= cpu_h[i];
            int64_t hit = pm_neon_find_substr(hc + offs[i], lens[i], (const uint8_t *)q, qlen);
            cpu_s[i] = hit >= 0 ? 1u : 0u;
            cpu_score_sum += cpu_s[i];
        }
        uint64_t t1h = pm_cntvct();
        double cpu_hash_ms = pm_ticks_to_ms(t1h - t0h);

        double gpu_hash_ms = -1.0;
        uint64_t gpu_xor = 0;
        uint32_t gpu_score_sum = 0;
        if (mrc == 0 && info.available) {
            pm_metal_batch_hash_score(hc, offs, lens, doc_n, (const uint8_t *)q, qlen, gpu_h, gpu_s);
            t0h = pm_cntvct();
            pm_metal_batch_hash_score(hc, offs, lens, doc_n, (const uint8_t *)q, qlen, gpu_h, gpu_s);
            t1h = pm_cntvct();
            gpu_hash_ms = pm_ticks_to_ms(t1h - t0h);
            for (size_t i = 0; i < doc_n; i++) {
                gpu_xor ^= gpu_h[i];
                gpu_score_sum += gpu_s[i];
            }
        }
        printf("],\"batch_hash_16k\":{\"docs\":%zu,\"bytes\":%zu,\"cpu_ms\":%.4f,\"metal_ms\":%.4f,\"cpu_scores\":%u,\"metal_scores\":%u,\"hash_parity\":%s",
            doc_n, corp_bytes, cpu_hash_ms, gpu_hash_ms, cpu_score_sum, gpu_score_sum,
            (cpu_xor == gpu_xor) ? "true" : "false");
        free(hc);
        free(offs);
        free(lens);
        free(cpu_h);
        free(cpu_s);
        free(gpu_h);
        free(gpu_s);
    } else {
        printf("],\"batch_hash_16k\":{");
    }

    size_t scnt = 65536;
    pm_gpu_subagent_slot_t *slots = (pm_gpu_subagent_slot_t *)calloc(scnt, sizeof(pm_gpu_subagent_slot_t));
    for (size_t i = 0; i < scnt; i++) {
        slots[i].status = (i % 8 == 0) ? PM_SUB_FAILED : PM_SUB_COMPLETED;
        slots[i].tool_calls = (uint32_t)(i % 5);
        slots[i].tokens = 256 + (i & 1023u);
        slots[i].latency_ticks = 1000 + i;
    }

    uint64_t t0 = pm_cntvct();
    uint64_t cpu_tok = 0, cpu_max_lat = 0;
    uint32_t cpu_comp = 0;
    for (size_t i = 0; i < scnt; i++) {
        if (slots[i].status == PM_SUB_COMPLETED) cpu_comp++;
        cpu_tok += slots[i].tokens;
        if (slots[i].latency_ticks > cpu_max_lat) cpu_max_lat = slots[i].latency_ticks;
    }
    uint64_t t1 = pm_cntvct();
    double cpu_red_ms = pm_ticks_to_ms(t1 - t0);

    pm_gpu_subagent_summary_t gsum;
    memset(&gsum, 0, sizeof(gsum));
    double gpu_red_ms = -1.0;
    if (mrc == 0 && info.available) {
        pm_metal_subagent_reduce(slots, scnt, &gsum);
        t0 = pm_cntvct();
        pm_metal_subagent_reduce(slots, scnt, &gsum);
        t1 = pm_cntvct();
        gpu_red_ms = pm_ticks_to_ms(t1 - t0);
    }
    free(slots);

    printf("},\"reduce_65536\":{\"cpu_ms\":%.4f,\"metal_ms\":%.4f,\"cpu_completed\":%u,\"metal_completed\":%u,\"cpu_tokens\":%llu,\"metal_tokens\":%llu},\"peak_rss_kb\":%llu}\n",
        cpu_red_ms, gpu_red_ms, cpu_comp, gsum.total_completed, (unsigned long long)cpu_tok, (unsigned long long)gsum.total_tokens, (unsigned long long)get_peak_rss_kb());
}

int pm_run_benchmarks(int argc, char **argv) {
    const char *mode = (argc > 1) ? argv[1] : "all";
    if (strcmp(mode, "micro") == 0) {
        bench_micro();
        return 0;
    }
    if (strcmp(mode, "tool_dispatch") == 0) {
        size_t n = (argc > 2) ? (size_t)strtoull(argv[2], NULL, 10) : 100000u;
        bench_tool_dispatch(n);
        return 0;
    }
    if (strcmp(mode, "file_tools") == 0) {
        const char *wd = (argc > 2) ? argv[2] : ".";
        bench_file_tools(wd);
        return 0;
    }
    if (strcmp(mode, "events") == 0) {
        size_t n = (argc > 2) ? (size_t)strtoull(argv[2], NULL, 10) : 10000u;
        bench_events(n);
        return 0;
    }
    if (strcmp(mode, "subagents") == 0) {
        size_t n = (argc > 2) ? (size_t)strtoull(argv[2], NULL, 10) : 256u;
        bench_subagents(n);
        return 0;
    }
    if (strcmp(mode, "tui") == 0) {
        bench_tui();
        return 0;
    }
    if (strcmp(mode, "metal") == 0) {
        bench_metal();
        return 0;
    }

    bench_micro();
    bench_tool_dispatch(1);
    bench_tool_dispatch(1000);
    bench_tool_dispatch(10000);
    bench_tool_dispatch(100000);
    bench_events(10000);
    bench_subagents(16);
    bench_subagents(64);
    bench_subagents(256);
    bench_subagents(1024);
    bench_tui();
    bench_metal();
    return 0;
}
