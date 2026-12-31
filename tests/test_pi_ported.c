#include "pi_metal.h"
#include <arpa/inet.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <poll.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <sys/wait.h>
#include <termios.h>
#include <unistd.h>
#ifdef __APPLE__
#include <util.h>
#define PM_PROBE_LIB "build/probe.dylib"
#else
#include <pty.h>
#define PM_PROBE_LIB "build/probe.so"
#endif
#include <zlib.h>

static int g_tests_run = 0;
static int g_tests_failed = 0;

#define PM_ASSERT(cond, msg) do { \
    if (!(cond)) { \
        fprintf(stderr, "  FAIL [%s:%d]: %s\n", __func__, __LINE__, msg); \
        return 1; \
    } \
} while (0)

#define RUN_TEST(fn) do { \
    g_tests_run++; \
    if (fn() != 0) { \
        g_tests_failed++; \
        fprintf(stderr, "FAILED: %s\n", #fn); \
    } \
} while (0)

static void rm_rf_dir(const char *path) {
    char cmd[1200];
    snprintf(cmd, sizeof(cmd), "rm -rf '%s'", path);
    (void)system(cmd);
}

static void write_file_raw(const char *path, const void *data, size_t len) {
    FILE *f = fopen(path, "wb");
    if (f) {
        fwrite(data, 1, len, f);
        fclose(f);
    }
}

static char *read_file_str(const char *path) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long sz = ftell(f);
    fseek(f, 0, SEEK_SET);
    char *b = (char *)malloc((size_t)sz + 1);
    size_t n = fread(b, 1, (size_t)sz, f);
    b[n] = '\0';
    fclose(f);
    return b;
}

static uint64_t ref_fnv1a64(const uint8_t *p, size_t len) {
    uint64_t h = 0xcbf29ce484222325ULL;
    for (size_t i = 0; i < len; i++) {
        h ^= p[i];
        h *= 0x100000001b3ULL;
    }
    return h;
}

static int test_asm_arena_and_slab(void) {
    pm_arena_t a;
    PM_ASSERT(pm_arena_init(&a, 4096) == 0, "arena init");
    void *p1 = pm_arena_alloc(&a, 13, 16);
    void *p2 = pm_arena_alloc(&a, 32, 64);
    PM_ASSERT(p1 != NULL && ((uintptr_t)p1 % 16) == 0, "align 16");
    PM_ASSERT(p2 != NULL && ((uintptr_t)p2 % 64) == 0, "align 64");
    PM_ASSERT(pm_arena_alloc(&a, 8192, 8) == NULL, "oom returns null");
    pm_arena_reset(&a);
    PM_ASSERT(a.offset == 0 && a.peak >= 64, "reset keeps peak");
    pm_arena_destroy(&a);

    pm_slab_t slab;
    PM_ASSERT(pm_slab_init(&slab, 64, 128) == 0, "slab init");
    void *ptrs[128];
    for (int i = 0; i < 128; i++) {
        ptrs[i] = pm_slab_alloc(&slab);
        PM_ASSERT(ptrs[i] != NULL, "slab alloc");
    }
    PM_ASSERT(pm_slab_alloc(&slab) == NULL, "slab empty");
    PM_ASSERT(atomic_load(&slab.active_count) == 128, "active count 128");
    for (int i = 0; i < 128; i++) pm_slab_free(&slab, ptrs[i]);
    PM_ASSERT(atomic_load(&slab.active_count) == 0, "active count 0");
    void *again = pm_slab_alloc(&slab);
    PM_ASSERT(again != NULL, "realloc after free");
    pm_slab_free(&slab, again);
    pm_slab_destroy(&slab);
    return 0;
}

typedef struct {
    pm_slab_t *slab;
    pm_mpmc_ring_t *ring;
    int iters;
    int id;
} mt_stress_arg_t;

static void *slab_stress_worker(void *v) {
    mt_stress_arg_t *a = (mt_stress_arg_t *)v;
    for (int i = 0; i < a->iters; i++) {
        void *p = NULL;
        while ((p = pm_slab_alloc(a->slab)) == NULL) {}
        *(uint64_t *)p = (uint64_t)i;
        pm_slab_free(a->slab, p);
    }
    return NULL;
}

static void *mpmc_prod_worker(void *v) {
    mt_stress_arg_t *a = (mt_stress_arg_t *)v;
    for (int i = 0; i < a->iters; i++) {
        uint64_t val = (uint64_t)(a->id * 100000 + i + 1);
        while (!pm_mpmc_push(a->ring, val)) {}
    }
    return NULL;
}

static void *mpmc_cons_worker(void *v) {
    mt_stress_arg_t *a = (mt_stress_arg_t *)v;
    uint64_t sum = 0;
    for (int i = 0; i < a->iters; i++) {
        uint64_t val = 0;
        while (!pm_mpmc_pop(a->ring, &val)) {}
        sum += val;
    }
    return (void *)(uintptr_t)sum;
}

static int test_asm_lockfree_rings_and_mt(void) {
    pm_spsc_ring_t spsc;
    PM_ASSERT(pm_spsc_init(&spsc, 16) == 0, "spsc init");
    for (uint64_t i = 1; i <= 16; i++) PM_ASSERT(pm_spsc_push(&spsc, i) == 1, "spsc push");
    PM_ASSERT(pm_spsc_push(&spsc, 99) == 0, "spsc full");
    for (uint64_t i = 1; i <= 16; i++) {
        uint64_t out = 0;
        PM_ASSERT(pm_spsc_pop(&spsc, &out) == 1 && out == i, "spsc pop fifo");
    }
    uint64_t dummy = 0;
    PM_ASSERT(pm_spsc_pop(&spsc, &dummy) == 0, "spsc empty");
    pm_spsc_destroy(&spsc);

    pm_ws_deque_t ws;
    PM_ASSERT(pm_ws_init(&ws, 32) == 0, "ws init");
    for (uint64_t i = 1; i <= 10; i++) PM_ASSERT(pm_ws_push(&ws, i) == 1, "ws push");
    uint64_t stolen = 0;
    PM_ASSERT(pm_ws_steal(&ws, &stolen) == 1 && stolen == 1, "ws steal oldest");
    uint64_t popped = 0;
    PM_ASSERT(pm_ws_pop(&ws, &popped) == 1 && popped == 10, "ws pop newest");
    pm_ws_destroy(&ws);

    pm_slab_t slab;
    pm_slab_init(&slab, 64, 256);
    pthread_t sth[4];
    mt_stress_arg_t sa[4];
    for (int i = 0; i < 4; i++) {
        sa[i] = (mt_stress_arg_t){ &slab, NULL, 10000, i };
        pthread_create(&sth[i], NULL, slab_stress_worker, &sa[i]);
    }
    for (int i = 0; i < 4; i++) pthread_join(sth[i], NULL);
    PM_ASSERT(atomic_load(&slab.active_count) == 0, "mt slab balanced");
    pm_slab_destroy(&slab);

    pm_mpmc_ring_t ring;
    pm_mpmc_init(&ring, 256);
    pthread_t pth[2], cth[2];
    mt_stress_arg_t pa[2] = { { NULL, &ring, 5000, 1 }, { NULL, &ring, 5000, 2 } };
    mt_stress_arg_t ca[2] = { { NULL, &ring, 5000, 0 }, { NULL, &ring, 5000, 1 } };
    for (int i = 0; i < 2; i++) {
        pthread_create(&pth[i], NULL, mpmc_prod_worker, &pa[i]);
        pthread_create(&cth[i], NULL, mpmc_cons_worker, &ca[i]);
    }
    uint64_t total_got = 0;
    for (int i = 0; i < 2; i++) {
        pthread_join(pth[i], NULL);
        void *r = NULL;
        pthread_join(cth[i], &r);
        total_got += (uint64_t)(uintptr_t)r;
    }
    uint64_t expected = 0;
    for (int t = 1; t <= 2; t++) {
        for (int i = 0; i < 5000; i++) expected += (uint64_t)(t * 100000 + i + 1);
    }
    PM_ASSERT(total_got == expected, "mt mpmc exact sum");
    pm_mpmc_destroy(&ring);
    return 0;
}

static int test_asm_neon_strings_and_hash(void) {
    char buf[300];
    for (int i = 0; i < 299; i++) buf[i] = (char)('a' + (i % 26));
    buf[299] = '\0';
    buf[77] = '\n';
    buf[191] = '\n';
    buf[295] = '\n';

    PM_ASSERT(pm_fnv1a64(buf, 299) == ref_fnv1a64((const uint8_t *)buf, 299), "fnv1a exact");
    PM_ASSERT(pm_wyhash64(buf, 299) != 0, "wyhash non-zero");
    PM_ASSERT(pm_crc32c_hw(buf, 299, 0) != pm_crc32c_hw(buf, 298, 0), "crc32c distinct");
    PM_ASSERT(pm_neon_count_byte((const uint8_t *)buf, 299, '\n') == 3, "neon count_byte");
    const uint8_t *hit = pm_neon_memchr((const uint8_t *)buf, 299, '\n');
    PM_ASSERT(hit == (const uint8_t *)(buf + 77), "neon memchr");
    PM_ASSERT(pm_neon_memeq(buf, buf, 299) == 1, "neon memeq same");
    char buf2[300];
    memcpy(buf2, buf, 300);
    buf2[250] ^= 1;
    PM_ASSERT(pm_neon_memeq(buf, buf2, 299) == 0, "neon memeq diff");

    const char *hay = "0123456789abcdef_hello_world_needle_here_end";
    PM_ASSERT(pm_neon_find_substr((const uint8_t *)hay, strlen(hay), (const uint8_t *)"needle_here", 11) == 29, "neon find substr");
    PM_ASSERT(pm_neon_find_substr((const uint8_t *)hay, strlen(hay), (const uint8_t *)"missing", 7) == -1, "neon find miss");
    PM_ASSERT(pm_neon_find_substr((const uint8_t *)hay, strlen(hay), (const uint8_t *)"e", 1) == 14, "neon find 1 byte");

    const char *up = "Hello, WORLD! 1234567890 ABCDEFGHIJKLMNOPQRSTUVWXYZ";
    char low[64];
    pm_neon_to_lower((uint8_t *)low, (const uint8_t *)up, strlen(up));
    low[strlen(up)] = '\0';
    PM_ASSERT(strcmp(low, "hello, world! 1234567890 abcdefghijklmnopqrstuvwxyz") == 0, "neon to_lower");

    char num[16];
    size_t n = pm_u32_to_ascii_asm(num, 0);
    num[n] = '\0';
    PM_ASSERT(strcmp(num, "0") == 0, "u32_to_ascii 0");
    n = pm_u32_to_ascii_asm(num, 123456789u);
    num[n] = '\0';
    PM_ASSERT(strcmp(num, "123456789") == 0, "u32_to_ascii big");
    return 0;
}

static int test_json_sse_jsonl_ported(void) {
    pm_arena_t arena;
    pm_arena_init(&arena, 256 * 1024);

    const char *j = "{\"tool\":\"edit\",\"args\":{\"path\":\"a.txt\",\"edits\":[{\"oldText\":\"a\\nb\",\"newText\":\"c\\td\"}]},\"ok\":true,\"n\":42.5,\"nil\":null}";
    uint32_t pos[128];
    size_t npos = pm_neon_json_scan((const uint8_t *)j, strlen(j), pos, 128);
    PM_ASSERT(npos > 10, "neon json scan");

    const char *err = NULL;
    pm_json_val_t *v = pm_json_parse(&arena, j, strlen(j), &err);
    PM_ASSERT(v != NULL && err == NULL, "strict json parse");
    pm_str_t tool_name = {0};
    PM_ASSERT(pm_json_get_str(v, "tool", &tool_name) && tool_name.len == 4 && memcmp(tool_name.ptr, "edit", 4) == 0, "json tool field");
    bool ok_b = false;
    double num_v = 0;
    PM_ASSERT(pm_json_get_bool(v, "ok", &ok_b) && ok_b == true, "json bool");
    PM_ASSERT(pm_json_get_num(v, "n", &num_v) && num_v == 42.5, "json num");

    pm_buf_t out;
    pm_buf_init(&out, 256);
    pm_json_stringify(v, &out);
    pm_json_val_t *v2 = pm_json_parse(&arena, out.data, out.len, &err);
    PM_ASSERT(v2 != NULL && err == NULL, "json stringify roundtrip");
    pm_buf_free(&out);

    const char *partial = "{\"path\":\"src/main.c\",\"content\":\"hello\\nwor";
    pm_json_val_t *pv = pm_json_parse_streaming(&arena, partial, strlen(partial));
    PM_ASSERT(pv != NULL && pv->type == PM_JSON_OBJECT, "streaming partial json");
    pm_str_t ps = {0};
    PM_ASSERT(pm_json_get_str(pv, "content", &ps) && ps.len == 9 && memcmp(ps.ptr, "hello\nwor", 9) == 0, "streaming partial string");

    pm_sse_decoder_t sse;
    pm_sse_init(&sse);
    pm_sse_event_t evs[8];
    size_t c1 = pm_sse_push(&sse, ": keepalive\r\nevent: delta\r", 26, evs, 8);
    PM_ASSERT(c1 == 0, "sse split crlf");
    size_t c2 = pm_sse_push(&sse, "\ndata: line1\ndata: line2\n\nevent: done\ndata: ok", 46, evs, 8);
    PM_ASSERT(c2 == 1, "sse first event");
    PM_ASSERT(evs[0].event && strcmp(evs[0].event, "delta") == 0, "sse event name");
    PM_ASSERT(strcmp(evs[0].data, "line1\nline2") == 0, "sse joined data");
    pm_sse_event_free(&evs[0]);
    size_t c3 = pm_sse_end(&sse, evs, 8);
    PM_ASSERT(c3 == 1 && strcmp(evs[0].data, "ok") == 0, "sse eof flush");
    pm_sse_event_free(&evs[0]);
    pm_sse_free(&sse);

    pm_arena_destroy(&arena);
    return 0;
}

static int test_truncate_ported(void) {
    pm_trunc_result_t r = pm_truncate_head("a\nb\nc", 5, 10, 100);
    PM_ASSERT(!r.truncated && r.total_lines == 3 && strcmp(r.content, "a\nb\nc") == 0, "head fits");
    pm_trunc_free(&r);

    pm_trunc_result_t r2 = pm_truncate_head("1234567890\nshort", 16, 10, 5);
    PM_ASSERT(r2.truncated && r2.first_line_exceeds_limit && r2.content_len == 0, "first line exceeds bytes");
    pm_trunc_free(&r2);

    pm_trunc_result_t r3 = pm_truncate_tail("line1\nline2\nline3\nline4", 23, 2, 100);
    PM_ASSERT(r3.truncated && r3.truncated_by == PM_TRUNC_LINES && strcmp(r3.content, "line3\nline4") == 0, "tail line cap");
    pm_trunc_free(&r3);

    bool tr = false;
    char *tl = pm_truncate_line("abcdefghij", 10, 5, &tr);
    PM_ASSERT(tr && strcmp(tl, "abcde... [truncated]") == 0, "truncate line");
    free(tl);
    return 0;
}

static int test_tools_read_write_edit_ported(void) {
    char dir[] = "/tmp/pi-metal-test-tools-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp");

    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/nested/dir/hello.txt", dir);
    pm_tool_result_t w = pm_exec_write(dir, fpath, "Hello, world!\nLine 2\nLine 3", 27, NULL);
    PM_ASSERT(!w.is_error && strstr(w.text, "Successfully wrote") != NULL, "write nested");
    pm_tool_result_free(&w);

    pm_tool_result_t rd = pm_exec_read(dir, fpath, 0, 0, false, false, NULL);
    PM_ASSERT(!rd.is_error && strcmp(rd.text, "Hello, world!\nLine 2\nLine 3") == 0, "read full");
    pm_tool_result_free(&rd);

    char miss[256];
    snprintf(miss, sizeof(miss), "%s/missing.txt", dir);
    pm_tool_result_t rmiss = pm_exec_read(dir, miss, 0, 0, false, false, NULL);
    PM_ASSERT(rmiss.is_error && strstr(rmiss.text, "ENOENT") != NULL, "read missing ENOENT");
    pm_tool_result_free(&rmiss);

    pm_buf_t big;
    pm_buf_init(&big, 32768);
    for (int i = 1; i <= 2500; i++) {
        char ln[32];
        snprintf(ln, sizeof(ln), "Line %d%s", i, i < 2500 ? "\n" : "");
        pm_buf_append_cstr(&big, ln);
    }
    char bigf[256];
    snprintf(bigf, sizeof(bigf), "%s/large.txt", dir);
    write_file_raw(bigf, big.data, big.len);
    pm_buf_free(&big);

    pm_tool_result_t rbig = pm_exec_read(dir, bigf, 0, 0, false, false, NULL);
    PM_ASSERT(!rbig.is_error && strstr(rbig.text, "Line 1") != NULL, "read large has line 1");
    PM_ASSERT(strstr(rbig.text, "Line 2000") != NULL && strstr(rbig.text, "Line 2001") == NULL, "read large stops at 2000");
    PM_ASSERT(strstr(rbig.text, "[Showing lines 1-2000 of 2500. Use offset=2001 to continue.]") != NULL, "read large notice");
    pm_tool_result_free(&rbig);

    pm_tool_result_t roff = pm_exec_read(dir, bigf, 41, 20, true, true, NULL);
    PM_ASSERT(!roff.is_error && strstr(roff.text, "Line 41") != NULL && strstr(roff.text, "Line 60") != NULL, "offset+limit");
    PM_ASSERT(strstr(roff.text, "Line 61") == NULL && strstr(roff.text, "Use offset=61 to continue.") != NULL, "offset+limit notice");
    pm_tool_result_free(&roff);

    pm_tool_result_t roob = pm_exec_read(dir, fpath, 100, 0, true, false, NULL);
    PM_ASSERT(roob.is_error && strstr(roob.text, "Offset 100 is beyond end of file (3 lines total)") != NULL, "offset beyond eof");
    pm_tool_result_free(&roob);

    const uint8_t png_magic[8] = { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A };
    char imgf[256];
    snprintf(imgf, sizeof(imgf), "%s/image.txt", dir);
    write_file_raw(imgf, png_magic, sizeof(png_magic));
    pm_tool_result_t rimg = pm_exec_read(dir, imgf, 0, 0, false, false, NULL);
    PM_ASSERT(!rimg.is_error && rimg.is_image && strcmp(rimg.image_mime, "image/png") == 0, "png magic sniff");
    pm_tool_result_free(&rimg);

    char edf[256];
    snprintf(edf, sizeof(edf), "%s/edit.txt", dir);
    write_file_raw(edf, "alpha\nbeta\ngamma\ndelta\n", 23);
    pm_edit_op_t ops[2] = {
        { { "alpha\n", 6 }, { "ALPHA\n", 6 } },
        { { "gamma\n", 6 }, { "GAMMA\n", 6 } }
    };
    pm_tool_result_t ed = pm_exec_edit(dir, edf, ops, 2, NULL);
    PM_ASSERT(!ed.is_error && strstr(ed.text, "Successfully replaced 2 block(s)") != NULL, "multi edit ok");
    PM_ASSERT(ed.diff != NULL && strstr(ed.diff, "ALPHA") != NULL && strstr(ed.diff, "GAMMA") != NULL, "edit diff");
    PM_ASSERT(ed.patch != NULL && strstr(ed.patch, "--- ") != NULL && strstr(ed.patch, "@@") != NULL, "edit patch");
    pm_tool_result_free(&ed);
    char *after = read_file_str(edf);
    PM_ASSERT(after && strcmp(after, "ALPHA\nbeta\nGAMMA\ndelta\n") == 0, "multi edit file contents");
    free(after);

    pm_edit_op_t ov[2] = {
        { { "ALPHA\nbeta\n", 11 }, { "1\n", 2 } },
        { { "beta\nGAMMA\n", 11 }, { "2\n", 2 } }
    };
    pm_tool_result_t edov = pm_exec_edit(dir, edf, ov, 2, NULL);
    PM_ASSERT(edov.is_error && strstr(edov.text, "overlap") != NULL, "edit overlap rejected");
    pm_tool_result_free(&edov);

    char dupf[256];
    snprintf(dupf, sizeof(dupf), "%s/dup.txt", dir);
    write_file_raw(dupf, "foo foo foo", 11);
    pm_edit_op_t dop = { { "foo", 3 }, { "bar", 3 } };
    pm_tool_result_t edup = pm_exec_edit(dir, dupf, &dop, 1, NULL);
    PM_ASSERT(edup.is_error && strstr(edup.text, "Found 3 occurrences") != NULL, "edit duplicate rejected");
    pm_tool_result_free(&edup);

    char fzf[256];
    snprintf(fzf, sizeof(fzf), "%s/fuzzy.txt", dir);
    const char *bom_crlf = "\xEF\xBB\xBFhello \xE2\x80\x9Cworld\xE2\x80\x9D  \r\nsecond\r\n";
    write_file_raw(fzf, bom_crlf, strlen(bom_crlf));
    pm_edit_op_t fzop = { { "hello \"world\"", 13 }, { "hello \"pi\"", 10 } };
    pm_tool_result_t efz = pm_exec_edit(dir, fzf, &fzop, 1, NULL);
    PM_ASSERT(!efz.is_error, "fuzzy bom crlf edit");
    pm_tool_result_free(&efz);
    char *fafter = read_file_str(fzf);
    PM_ASSERT(fafter && (unsigned char)fafter[0] == 0xEF && strstr(fafter, "hello \"pi\"\r\n") != NULL, "bom+crlf preserved");
    free(fafter);

    rm_rf_dir(dir);
    return 0;
}

static int test_tools_bash_ls_find_grep_ported(void) {
    char dir[] = "/tmp/pi-metal-test-bfg-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp");

    pm_tool_result_t b1 = pm_exec_bash(dir, "echo 'test output'", 5.0, NULL, NULL);
    PM_ASSERT(!b1.is_error && strstr(b1.text, "test output") != NULL, "bash echo");
    pm_tool_result_free(&b1);

    pm_tool_result_t b2 = pm_exec_bash(dir, "echo out; exit 3", 5.0, NULL, NULL);
    PM_ASSERT(b2.is_error && strstr(b2.text, "Command exited with code 3") != NULL, "bash nonzero exit");
    pm_tool_result_free(&b2);

    pm_tool_result_t b3 = pm_exec_bash(dir, "true", 5.0, NULL, NULL);
    PM_ASSERT(!b3.is_error && strcmp(b3.text, "(no output)") == 0, "bash no output");
    pm_tool_result_free(&b3);

    pm_tool_result_t b4 = pm_exec_bash(dir, "printf 'before-kill\\n'; kill -TERM $$", 5.0, NULL, NULL);
    PM_ASSERT(b4.is_error && strstr(b4.text, "before-kill") != NULL && strstr(b4.text, "code 143") != NULL, "bash signal 143");
    pm_tool_result_free(&b4);

    pm_tool_result_t b5 = pm_exec_bash(dir, "sleep 2", 0.08, NULL, NULL);
    PM_ASSERT(b5.is_error && strstr(b5.text, "timed out") != NULL, "bash timeout");
    pm_tool_result_free(&b5);

    pm_bash_opts_t bopts = { "export TEST_VAR=hello", NULL };
    pm_tool_result_t b6 = pm_exec_bash(dir, "echo $TEST_VAR", 5.0, &bopts, NULL);
    PM_ASSERT(!b6.is_error && strstr(b6.text, "hello") != NULL, "bash commandPrefix");
    pm_tool_result_free(&b6);

    pm_tool_result_t b7 = pm_exec_bash("/nonexistent_pi_metal_dir_99999", "echo x", 5.0, NULL, NULL);
    PM_ASSERT(b7.is_error && strstr(b7.text, "Working directory does not exist") != NULL, "bash bad cwd");
    pm_tool_result_free(&b7);

    char sub[256];
    snprintf(sub, sizeof(sub), "%s/sub", dir);
    mkdir(sub, 0755);
    char fa[256], fb[256], fc[256];
    snprintf(fa, sizeof(fa), "%s/.hidden", dir);
    snprintf(fb, sizeof(fb), "%s/Bravo.txt", dir);
    snprintf(fc, sizeof(fc), "%s/sub/alpha.c", dir);
    write_file_raw(fa, "secret line\n", 12);
    write_file_raw(fb, "line1\nTarget Match Here\nline3\n", 30);
    write_file_raw(fc, "int target_fn(void) { return 42; }\n", 35);

    pm_tool_result_t ls = pm_exec_ls(dir, ".", 50, NULL);
    PM_ASSERT(!ls.is_error && strstr(ls.text, ".hidden") != NULL && strstr(ls.text, "sub/") != NULL, "ls dotfiles and dir slash");
    pm_tool_result_free(&ls);

    pm_tool_result_t fnd = pm_exec_find(dir, "*.c", ".", 50, NULL);
    PM_ASSERT(!fnd.is_error && strstr(fnd.text, "sub/alpha.c") != NULL, "find *.c");
    pm_tool_result_free(&fnd);

    pm_tool_result_t grp = pm_exec_grep(dir, "target", ".", NULL, true, true, 1, 50, false, NULL);
    PM_ASSERT(!grp.is_error && strstr(grp.text, "Bravo.txt:2: Target Match Here") != NULL && strstr(grp.text, "Bravo.txt-1- line1") != NULL, "grep ci+context");
    pm_tool_result_free(&grp);

    pm_tool_result_t gmiss = pm_exec_grep(dir, "zzz_not_present_xyz", ".", NULL, false, true, 0, 50, false, NULL);
    PM_ASSERT(!gmiss.is_error && strcmp(gmiss.text, "No matches found") == 0, "grep no match");
    pm_tool_result_free(&gmiss);

    rm_rf_dir(dir);
    return 0;
}

typedef struct {
    int turn;
    int mode;
    int tool_exec_count;
    char end_order[64];
    char result_order[64];
    int events_seen[12];
} loop_test_ctx_t;

static pm_tool_result_t echo_tool_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb on_upd, void *uctx, void *ud) {
    (void)cwd; (void)sig;
    loop_test_ctx_t *lc = (loop_test_ctx_t *)ud;
    pm_str_t val = { "", 0 };
    pm_json_get_str(args, "value", &val);
    if (lc && lc->mode == 2 && val.len == 5 && memcmp(val.ptr, "first", 5) == 0) {
        usleep(35000);
    }
    if (lc && lc->mode == 3) {
        usleep(25000);
    }
    if (on_upd) {
        pm_tool_result_t part = pm_tool_result_ok("running", 7);
        on_upd(&part, uctx);
        pm_tool_result_free(&part);
    }
    if (lc) lc->tool_exec_count++;
    char out[128];
    snprintf(out, sizeof(out), "echoed: %.*s (%s)", (int)val.len, val.ptr, tcid);
    return pm_tool_result_ok(out, strlen(out));
}

static pm_message_t loop_test_stream(const pm_message_t *msgs, size_t msg_count, pm_abort_signal_t *sig, void (*on_delta)(const char *, size_t, void *), void *dctx, void *vctx) {
    (void)msgs; (void)msg_count; (void)sig; (void)on_delta; (void)dctx;
    loop_test_ctx_t *lc = (loop_test_ctx_t *)vctx;
    int t = lc->turn++;
    if (lc->mode == 1) {
        if (t == 0) {
            pm_message_t m = pm_msg_assistant("", PM_STOP_LENGTH);
            pm_msg_add_tool_call(&m, "t-trunc", "echo", "{\"value\":\"hel\"}");
            return m;
        }
        return pm_msg_assistant("recovered", PM_STOP_STOP);
    }
    if (lc->mode == 2) {
        if (t == 0) {
            pm_message_t m = pm_msg_assistant("", PM_STOP_TOOL_USE);
            pm_msg_add_tool_call(&m, "tool-1", "echo", "{\"value\":\"first\"}");
            pm_msg_add_tool_call(&m, "tool-2", "echo", "{\"value\":\"second\"}");
            return m;
        }
        return pm_msg_assistant("done parallel", PM_STOP_STOP);
    }
    if (lc->mode == 3) {
        if (t == 0) {
            pm_message_t m = pm_msg_assistant("", PM_STOP_TOOL_USE);
            pm_msg_add_tool_call(&m, "ran", "echo", "{\"value\":\"a\"}");
            pm_msg_add_tool_call(&m, "blocked", "echo", "{\"value\":\"b\"}");
            return m;
        }
        return pm_msg_assistant("done hooks", PM_STOP_STOP);
    }
    return pm_msg_assistant("simple ok", PM_STOP_STOP);
}

static void loop_event_listener(const pm_agent_event_t *ev, pm_abort_signal_t *sig, void *vctx) {
    (void)sig;
    loop_test_ctx_t *lc = (loop_test_ctx_t *)vctx;
    lc->events_seen[ev->type]++;
    if (ev->type == PM_EV_TOOL_EXEC_END && ev->tool_call_id) {
        if (lc->end_order[0]) strcat(lc->end_order, ",");
        strcat(lc->end_order, ev->tool_call_id);
    }
    if (ev->type == PM_EV_MESSAGE_END && ev->message && ev->message->role == PM_ROLE_TOOL_RESULT && ev->message->tool_call_id) {
        if (lc->result_order[0]) strcat(lc->result_order, ",");
        strcat(lc->result_order, ev->message->tool_call_id);
    }
}

static pm_before_tool_res_t hook_before_block(const pm_tool_call_t *tc, pm_json_val_t *args, pm_abort_signal_t *sig, void *ctx) {
    (void)args; (void)sig; (void)ctx;
    usleep(400000);
    if (strcmp(tc->id, "blocked") == 0) {
        return (pm_before_tool_res_t){ true, "blocked by policy", false };
    }
    return (pm_before_tool_res_t){ false, NULL, false };
}

static int test_agent_loop_ported(void) {
    loop_test_ctx_t lc1;
    memset(&lc1, 0, sizeof(lc1));
    lc1.mode = 1;
    pm_agent_config_t cfg1 = { .system_prompt = "sys", .stream_fn = loop_test_stream, .stream_ctx = &lc1 };
    pm_agent_t ag1;
    pm_agent_init(&ag1, &cfg1);
    pm_tool_def_t et = { "echo", "Echo", "Echo", PM_TOOL_EXEC_PARALLEL, { "value" }, 1, NULL, echo_tool_exec, &lc1 };
    pm_tool_registry_add(&ag1.tools, et);
    pm_agent_subscribe(&ag1, loop_event_listener, &lc1);
    pm_agent_prompt_text(&ag1, "go");
    PM_ASSERT(lc1.tool_exec_count == 0, "length-truncated tool call must NOT execute");
    PM_ASSERT(lc1.turn == 2, "loop continues after truncated tool call error");
    PM_ASSERT(lc1.events_seen[PM_EV_AGENT_START] == 1 && lc1.events_seen[PM_EV_AGENT_END] == 1, "lifecycle events");
    pm_agent_destroy(&ag1);

    loop_test_ctx_t lc2;
    memset(&lc2, 0, sizeof(lc2));
    lc2.mode = 2;
    pm_agent_config_t cfg2 = { .stream_fn = loop_test_stream, .stream_ctx = &lc2, .tool_execution = PM_TOOL_EXEC_PARALLEL };
    pm_agent_t ag2;
    pm_agent_init(&ag2, &cfg2);
    pm_tool_def_t et2 = { "echo", "Echo", "Echo", PM_TOOL_EXEC_PARALLEL, { "value" }, 1, NULL, echo_tool_exec, &lc2 };
    pm_tool_registry_add(&ag2.tools, et2);
    pm_agent_subscribe(&ag2, loop_event_listener, &lc2);
    pm_agent_prompt_text(&ag2, "parallel");
    PM_ASSERT(strcmp(lc2.end_order, "tool-2,tool-1") == 0, "parallel completion order tool_execution_end");
    PM_ASSERT(strcmp(lc2.result_order, "tool-1,tool-2") == 0, "source order toolResult messages");
    pm_agent_destroy(&ag2);

    loop_test_ctx_t lc3;
    memset(&lc3, 0, sizeof(lc3));
    lc3.mode = 3;
    pm_agent_config_t cfg3 = {
        .stream_fn = loop_test_stream,
        .stream_ctx = &lc3,
        .before_tool_call = hook_before_block,
        .tool_execution = PM_TOOL_EXEC_SEQUENTIAL
    };
    pm_agent_t ag3;
    pm_agent_init(&ag3, &cfg3);
    pm_tool_def_t et3 = { "echo", "Echo", "Echo", PM_TOOL_EXEC_PARALLEL, { "value" }, 1, NULL, echo_tool_exec, &lc3 };
    pm_tool_registry_add(&ag3.tools, et3);
    pm_agent_prompt_text(&ag3, "hooks");
    bool saw_ran = false, saw_blocked = false;
    for (size_t i = 0; i < ag3.msg_count; i++) {
        if (ag3.messages[i].role == PM_ROLE_TOOL_RESULT) {
            if (strcmp(ag3.messages[i].tool_call_id, "ran") == 0) {
                saw_ran = true;
                PM_ASSERT(ag3.messages[i].has_duration && ag3.messages[i].duration_ms >= 20.0 && ag3.messages[i].duration_ms < 400.0, "duration excludes beforeToolCall hook");
            }
            if (strcmp(ag3.messages[i].tool_call_id, "blocked") == 0) {
                saw_blocked = true;
                PM_ASSERT(ag3.messages[i].is_error && !ag3.messages[i].has_duration, "blocked has no duration");
            }
        }
    }
    PM_ASSERT(saw_ran && saw_blocked, "saw ran and blocked results");

    pm_agent_follow_up(&ag3, pm_msg_user("followup msg"));
    PM_ASSERT(pm_agent_continue(&ag3) == 0, "continue drains followup");
    PM_ASSERT(pm_agent_reset(&ag3) == 0, "reset ok when idle");
    pm_agent_destroy(&ag3);
    return 0;
}

static int test_session_and_compaction_ported(void) {
    char path[] = "/tmp/pi-metal-sess-XXXXXX";
    int fd = mkstemp(path);
    PM_ASSERT(fd >= 0, "mkstemp");
    close(fd);

    pm_session_t s;
    pm_session_init(&s, "/tmp", path, true);
    pm_message_t m1 = pm_msg_user("old user msg");
    pm_message_t m2 = pm_msg_assistant("old assistant", PM_STOP_STOP);
    pm_message_t m3 = pm_msg_user("recent user msg");
    const char *id1 = pm_session_append_message(&s, &m1);
    const char *id2 = pm_session_append_message(&s, &m2);
    char id2_copy[40];
    strncpy(id2_copy, id2, sizeof(id2_copy) - 1);
    id2_copy[39] = '\0';
    const char *id3 = pm_session_append_message(&s, &m3);
    char id3_copy[40];
    strncpy(id3_copy, id3, sizeof(id3_copy) - 1);
    id3_copy[39] = '\0';
    (void)id1;
    pm_session_append_context_edit(&s, id2_copy, NULL);
    pm_session_append_compaction(&s, "Summary of old turns", id3_copy, 5000);
    pm_msg_free(&m1);
    pm_msg_free(&m2);
    pm_msg_free(&m3);
    pm_session_destroy(&s);

    pm_session_t loaded;
    PM_ASSERT(pm_session_load(&loaded, path) == 0, "session reload");
    pm_message_t *proj = NULL;
    size_t pcnt = pm_session_project(&loaded, &proj);
    PM_ASSERT(pcnt == 2, "compaction projection count");
    PM_ASSERT(strcmp(proj[0].text, "Summary of old turns") == 0, "summary first");
    PM_ASSERT(strcmp(proj[1].text, "recent user msg") == 0, "kept msg second");
    for (size_t i = 0; i < pcnt; i++) pm_msg_free(&proj[i]);
    free(proj);
    pm_session_destroy(&loaded);
    unlink(path);
    return 0;
}

static pm_message_t sub_worker_stream(const pm_message_t *msgs, size_t cnt, pm_abort_signal_t *sig, void (*on_delta)(const char *, size_t, void *), void *dctx, void *ctx) {
    (void)sig; (void)on_delta; (void)dctx; (void)ctx;
    const char *p = (cnt > 0 && msgs[cnt - 1].text) ? msgs[cnt - 1].text : "";
    char out[128];
    snprintf(out, sizeof(out), "sub-ok:%s", p);
    return pm_msg_assistant(out, PM_STOP_STOP);
}

static int test_subagents_ported(void) {
    pm_subagent_pool_t *pool = pm_subagent_pool_create(4);
    PM_ASSERT(pool != NULL, "pool create");

    pm_abort_signal_t pre_aborted;
    pm_abort_init(&pre_aborted);
    pm_abort_trigger(&pre_aborted);
    pm_subagent_spec_t aspecs[5];
    pm_subagent_result_t ares[5];
    for (int i = 0; i < 5; i++) {
        memset(&aspecs[i], 0, sizeof(aspecs[i]));
        aspecs[i].id = (uint32_t)i;
        aspecs[i].prompt = "work";
        aspecs[i].stream_fn = sub_worker_stream;
    }
    PM_ASSERT(pm_subagent_run_batch(pool, aspecs, 5, 4, &pre_aborted, ares) == 0, "pre-aborted batch");
    for (int i = 0; i < 5; i++) {
        PM_ASSERT(atomic_load(&ares[i].status) == PM_SUB_ABORTED, "all aborted");
    }
    pm_subagent_results_free(ares, 5);

    size_t n = 256;
    pm_subagent_spec_t *specs = (pm_subagent_spec_t *)calloc(n, sizeof(pm_subagent_spec_t));
    pm_subagent_result_t *res = (pm_subagent_result_t *)calloc(n, sizeof(pm_subagent_result_t));
    for (size_t i = 0; i < n; i++) {
        specs[i].id = (uint32_t)i;
        specs[i].prompt = "fanout";
        specs[i].stream_fn = sub_worker_stream;
    }
    PM_ASSERT(pm_subagent_run_batch(pool, specs, n, 64, NULL, res) == 0, "256 subagent batch");
    for (size_t i = 0; i < n; i++) {
        PM_ASSERT(atomic_load(&res[i].status) == PM_SUB_COMPLETED, "subagent completed");
        PM_ASSERT(res[i].output && strcmp(res[i].output, "sub-ok:fanout") == 0, "subagent output");
    }
    pm_subagent_results_free(res, n);
    free(specs);
    free(res);
    pm_subagent_pool_destroy(pool);
    return 0;
}

static int test_tui_diff_ported(void) {
    pm_tui_screen_t s;
    PM_ASSERT(pm_tui_screen_init(&s, 100, 30) == 0, "tui init");
    pm_tui_draw_text(&s, 2, 1, 40, "Hello Pi Metal", 14, 0x00F2F3F5u, 0x0017181Au, PM_ATTR_BOLD);
    size_t b1 = pm_tui_diff_and_emit(&s);
    PM_ASSERT(b1 > 0 && strstr(s.out_buf.data, "\x1b[?2026h") != NULL && strstr(s.out_buf.data, "\x1b[?2026l") != NULL, "sync output framing");

    size_t b2 = pm_tui_diff_and_emit(&s);
    PM_ASSERT(b2 == 0 && s.last_dirty_cells == 0, "static frame zero diff zero bytes");

    pm_tui_put_cell(&s, 16, 1, '!', 0x00FF8A3Du, 0x0017181Au, PM_ATTR_BOLD);
    size_t b3 = pm_tui_diff_and_emit(&s);
    PM_ASSERT(b3 > 0 && s.last_dirty_cells == 1, "1 cell edit diffs exactly 1 cell");

    pm_tui_screen_destroy(&s);
    return 0;
}

static int test_metal_gpu_parity(void) {
    pm_metal_info_t info;
#ifdef __APPLE__
    PM_ASSERT(pm_metal_init(&info) == 0 && info.available, "metal init must succeed on macOS");
#else
    PM_ASSERT(pm_metal_init(&info) == 0 && !info.available, "metal init reports CPU fallback on Linux");
#endif
    printf("  [metal parity: %s, metal4=%s]\n", info.device_name, info.metal4_active ? "true" : "false");

    size_t clen = 64 * 1024;
    void *cmem = NULL;
    PM_ASSERT(posix_memalign(&cmem, 16384, clen) == 0, "aligned corpus");
    uint8_t *corpus = (uint8_t *)cmem;
    memset(corpus, 'a', clen);
    const char *pat = "PI_METAL_KEY";
    size_t plen = strlen(pat);
    size_t positions[5] = { 17, 1024, 16380, 32768, 65000 };
    for (int i = 0; i < 5; i++) memcpy(corpus + positions[i], pat, plen);

    pm_gpu_match_t matches[32];
    size_t mcnt = 0;
    PM_ASSERT(pm_metal_grep_scan(corpus, clen, (const uint8_t *)pat, plen, false, matches, 32, &mcnt) == 0, "metal grep");
    PM_ASSERT(mcnt == 5, "metal grep exact 5 matches");

    uint32_t offs[128], lens[128];
    uint64_t hashes[128];
    uint32_t scores[128];
    for (int i = 0; i < 128; i++) {
        offs[i] = (uint32_t)(i * 512);
        lens[i] = 512;
    }
    PM_ASSERT(pm_metal_batch_hash_score(corpus, offs, lens, 128, (const uint8_t *)"pi_metal_key", plen, hashes, scores) == 0, "metal batch hash");
    for (int i = 0; i < 128; i++) {
        uint64_t exp_h = pm_fnv1a64(corpus + offs[i], lens[i]);
        PM_ASSERT(hashes[i] == exp_h, "metal fnv1a matches asm");
    }
    uint32_t total_score = 0;
    for (int i = 0; i < 128; i++) total_score += scores[i];
    PM_ASSERT(total_score == 4 || total_score == 5, "metal score matches hits inside doc chunks");
    free(corpus);

    size_t scnt = 4096;
    pm_gpu_subagent_slot_t *slots = (pm_gpu_subagent_slot_t *)calloc(scnt, sizeof(pm_gpu_subagent_slot_t));
    uint64_t exp_tok = 0, exp_tc = 0, exp_max_lat = 0;
    uint32_t exp_comp = 0;
    for (size_t i = 0; i < scnt; i++) {
        slots[i].status = (i % 4 == 0) ? PM_SUB_FAILED : PM_SUB_COMPLETED;
        slots[i].tool_calls = (uint32_t)(i % 7);
        slots[i].tokens = 100 + i;
        slots[i].latency_ticks = 500 + i * 3;
        if (slots[i].status == PM_SUB_COMPLETED) exp_comp++;
        exp_tok += slots[i].tokens;
        exp_tc += slots[i].tool_calls;
        if (slots[i].latency_ticks > exp_max_lat) exp_max_lat = slots[i].latency_ticks;
    }
    pm_gpu_subagent_summary_t sum;
    PM_ASSERT(pm_metal_subagent_reduce(slots, scnt, &sum) == 0, "metal subagent reduce");
    PM_ASSERT(sum.total_completed == exp_comp && sum.total_tokens == exp_tok && sum.total_tool_calls == exp_tc && sum.max_latency_ticks == exp_max_lat, "metal reduce exact parity");
    free(slots);

    pm_tool_registry_t reg;
    pm_tool_registry_init(&reg);
    pm_register_builtin_tools(&reg);
    uint64_t qh[256];
    int32_t gpu_idx[256];
    const char *tnames[7] = { "read", "write", "edit", "ls", "find", "grep", "bash" };
    for (int i = 0; i < 256; i++) {
        const char *tn = tnames[i % 7];
        qh[i] = pm_fnv1a64(tn, strlen(tn));
    }
    PM_ASSERT(pm_metal_batch_route(&reg.table, qh, 256, gpu_idx) == 0, "metal batch route");
    for (int i = 0; i < 256; i++) {
        const char *tn = tnames[i % 7];
        int32_t cpu_idx = pm_tool_dispatch_asm(&reg.table, qh[i], tn, (uint32_t)strlen(tn));
        PM_ASSERT(gpu_idx[i] == cpu_idx, "metal route matches asm dispatch");
    }
    pm_tool_registry_destroy(&reg);

    pm_metal_buf_t *rb = pm_metal_buf_create(65536);
    PM_ASSERT(rb != NULL, "resident buf");
    uint8_t *rp = (uint8_t *)pm_metal_buf_data(rb);
    memset(rp, 'z', 65536);
    const uint8_t *mpats[4] = { (const uint8_t *)"ALPHA_01", (const uint8_t *)"BETA_02", (const uint8_t *)"GAMMA_03", (const uint8_t *)"DELTA_04" };
    uint32_t mlens[4] = { 8, 7, 8, 8 };
    memcpy(rp + 100, mpats[0], mlens[0]);
    memcpy(rp + 5000, mpats[1], mlens[1]);
    memcpy(rp + 20000, mpats[2], mlens[2]);
    memcpy(rp + 60000, mpats[3], mlens[3]);
    pm_gpu_match_t mm[16];
    size_t mm_cnt = 0;
    PM_ASSERT(pm_metal_multi_grep_resident(rb, 65536, mpats, mlens, 4, false, mm, 16, &mm_cnt) == 0, "multi grep");
    PM_ASSERT(mm_cnt == 4, "multi grep 4 hits");
    pm_metal_buf_destroy(rb);
    return 0;
}

static size_t hook_transform_prune_last2(pm_message_t *msgs, size_t count, pm_abort_signal_t *sig, void *ctx) {
    (void)sig; (void)ctx;
    if (count <= 2) return count;
    size_t drop = count - 2;
    for (size_t i = 0; i < drop; i++) pm_msg_free(&msgs[i]);
    memmove(&msgs[0], &msgs[drop], 2 * sizeof(pm_message_t));
    memset(&msgs[2], 0, drop * sizeof(pm_message_t));
    return 2;
}

typedef struct {
    int turn;
    size_t seen_llm_counts[4];
    int mode;
    int updates_seen;
    pm_tool_update_cb captured_upd;
    void *captured_uctx;
} adv_agent_ctx_t;

static pm_tool_result_t adv_tool_exec(const char *tcid, const pm_json_val_t *args, const char *cwd, pm_abort_signal_t *sig, pm_tool_update_cb on_upd, void *uctx, void *ud) {
    (void)tcid; (void)args; (void)cwd; (void)sig;
    adv_agent_ctx_t *ac = (adv_agent_ctx_t *)ud;
    if (ac && on_upd) {
        ac->captured_upd = on_upd;
        ac->captured_uctx = uctx;
        pm_tool_result_t p = pm_tool_result_ok("progress", 8);
        on_upd(&p, uctx);
        pm_tool_result_free(&p);
    }
    pm_tool_result_t r = pm_tool_result_ok("raw", 3);
    if (ac && ac->mode == 2 && strcmp(tcid, "t1") == 0) r.terminate = true;
    if (ac && ac->mode == 3) r.terminate = true;
    return r;
}

static pm_after_tool_res_t adv_after_override(const pm_tool_call_t *tc, const pm_tool_result_t *res, pm_abort_signal_t *sig, void *ctx) {
    (void)tc; (void)res; (void)sig; (void)ctx;
    pm_after_tool_res_t a;
    memset(&a, 0, sizeof(a));
    a.override_content = true;
    a.content = "overridden";
    a.override_usage = true;
    a.usage_total = 77;
    return a;
}

static const char *adv_missing_err(const char *name, void *ctx) {
    (void)name; (void)ctx;
    return "Custom missing tool hint";
}

static pm_message_t adv_stream(const pm_message_t *msgs, size_t cnt, pm_abort_signal_t *sig, void (*on_delta)(const char *, size_t, void *), void *dctx, void *vctx) {
    (void)msgs; (void)sig; (void)on_delta; (void)dctx;
    adv_agent_ctx_t *ac = (adv_agent_ctx_t *)vctx;
    int t = ac->turn++;
    if (t < 4) ac->seen_llm_counts[t] = cnt;
    if (ac->mode == 1) {
        if (t == 0) {
            pm_message_t m = pm_msg_assistant("", PM_STOP_TOOL_USE);
            pm_msg_add_tool_call(&m, "m1", "nonexistent_tool", "{}");
            return m;
        }
        return pm_msg_assistant("after missing", PM_STOP_STOP);
    }
    if (ac->mode == 2) {
        if (t == 0) {
            pm_message_t m = pm_msg_assistant("", PM_STOP_TOOL_USE);
            pm_msg_add_tool_call(&m, "t1", "adv", "{}");
            pm_msg_add_tool_call(&m, "t2", "adv", "{}");
            return m;
        }
        return pm_msg_assistant("continued because t2 did not terminate", PM_STOP_STOP);
    }
    if (ac->mode == 3) {
        pm_message_t m = pm_msg_assistant("", PM_STOP_TOOL_USE);
        pm_msg_add_tool_call(&m, "t1", "adv", "{}");
        return m;
    }
    return pm_msg_assistant("ok", PM_STOP_STOP);
}

static void adv_listener(const pm_agent_event_t *ev, pm_abort_signal_t *sig, void *vctx) {
    (void)sig;
    adv_agent_ctx_t *ac = (adv_agent_ctx_t *)vctx;
    if (ev->type == PM_EV_TOOL_EXEC_UPDATE) ac->updates_seen++;
}

static int test_agent_advanced_ported(void) {
    adv_agent_ctx_t ac;
    memset(&ac, 0, sizeof(ac));
    pm_agent_config_t cfg = {
        .stream_fn = adv_stream,
        .stream_ctx = &ac,
        .transform_context = hook_transform_prune_last2
    };
    pm_agent_t ag;
    pm_agent_init(&ag, &cfg);
    pm_message_t batch[4] = {
        pm_msg_user("old 1"),
        pm_msg_assistant("old resp 1", PM_STOP_STOP),
        pm_msg_user("old 2"),
        pm_msg_user("new")
    };
    pm_agent_prompt_messages(&ag, batch, 4);
    for (int i = 0; i < 4; i++) pm_msg_free(&batch[i]);
    PM_ASSERT(ac.seen_llm_counts[0] == 2, "transformContext pruned to 2");
    pm_agent_destroy(&ag);

    memset(&ac, 0, sizeof(ac));
    ac.mode = 1;
    pm_agent_config_t cfg1 = {
        .stream_fn = adv_stream,
        .stream_ctx = &ac,
        .missing_tool_error = adv_missing_err
    };
    pm_agent_init(&ag, &cfg1);
    pm_agent_prompt_text(&ag, "call missing");
    bool saw_custom_err = false;
    for (size_t i = 0; i < ag.msg_count; i++) {
        if (ag.messages[i].role == PM_ROLE_TOOL_RESULT && ag.messages[i].is_error &&
            strstr(ag.messages[i].text, "Custom missing tool hint") != NULL) {
            saw_custom_err = true;
        }
    }
    PM_ASSERT(saw_custom_err, "missingToolError custom message");
    pm_agent_destroy(&ag);

    memset(&ac, 0, sizeof(ac));
    ac.mode = 2;
    pm_agent_config_t cfg2 = {
        .stream_fn = adv_stream,
        .stream_ctx = &ac,
        .after_tool_call = adv_after_override,
        .tool_execution = PM_TOOL_EXEC_SEQUENTIAL
    };
    pm_agent_init(&ag, &cfg2);
    pm_tool_def_t td = { "adv", "adv", "adv", PM_TOOL_EXEC_SEQUENTIAL, {0}, 0, NULL, adv_tool_exec, &ac };
    pm_tool_registry_add(&ag.tools, td);
    pm_agent_subscribe(&ag, adv_listener, &ac);
    pm_agent_prompt_text(&ag, "partial terminate");
    PM_ASSERT(ac.turn == 2, "partial terminate continues to turn 2");
    bool saw_override = false;
    for (size_t i = 0; i < ag.msg_count; i++) {
        if (ag.messages[i].role == PM_ROLE_TOOL_RESULT &&
            strcmp(ag.messages[i].text, "overridden") == 0 &&
            ag.messages[i].usage.total_tokens == 77) {
            saw_override = true;
        }
    }
    PM_ASSERT(saw_override, "afterToolCall content and usage override");
    int upd_before = ac.updates_seen;
    if (ac.captured_upd) {
        pm_tool_result_t late = pm_tool_result_ok("late", 4);
        ac.captured_upd(&late, ac.captured_uctx);
        pm_tool_result_free(&late);
    }
    PM_ASSERT(ac.updates_seen == upd_before, "post-settlement onUpdate ignored");
    pm_agent_destroy(&ag);

    memset(&ac, 0, sizeof(ac));
    ac.mode = 3;
    pm_agent_config_t cfg3 = {
        .stream_fn = adv_stream,
        .stream_ctx = &ac,
        .tool_execution = PM_TOOL_EXEC_SEQUENTIAL
    };
    pm_agent_init(&ag, &cfg3);
    pm_tool_registry_add(&ag.tools, td);
    pm_agent_prompt_text(&ag, "all terminate");
    PM_ASSERT(ac.turn == 1, "all terminate stops after turn 1");
    bool saw_tools_added = false;
    for (size_t i = 0; i < ag.msg_count; i++) {
        if (ag.messages[i].role == PM_ROLE_SYSTEM && ag.messages[i].tools_added_count == 1 &&
            strcmp(ag.messages[i].tools_added[0], "adv") == 0) {
            saw_tools_added = true;
        }
    }
    PM_ASSERT(saw_tools_added, "tool loadout diffing toolsAdded");
    pm_agent_destroy(&ag);
    return 0;
}

static int test_edit_edge_cases_ported(void) {
    char dir[] = "/tmp/pi-metal-edit-edge-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp");

    pm_buf_t b;
    pm_buf_init(&b, 16384);
    for (int i = 1; i <= 600; i++) {
        char ln[32];
        snprintf(ln, sizeof(ln), "line %03d\n", i);
        pm_buf_append_cstr(&b, ln);
    }
    char gapf[256];
    snprintf(gapf, sizeof(gapf), "%s/gap.txt", dir);
    write_file_raw(gapf, b.data, b.len);
    pm_buf_free(&b);

    pm_edit_op_t gops[3] = {
        { { "line 100\n", 9 }, { "LINE 100\n", 9 } },
        { { "line 300\n", 9 }, { "LINE 300\n", 9 } },
        { { "line 500\n", 9 }, { "LINE 500\n", 9 } }
    };
    pm_tool_result_t gr = pm_exec_edit(dir, gapf, gops, 3, NULL);
    PM_ASSERT(!gr.is_error && gr.diff != NULL, "600-line multi-edit");
    PM_ASSERT(strstr(gr.diff, "LINE 100") != NULL && strstr(gr.diff, "LINE 300") != NULL && strstr(gr.diff, "LINE 500") != NULL, "all 3 hunks shown");
    PM_ASSERT(strstr(gr.diff, "...") != NULL && strstr(gr.diff, "line 250") == NULL, "unchanged gap collapsed");
    PM_ASSERT(pm_neon_count_byte((const uint8_t *)gr.diff, strlen(gr.diff), '\n') < 50, "compact diff");
    pm_tool_result_free(&gr);

    char origf[256];
    snprintf(origf, sizeof(origf), "%s/orig.txt", dir);
    write_file_raw(origf, "foo\nbar\nbaz\n", 12);
    pm_edit_op_t niops[2] = {
        { { "foo\n", 4 }, { "foo bar\n", 8 } },
        { { "bar\n", 4 }, { "BAR\n", 4 } }
    };
    pm_tool_result_t nir = pm_exec_edit(dir, origf, niops, 2, NULL);
    PM_ASSERT(!nir.is_error, "non-incremental edit ok");
    pm_tool_result_free(&nir);
    char *after = read_file_str(origf);
    PM_ASSERT(after && strcmp(after, "foo bar\nBAR\nbaz\n") == 0, "matched against original");
    free(after);

    char atomf[256];
    snprintf(atomf, sizeof(atomf), "%s/atomic.txt", dir);
    write_file_raw(atomf, "alpha\nbeta\ngamma\n", 17);
    pm_edit_op_t aops[2] = {
        { { "alpha\n", 6 }, { "ALPHA\n", 6 } },
        { { "missing\n", 8 }, { "MISSING\n", 8 } }
    };
    pm_tool_result_t ar = pm_exec_edit(dir, atomf, aops, 2, NULL);
    PM_ASSERT(ar.is_error && strstr(ar.text, "Could not find") != NULL, "atomic edit fails");
    pm_tool_result_free(&ar);
    char *still = read_file_str(atomf);
    PM_ASSERT(still && strcmp(still, "alpha\nbeta\ngamma\n") == 0, "no partial write on failure");
    free(still);

    char rof[256];
    snprintf(rof, sizeof(rof), "%s/ro.txt", dir);
    write_file_raw(rof, "hello\n", 6);
    chmod(rof, 0444);
    pm_edit_op_t roop = { { "hello", 5 }, { "world", 5 } };
    pm_tool_result_t ror = pm_exec_edit(dir, rof, &roop, 1, NULL);
    PM_ASSERT(ror.is_error && strstr(ror.text, "Error code: EACCES.") != NULL, "readonly EACCES");
    pm_tool_result_free(&ror);
    chmod(rof, 0644);

    char legf[256];
    snprintf(legf, sizeof(legf), "%s/legacy.txt", dir);
    write_file_raw(legf, "before text\n", 12);
    pm_tool_registry_t reg;
    pm_tool_registry_init(&reg);
    pm_register_builtin_tools(&reg);
    const pm_tool_def_t *et = pm_tool_registry_find(&reg, "edit", 4);
    PM_ASSERT(et != NULL && et->prepare_args != NULL, "edit prepare_args exists");
    pm_arena_t arena;
    pm_arena_init(&arena, 65536);
    char leg_json[512];
    snprintf(leg_json, sizeof(leg_json), "{\"path\":\"%s\",\"oldText\":\"before\",\"newText\":\"after\"}", legf);
    const char *perr = NULL;
    pm_json_val_t *parsed = pm_json_parse(&arena, leg_json, strlen(leg_json), &perr);
    pm_json_val_t *prepped = et->prepare_args(&arena, parsed);
    pm_tool_result_t legr = et->execute("leg1", prepped, dir, NULL, NULL, NULL, NULL);
    PM_ASSERT(!legr.is_error, "legacy oldText/newText prepared and applied");
    pm_tool_result_free(&legr);
    char *lafter = read_file_str(legf);
    PM_ASSERT(lafter && strcmp(lafter, "after text\n") == 0, "legacy edit content");
    free(lafter);
    pm_arena_destroy(&arena);
    pm_tool_registry_destroy(&reg);

    rm_rf_dir(dir);
    return 0;
}

typedef struct {
    char lines[8][128];
    size_t count;
} jsonl_cap_t;

static void on_jsonl_cap(const char *line, size_t len, void *ctx) {
    jsonl_cap_t *c = (jsonl_cap_t *)ctx;
    if (c->count < 8) {
        size_t n = len < 127 ? len : 127;
        memcpy(c->lines[c->count], line, n);
        c->lines[c->count][n] = '\0';
        c->count++;
    }
}

static int test_jsonl_unicode_framing_ported(void) {
    pm_jsonl_reader_t jr;
    pm_jsonl_init(&jr);
    jsonl_cap_t cap;
    memset(&cap, 0, sizeof(cap));
    const char *chunk1 = "{\"text\":\"a\xE2\x80\xA8" "b\xE2\x80\xA9" "c\"}\r\n{\"n\":";
    const char *chunk2 = "2}\n{\"last\":true}";
    pm_jsonl_push(&jr, chunk1, strlen(chunk1), on_jsonl_cap, &cap);
    pm_jsonl_push(&jr, chunk2, strlen(chunk2), on_jsonl_cap, &cap);
    pm_jsonl_end(&jr, on_jsonl_cap, &cap);
    pm_jsonl_free(&jr);

    PM_ASSERT(cap.count == 3, "jsonl 3 lines preserving U+2028/U+2029");
    PM_ASSERT(strstr(cap.lines[0], "\xE2\x80\xA8") != NULL && strstr(cap.lines[0], "\xE2\x80\xA9") != NULL, "unicode separators intact");
    PM_ASSERT(strcmp(cap.lines[1], "{\"n\":2}") == 0, "chunk boundary joined");
    PM_ASSERT(strcmp(cap.lines[2], "{\"last\":true}") == 0, "eof line flushed");
    return 0;
}

typedef struct {
    _Atomic(int) active;
    _Atomic(int) peak;
    _Atomic(int) started;
    pm_abort_signal_t *sig;
    bool trigger_abort;
} conc_ctx_t;

static pm_message_t conc_stream(const pm_message_t *msgs, size_t cnt, pm_abort_signal_t *sig, void (*on_delta)(const char *, size_t, void *), void *dctx, void *vctx) {
    (void)msgs; (void)cnt; (void)sig; (void)on_delta; (void)dctx;
    conc_ctx_t *cc = (conc_ctx_t *)vctx;
    int cur = atomic_fetch_add(&cc->active, 1) + 1;
    int prev = atomic_load(&cc->peak);
    while (cur > prev && !atomic_compare_exchange_weak(&cc->peak, &prev, cur)) {}
    int st = atomic_fetch_add(&cc->started, 1) + 1;
    if (cc->trigger_abort && st >= 2 && cc->sig) pm_abort_trigger(cc->sig);
    usleep(12000);
    atomic_fetch_sub(&cc->active, 1);
    return pm_msg_assistant("conc-ok", PM_STOP_STOP);
}

static int test_subagent_bounded_and_abort_ported(void) {
    pm_subagent_pool_t *pool = pm_subagent_pool_create(8);
    PM_ASSERT(pool != NULL, "pool");

    conc_ctx_t cc;
    memset(&cc, 0, sizeof(cc));
    pm_subagent_spec_t specs[8];
    pm_subagent_result_t res[8];
    for (int i = 0; i < 8; i++) {
        memset(&specs[i], 0, sizeof(specs[i]));
        specs[i].id = (uint32_t)i;
        specs[i].prompt = "work";
        specs[i].stream_fn = conc_stream;
        specs[i].stream_ctx = &cc;
    }
    PM_ASSERT(pm_subagent_run_batch(pool, specs, 8, 4, NULL, res) == 0, "bounded batch");
    PM_ASSERT(atomic_load(&cc.peak) <= 4 && atomic_load(&cc.started) == 8, "peak concurrency <= 4");
    pm_subagent_results_free(res, 8);

    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    memset(&cc, 0, sizeof(cc));
    cc.sig = &sig;
    cc.trigger_abort = true;
    pm_subagent_spec_t specs2[12];
    pm_subagent_result_t res2[12];
    for (int i = 0; i < 12; i++) {
        memset(&specs2[i], 0, sizeof(specs2[i]));
        specs2[i].id = (uint32_t)i;
        specs2[i].prompt = "hold";
        specs2[i].stream_fn = conc_stream;
        specs2[i].stream_ctx = &cc;
    }
    PM_ASSERT(pm_subagent_run_batch(pool, specs2, 12, 2, &sig, res2) == 0, "midflight abort batch");
    int aborted_n = 0;
    for (int i = 0; i < 12; i++) {
        if (atomic_load(&res2[i].status) == PM_SUB_ABORTED) aborted_n++;
    }
    PM_ASSERT(aborted_n >= 6 && atomic_load(&cc.started) < 12, "queued tasks stopped by midflight abort");
    pm_subagent_results_free(res2, 12);

    pm_subagent_pool_destroy(pool);
    return 0;
}

static int test_session_branch_and_tui_extras(void) {
    pm_session_t s;
    pm_session_init(&s, "/tmp", NULL, false);
    pm_message_t m1 = pm_msg_user("root");
    pm_message_t m2 = pm_msg_assistant("branch A", PM_STOP_STOP);
    pm_message_t m3 = pm_msg_assistant("branch B", PM_STOP_STOP);
    char root_id[40];
    strncpy(root_id, pm_session_append_message(&s, &m1), 39);
    root_id[39] = '\0';
    pm_session_append_message(&s, &m2);
    PM_ASSERT(pm_session_branch_to(&s, root_id) == 0, "branch to root");
    pm_session_append_message(&s, &m3);
    pm_message_t *proj = NULL;
    size_t pn = pm_session_project(&s, &proj);
    PM_ASSERT(pn == 2 && strcmp(proj[0].text, "root") == 0 && strcmp(proj[1].text, "branch B") == 0, "branch projection");
    for (size_t i = 0; i < pn; i++) pm_msg_free(&proj[i]);
    free(proj);
    pm_msg_free(&m1);
    pm_msg_free(&m2);
    pm_msg_free(&m3);
    pm_session_destroy(&s);

    pm_tui_screen_t scr;
    pm_tui_screen_init(&scr, 100, 30);
    pm_tui_draw_markdown_line(&scr, 2, 1, 80, "# Title with **bold** and `code`", 32, false, 0x001E2023u);
    uint8_t st[16];
    for (int i = 0; i < 16; i++) st[i] = (uint8_t)(i % 5);
    pm_tui_draw_subagent_grid(&scr, 68, 1, 30, 12, st, 16);
    size_t n = pm_tui_diff_and_emit(&scr);
    PM_ASSERT(n > 0, "tui markdown + subagent grid emit");
    pm_tui_screen_destroy(&scr);
    return 0;
}

static pm_message_t subtool_parent_stream(
    const pm_message_t *msgs, size_t cnt, pm_abort_signal_t *sig,
    void (*on_delta)(const char *, size_t, void *), void *dctx, void *ctx)
{
    (void)sig; (void)on_delta; (void)dctx;
    int *turn = (int *)ctx;
    (*turn)++;
    if (*turn == 1) {
        pm_message_t m = pm_msg_assistant("spawning workers", PM_STOP_TOOL_USE);
        pm_msg_add_tool_call(&m, "tc_sub_1", "subagent",
            "{\"tasks\":[\"alpha\",{\"task\":\"beta\",\"name\":\"w2\"},\"gamma\"],\"max_concurrency\":2}");
        return m;
    }
    const char *tr = (cnt > 0 && msgs[cnt - 1].text) ? msgs[cnt - 1].text : "";
    char buf[512];
    snprintf(buf, sizeof(buf), "PARENT_GOT:%.*s", 480, tr);
    return pm_msg_assistant(buf, PM_STOP_STOP);
}

static int test_subagent_tool_ported(void) {
    pm_subagent_pool_t *pool = pm_subagent_pool_create(4);
    PM_ASSERT(pool != NULL, "subagent pool");

    pm_agent_t ag;
    int turn = 0;
    pm_agent_config_t cfg;
    memset(&cfg, 0, sizeof(cfg));
    cfg.cwd = ".";
    cfg.stream_fn = subtool_parent_stream;
    cfg.stream_ctx = &turn;
    pm_agent_init(&ag, &cfg);
    pm_register_builtin_tools(&ag.tools);
    PM_ASSERT(pm_tool_registry_find(&ag.tools, "subagent", 8) != NULL, "subagent tool registered");

    pm_subagent_tool_ctx_t sctx = { pool, pm_default_mock_stream, NULL, NULL };
    pm_agent_bind_subagent_tool(&ag, &sctx);

    PM_ASSERT(pm_agent_prompt_text(&ag, "run 3 subagents") == 0, "subagent tool prompt");
    PM_ASSERT(turn == 2, "2 turns executed");
    PM_ASSERT(ag.msg_count >= 4, "messages recorded");
    const pm_message_t *trm = &ag.messages[ag.msg_count - 2];
    PM_ASSERT(trm->role == PM_ROLE_TOOL_RESULT && !trm->is_error, "subagent tool result ok");
    PM_ASSERT(strstr(trm->text, "ok: alpha") != NULL, "alpha result present");
    PM_ASSERT(strstr(trm->text, "ok: beta") != NULL, "beta result present");
    PM_ASSERT(strstr(trm->text, "ok: gamma") != NULL, "gamma result present");

    pm_arena_t arena;
    pm_arena_init(&arena, 65536);
    const char *perr = NULL;
    pm_json_val_t *arr = pm_json_parse(&arena, trm->text, trm->text_len, &perr);
    PM_ASSERT(arr != NULL && arr->type == PM_JSON_ARRAY && arr->v.arr.count == 3, "structured json array of 3");

    pm_json_val_t *single_args = pm_json_parse(&arena, "{\"task\":\"solo_job\"}", 19, &perr);
    pm_tool_result_t sr = pm_exec_subagent_tool("s1", single_args, ".", NULL, NULL, NULL, &sctx);
    PM_ASSERT(!sr.is_error && strstr(sr.text, "ok: solo_job") != NULL, "single task subagent ok");
    pm_tool_result_free(&sr);

    pm_json_val_t *bad_args = pm_json_parse(&arena, "{}", 2, &perr);
    pm_tool_result_t br = pm_exec_subagent_tool("s2", bad_args, ".", NULL, NULL, NULL, &sctx);
    PM_ASSERT(br.is_error, "missing task errors cleanly");
    pm_tool_result_free(&br);

    pm_arena_destroy(&arena);
    pm_agent_destroy(&ag);
    pm_subagent_pool_destroy(pool);
    return 0;
}

typedef struct {
    int listen_fd;
    int port;
    int mode;
    int req_count;
    char req_paths[4][128];
    char req_headers[4][2048];
    char req_bodies[4][4096];
    char file_path[256];
    _Atomic(bool) hold_abort;
} loopback_srv_t;

static ssize_t read_http_req(int fd, char *buf, size_t cap) {
    size_t total = 0;
    size_t clen = 0;
    size_t hdr_end = 0;
    while (total + 1 < cap) {
        ssize_t n = read(fd, buf + total, cap - 1 - total);
        if (n <= 0) break;
        total += (size_t)n;
        buf[total] = '\0';
        if (!hdr_end) {
            char *p = strstr(buf, "\r\n\r\n");
            if (p) {
                hdr_end = (size_t)(p - buf) + 4;
                const char *cl = strcasestr(buf, "Content-Length:");
                if (cl) clen = (size_t)strtoul(cl + 15, NULL, 10);
            }
        }
        if (hdr_end && total >= hdr_end + clen) break;
    }
    return (ssize_t)total;
}

static void *loopback_srv_thread(void *arg) {
    loopback_srv_t *s = (loopback_srv_t *)arg;
    for (int r = 0; r < 3; r++) {
        int cfd = accept(s->listen_fd, NULL, NULL);
        if (cfd < 0) break;
        char raw[8192];
        ssize_t nr = read_http_req(cfd, raw, sizeof(raw));
        if (nr > 0) {
            int idx = s->req_count;
            if (idx < 4) {
                char *sp1 = strchr(raw, ' ');
                if (sp1) {
                    sp1++;
                    char *sp2 = strchr(sp1, ' ');
                    size_t pl = sp2 ? (size_t)(sp2 - sp1) : 0;
                    if (pl >= sizeof(s->req_paths[idx])) pl = sizeof(s->req_paths[idx]) - 1;
                    memcpy(s->req_paths[idx], sp1, pl);
                    s->req_paths[idx][pl] = '\0';
                }
                char *hend = strstr(raw, "\r\n\r\n");
                if (hend) {
                    size_t hl = (size_t)(hend - raw);
                    if (hl >= sizeof(s->req_headers[idx])) hl = sizeof(s->req_headers[idx]) - 1;
                    memcpy(s->req_headers[idx], raw, hl);
                    s->req_headers[idx][hl] = '\0';
                    const char *body = hend + 4;
                    size_t bl = (size_t)nr - (size_t)(body - raw);
                    if (bl >= sizeof(s->req_bodies[idx])) bl = sizeof(s->req_bodies[idx]) - 1;
                    memcpy(s->req_bodies[idx], body, bl);
                    s->req_bodies[idx][bl] = '\0';
                }
                s->req_count++;
            }
        }
        char resp[4096];
        if (s->mode == 0) {
            if (r == 0) {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "event: message_start\ndata: {\"type\":\"message_start\",\"message\":{\"usage\":{\"input_tokens\":42,\"cache_read_input_tokens\":5}}}\n\n"
                    "event: content_block_start\ndata: {\"type\":\"content_block_start\",\"index\":0,\"content_block\":{\"type\":\"text\",\"text\":\"\"}}\n\n"
                    "event: content_block_delta\ndata: {\"type\":\"content_block_delta\",\"index\":0,\"delta\":{\"type\":\"text_delta\",\"text\":\"Reading \"}}\n\n"
                    "event: content_block_stop\ndata: {\"type\":\"content_block_stop\",\"index\":0}\n\n"
                    "event: content_block_start\ndata: {\"type\":\"content_block_start\",\"index\":1,\"content_block\":{\"type\":\"tool_use\",\"id\":\"toolu_01\",\"name\":\"read\",\"input\":{}}}\n\n"
                    "event: content_block_delta\ndata: {\"type\":\"content_block_delta\",\"index\":1,\"delta\":{\"type\":\"input_json_delta\",\"partial_json\":\"{\\\"path\\\":\\\"\"}}\n\n"
                    "event: content_block_delta\ndata: {\"type\":\"content_block_delta\",\"index\":1,\"delta\":{\"type\":\"input_json_delta\",\"partial_json\":\"%s\\\"}\"}}\n\n"
                    "event: content_block_stop\ndata: {\"type\":\"content_block_stop\",\"index\":1}\n\n"
                    "event: message_delta\ndata: {\"type\":\"message_delta\",\"delta\":{\"stop_reason\":\"tool_use\"},\"usage\":{\"output_tokens\":17}}\n\n"
                    "event: message_stop\ndata: {\"type\":\"message_stop\"}\n\n",
                    s->file_path);
            } else if (r == 1) {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "event: message_start\ndata: {\"type\":\"message_start\",\"message\":{\"usage\":{\"input_tokens\":60}}}\n\n"
                    "event: content_block_delta\ndata: {\"type\":\"content_block_delta\",\"index\":0,\"delta\":{\"type\":\"text_delta\",\"text\":\"Anthropic \"}}\n\n"
                    "event: content_block_delta\ndata: {\"type\":\"content_block_delta\",\"index\":0,\"delta\":{\"type\":\"text_delta\",\"text\":\"verified!\"}}\n\n"
                    "event: message_delta\ndata: {\"type\":\"message_delta\",\"delta\":{\"stop_reason\":\"end_turn\"},\"usage\":{\"output_tokens\":9}}\n\n"
                    "event: message_stop\ndata: {\"type\":\"message_stop\"}\n\n");
            } else {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 401 Unauthorized\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n"
                    "{\"type\":\"error\",\"error\":{\"message\":\"invalid x-api-key\"}}");
            }
            pm_write_all(cfd, resp, strlen(resp));
        } else {
            if (r == 0) {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "data: {\"choices\":[{\"index\":0,\"delta\":{\"content\":\"Checking \"},\"finish_reason\":null}]}\n\n"
                    "data: {\"choices\":[{\"index\":0,\"delta\":{\"tool_calls\":[{\"index\":0,\"id\":\"call_oai_1\",\"type\":\"function\",\"function\":{\"name\":\"read\",\"arguments\":\"{\\\"path\\\":\\\"\"}}]},\"finish_reason\":null}]}\n\n"
                    "data: {\"choices\":[{\"index\":0,\"delta\":{\"tool_calls\":[{\"index\":0,\"function\":{\"arguments\":\"%s\\\"}\"}}]},\"finish_reason\":null}]}\n\n"
                    "data: {\"choices\":[{\"index\":0,\"delta\":{},\"finish_reason\":\"tool_calls\"}]}\n\n"
                    "data: [DONE]\n\n",
                    s->file_path);
                pm_write_all(cfd, resp, strlen(resp));
            } else if (r == 1) {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "data: {\"choices\":[{\"index\":0,\"delta\":{\"content\":\"OpenAI \"},\"finish_reason\":null}]}\n\n"
                    "data: {\"choices\":[{\"index\":0,\"delta\":{\"content\":\"stream ok\"},\"finish_reason\":null}]}\n\n"
                    "data: {\"choices\":[{\"index\":0,\"delta\":{},\"finish_reason\":\"stop\"}],\"usage\":{\"prompt_tokens\":30,\"completion_tokens\":8,\"total_tokens\":38}}\n\n"
                    "data: [DONE]\n\n");
                pm_write_all(cfd, resp, strlen(resp));
            } else {
                const char *hdr = "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "data: {\"choices\":[{\"index\":0,\"delta\":{\"content\":\"part1\"},\"finish_reason\":null}]}\n\n";
                pm_write_all(cfd, hdr, strlen(hdr));
                for (int w = 0; w < 50 && atomic_load(&s->hold_abort); w++) usleep(20000);
            }
        }
        close(cfd);
    }
    return NULL;
}

static int start_loopback_srv(loopback_srv_t *s, int mode, const char *fpath) {
    memset(s, 0, sizeof(*s));
    s->mode = mode;
    snprintf(s->file_path, sizeof(s->file_path), "%s", fpath);
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return -1;
    int one = 1;
    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    addr.sin_port = 0;
    if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) != 0 || listen(fd, 8) != 0) {
        close(fd);
        return -1;
    }
    socklen_t alen = sizeof(addr);
    getsockname(fd, (struct sockaddr *)&addr, &alen);
    s->listen_fd = fd;
    s->port = ntohs(addr.sin_port);
    return 0;
}

static void on_abort_after_delta(const char *d, size_t len, void *ctx) {
    (void)d; (void)len;
    pm_abort_signal_t *sig = (pm_abort_signal_t *)ctx;
    pm_abort_trigger(sig);
}

static int test_image_invalid(void) {
    pm_provider_config_t cfg = {.kind = PM_PROV_OPENAI, .model = "test",
        .base_url = "http://127.0.0.1:1", .api_key_env = "PM_TEST_OAI_KEY"};
    setenv("PM_TEST_OAI_KEY", "dummy", 1);
    setenv("PI_IMAGE_PATH", "/dev/null", 1);
    pm_message_t m = pm_msg_user("check");
    pm_message_t r = pm_provider_stream(&m, 1, NULL, NULL, NULL, &cfg);
    unsetenv("PI_IMAGE_PATH");
    unsetenv("PM_TEST_OAI_KEY");
    PM_ASSERT(r.stop_reason == PM_STOP_ERROR && r.error_message &&
              strstr(r.error_message, "PI_IMAGE_PATH"), "reject nonregular image locally");
    pm_msg_free(&r);
    pm_msg_free(&m);
    return 0;
}

static int test_provider_anthropic_loopback(void) {
    char dir[] = "/tmp/pm-test-ant-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp ant");
    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/hello.txt", dir);
    write_file_raw(fpath, "PURE_ARM64_SECRET_CONTENT\n", 26);

    loopback_srv_t srv;
    PM_ASSERT(start_loopback_srv(&srv, 0, fpath) == 0, "start ant loopback");
    pthread_t th;
    pthread_create(&th, NULL, loopback_srv_thread, &srv);

    setenv("PM_TEST_ANT_KEY", "test_ant_placeholder_01", 1);
    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d", srv.port);

    pm_agent_t ag;
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_ANTHROPIC;
    pcfg.base_url = url;
    pcfg.model = "claude-test";
    pcfg.api_key_env = "PM_TEST_ANT_KEY";
    pcfg.system_prompt = "You are a test agent";
    pcfg.max_tokens = 256;

    pm_agent_config_t acfg;
    memset(&acfg, 0, sizeof(acfg));
    acfg.cwd = dir;
    acfg.stream_fn = pm_provider_stream;
    acfg.stream_ctx = &pcfg;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;

    char image[] = "/tmp/pi-image-XXXXXX";
    int fd = mkstemp(image);
    PM_ASSERT(fd >= 0 && write(fd, "\211PNG\r\n\032\n\0ab", 11) == 11, "binary fixture");
    close(fd);
    setenv("PI_IMAGE_PATH", image, 1);
    PM_ASSERT(pm_agent_prompt_text(&ag, "read hello.txt") == 0, "anthropic prompt");
    unsetenv("PI_IMAGE_PATH");
    unlink(image);
    PM_ASSERT(strstr(srv.req_bodies[0], "\"type\":\"image\",\"source\":{\"type\":\"base64\",\"media_type\":\"image/png\",\"data\":\"iVBORw0KGgoAYWI=\"}}]}"), "image wire block");
    PM_ASSERT(ag.error_message == NULL, "no error on anthropic 2-turn");
    PM_ASSERT(ag.msg_count >= 4, "user + assistant(tool) + toolResult + assistant");
    const pm_message_t *fin = &ag.messages[ag.msg_count - 1];
    PM_ASSERT(strcmp(fin->text, "Anthropic verified!") == 0, "anthropic final streamed text");
    PM_ASSERT(fin->usage.input == 60 && fin->usage.output == 9, "anthropic usage parsed");
    PM_ASSERT(strcmp(srv.req_paths[0], "/v1/messages") == 0, "anthropic endpoint /v1/messages");
    PM_ASSERT(strcasestr(srv.req_headers[0], "x-api-key: test_ant_placeholder_01") != NULL, "x-api-key header");
    PM_ASSERT(strcasestr(srv.req_headers[0], "anthropic-version: 2023-06-01") != NULL, "anthropic-version header");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"stream\":true") != NULL, "stream:true in body");
    PM_ASSERT(strstr(srv.req_bodies[0], "\"tools\":[") != NULL, "tools schema in body");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"type\":\"tool_result\"") != NULL, "tool_result sent on turn 2");
    PM_ASSERT(strstr(srv.req_bodies[1], "PURE_ARM64_SECRET_CONTENT") != NULL, "real read content sent to model");

    pm_agent_prompt_text(&ag, "trigger 401");
    PM_ASSERT(ag.error_message != NULL && strstr(ag.error_message, "401") != NULL, "401 error surfaced");

    pthread_join(th, NULL);
    close(srv.listen_fd);
    pm_agent_destroy(&ag);
    unsetenv("PM_TEST_ANT_KEY");
    rm_rf_dir(dir);
    return 0;
}

static int test_provider_openai_loopback(void) {
    char dir[] = "/tmp/pm-test-oai-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp oai");
    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/data.txt", dir);
    write_file_raw(fpath, "OPENAI_ASM_LOOPBACK_OK\n", 23);

    pm_provider_config_t dcfg;
    memset(&dcfg, 0, sizeof(dcfg));
    dcfg.base_url = "http://127.0.0.1:8081/v1";
    PM_ASSERT(pm_provider_detect(&dcfg) == PM_PROV_OPENAI, "detect openai from non-anthropic url");
    dcfg.base_url = "https://api.anthropic.com";
    PM_ASSERT(pm_provider_detect(&dcfg) == PM_PROV_ANTHROPIC, "detect anthropic from url");

    loopback_srv_t srv;
    PM_ASSERT(start_loopback_srv(&srv, 1, fpath) == 0, "start oai loopback");
    atomic_store(&srv.hold_abort, true);
    pthread_t th;
    pthread_create(&th, NULL, loopback_srv_thread, &srv);

    setenv("PM_TEST_OAI_KEY", "test_oai_placeholder_02", 1);
    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1", srv.port);

    pm_agent_t ag;
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_OPENAI;
    pcfg.base_url = url;
    pcfg.model = "gpt-test";
    pcfg.api_key_env = "PM_TEST_OAI_KEY";
    pcfg.max_tokens = 256;

    pm_agent_config_t acfg;
    memset(&acfg, 0, sizeof(acfg));
    acfg.cwd = dir;
    acfg.stream_fn = pm_provider_stream;
    acfg.stream_ctx = &pcfg;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;

    char image[] = "/tmp/pi-image-XXXXXX";
    int fd = mkstemp(image);
    PM_ASSERT(fd >= 0 && write(fd, "\211PNG\r\n\032\n\0ab", 11) == 11, "binary fixture");
    close(fd);
    setenv("PI_IMAGE_PATH", image, 1);
    PM_ASSERT(pm_agent_prompt_text(&ag, "read data.txt") == 0, "openai prompt");
    unsetenv("PI_IMAGE_PATH");
    unlink(image);
    PM_ASSERT(strstr(srv.req_bodies[0], "\"type\":\"image_url\",\"image_url\":{\"url\":\"data:image/png;base64,iVBORw0KGgoAYWI=\"}}]}"), "image wire block");
    PM_ASSERT(ag.error_message == NULL, "no error on openai 2-turn");
    const pm_message_t *fin = &ag.messages[ag.msg_count - 1];
    PM_ASSERT(strcmp(fin->text, "OpenAI stream ok") == 0, "openai final streamed text");
    PM_ASSERT(fin->usage.total_tokens == 38, "openai usage total_tokens");
    PM_ASSERT(strcmp(srv.req_paths[0], "/v1/chat/completions") == 0, "openai endpoint /v1/chat/completions");
    PM_ASSERT(strcasestr(srv.req_headers[0], "Authorization: Bearer test_oai_placeholder_02") != NULL, "bearer header");
    PM_ASSERT(strcasestr(srv.req_headers[0], "x-opencode-session:") == NULL, "non-opencode endpoint omits x-opencode-session");
    PM_ASSERT(strstr(srv.req_bodies[1], "\"role\":\"tool\"") != NULL, "role tool sent on turn 2");
    PM_ASSERT(strstr(srv.req_bodies[1], "OPENAI_ASM_LOOPBACK_OK") != NULL, "real read content sent to openai");

    pm_abort_signal_t sig;
    pm_abort_init(&sig);
    pm_message_t um = pm_msg_user("cancel me");
    pm_message_t abm = pm_provider_stream(&um, 1, &sig, on_abort_after_delta, &sig, &pcfg);
    PM_ASSERT(abm.stop_reason == PM_STOP_ABORTED, "mid-stream abort returns PM_STOP_ABORTED");
    atomic_store(&srv.hold_abort, false);
    pm_msg_free(&um);
    pm_msg_free(&abm);

    pthread_join(th, NULL);
    close(srv.listen_fd);
    pm_agent_destroy(&ag);
    unsetenv("PM_TEST_OAI_KEY");
    rm_rf_dir(dir);
    return 0;
}

static int extract_header_val(const char *headers, const char *name, char *out, size_t cap) {
    const char *p = strcasestr(headers, name);
    if (!p) return 0;
    p += strlen(name);
    while (*p == ' ' || *p == '\t') p++;
    size_t i = 0;
    while (*p && *p != '\r' && *p != '\n' && i + 1 < cap) out[i++] = *p++;
    out[i] = '\0';
    return (int)i;
}

static int test_provider_opencode_session_header(void) {
    char dir[] = "/tmp/pm-test-oc-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp oc");
    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/oc.txt", dir);
    write_file_raw(fpath, "OPENCODE_SESSION_OK\n", 20);

    loopback_srv_t srv;
    PM_ASSERT(start_loopback_srv(&srv, 1, fpath) == 0, "start oc loopback");
    atomic_store(&srv.hold_abort, false);
    pthread_t th;
    pthread_create(&th, NULL, loopback_srv_thread, &srv);

    setenv("PM_TEST_OC_KEY", "test_oc_placeholder_03", 1);
    char url[160];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/opencode.ai/inference/go/openai/v1", srv.port);

    pm_agent_t ag;
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_OPENAI;
    pcfg.base_url = url;
    pcfg.model = "deepseek-v4.1-flash";
    pcfg.api_key_env = "PM_TEST_OC_KEY";
    pcfg.max_tokens = 256;

    pm_agent_config_t acfg;
    memset(&acfg, 0, sizeof(acfg));
    acfg.cwd = dir;
    acfg.stream_fn = pm_provider_stream;
    acfg.stream_ctx = &pcfg;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;

    PM_ASSERT(pm_agent_prompt_text(&ag, "read oc.txt") == 0, "opencode 2-turn prompt");
    PM_ASSERT(ag.error_message == NULL, "no error on opencode 2-turn");
    PM_ASSERT(srv.req_count >= 2, "two turns reached server");

    char sid1[128], sid2[128], sid3[128];
    int l1 = extract_header_val(srv.req_headers[0], "x-opencode-session:", sid1, sizeof(sid1));
    int l2 = extract_header_val(srv.req_headers[1], "x-opencode-session:", sid2, sizeof(sid2));
    PM_ASSERT(l1 >= 20 && strncmp(sid1, "ses_", 4) == 0, "x-opencode-session sent with ses_ id on opencode.ai url");
    PM_ASSERT(l2 == l1 && strcmp(sid1, sid2) == 0, "x-opencode-session stays stable across turns");

    char url_plain[128];
    snprintf(url_plain, sizeof(url_plain), "http://127.0.0.1:%d/v1", srv.port);
    pcfg.base_url = url_plain;
    pcfg.provider_name = "opencode-go";
    pm_message_t um = pm_msg_user("check provider name");
    pm_message_t rm = pm_provider_stream(&um, 1, NULL, NULL, NULL, &pcfg);
    pm_msg_free(&um);
    pm_msg_free(&rm);

    pthread_join(th, NULL);
    close(srv.listen_fd);

    int l3 = extract_header_val(srv.req_headers[2], "x-opencode-session:", sid3, sizeof(sid3));
    PM_ASSERT(l3 == l1 && strcmp(sid1, sid3) == 0, "x-opencode-session sent on opencode-go provider name");

    pm_agent_destroy(&ag);
    unsetenv("PM_TEST_OC_KEY");
    rm_rf_dir(dir);
    return 0;
}

static int test_fast_tool_dispatch_parity(void) {
    pm_tool_registry_t reg;
    pm_tool_registry_init(&reg);
    pm_register_builtin_tools(&reg);

    const char *builtins[8] = { "read", "write", "edit", "ls", "find", "grep", "bash", "subagent" };
    for (int i = 0; i < 8; i++) {
        size_t l = strlen(builtins[i]);
        uint64_t h = pm_fnv1a64(builtins[i], l);
        int32_t idx = pm_tool_dispatch_asm(&reg.table, h, builtins[i], (uint32_t)l);
        PM_ASSERT(idx == i, "builtin tool fast dispatch exact index");
        const pm_tool_def_t *td = pm_tool_registry_find(&reg, builtins[i], l);
        PM_ASSERT(td != NULL && strcmp(td->name, builtins[i]) == 0, "registry find matches");
    }

    const char *customs[] = { "a", "xy", "cat", "abcd", "abcde", "abcdef", "abcdefg", "abcdefgh", "abcdefghi", "very_long_custom_tool_name_28" };
    for (size_t i = 0; i < sizeof(customs) / sizeof(customs[0]); i++) {
        pm_tool_def_t d;
        memset(&d, 0, sizeof(d));
        d.name = d.label = d.description = customs[i];
        int id = pm_tool_registry_add(&reg, d);
        PM_ASSERT(id >= 8, "custom tool added");
        size_t l = strlen(customs[i]);
        uint64_t h = pm_fnv1a64(customs[i], l);
        PM_ASSERT(pm_tool_dispatch_asm(&reg.table, h, customs[i], (uint32_t)l) == id, "custom len dispatch exact");
    }

    PM_ASSERT(pm_tool_dispatch_asm(&reg.table, pm_fnv1a64("missing", 7), "missing", 7) == -1, "missing tool returns -1");
    PM_ASSERT(pm_tool_dispatch_asm(&reg.table, pm_fnv1a64("read", 4), "reax", 4) == -1, "same-hash wrong-name returns -1");

    for (size_t i = 0; i <= reg.table.mask; i++) reg.table.slots[i].pad = 0;
    for (int i = 0; i < 8; i++) {
        size_t l = strlen(builtins[i]);
        uint64_t h = pm_fnv1a64(builtins[i], l);
        PM_ASSERT(pm_tool_dispatch_asm(&reg.table, h, builtins[i], (uint32_t)l) == i, "zero-pad fallback exact");
    }

    pm_tool_registry_destroy(&reg);
    return 0;
}

static pm_message_t tui_pty_check_stream(
    const pm_message_t *msgs, size_t cnt, pm_abort_signal_t *sig,
    void (*on_delta)(const char *, size_t, void *), void *dctx, void *ctx)
{
    (void)sig; (void)ctx;
    const char *ut = (cnt > 0 && msgs[cnt - 1].text) ? msgs[cnt - 1].text : "";
    if (strcmp(ut, "hi") != 0) {
        return pm_msg_assistant("BAD_INPUT", PM_STOP_STOP);
    }
    const char *rep = "EXACT_HI_OK";
    if (on_delta) on_delta(rep, strlen(rep), dctx);
    return pm_msg_assistant(rep, PM_STOP_STOP);
}

static void strip_ansi_csi(const char *src, char *dst, size_t cap) {
    size_t j = 0;
    for (size_t i = 0; src[i] && j + 1 < cap; i++) {
        if ((unsigned char)src[i] == 0x1b && src[i + 1] == '[') {
            i += 2;
            while (src[i] && !((src[i] >= '@' && src[i] <= '~'))) i++;
            if (!src[i]) break;
            continue;
        }
        dst[j++] = src[i];
    }
    dst[j] = '\0';
}

static int test_native_commands(void) {
    PM_ASSERT(pm_extension_dispatch("/probe hi") == NULL, "no discovery");
    PM_ASSERT(pm_extension_load(PM_PROBE_LIB) != 0, "reject relative path");
    PM_ASSERT(pm_extension_load("/tmp/probe.js") != 0, "no scripts");
    return 0;
}

static int test_tui_pi_layout_and_pty_ported(void) {
    int master_fd = -1;
    int slave_fd = -1;
    struct winsize ws;
    memset(&ws, 0, sizeof(ws));
    ws.ws_col = 120;
    ws.ws_row = 36;
    PM_ASSERT(openpty(&master_fd, &slave_fd, NULL, NULL, &ws) == 0, "openpty");

    pid_t pid = fork();
    PM_ASSERT(pid >= 0, "fork pty tui");
    if (pid == 0) {
        close(master_fd);
        setsid();
        dup2(slave_fd, 0);
        dup2(slave_fd, 1);
        dup2(slave_fd, 2);
        if (slave_fd > 2) close(slave_fd);
        int rc = pm_tui_run_interactive_cfg("/tmp", false, tui_pty_check_stream, NULL, NULL);
        _exit(rc);
    }
    close(slave_fd);

    char *cap = (char *)calloc(1, 65536);
    size_t clen = 0;
    char load[4128], path[4096];
    PM_ASSERT(realpath(PM_PROBE_LIB, path) != NULL, "fixture path");
    snprintf(load, sizeof(load), "/trust-extension %s\r", path);
    const char *steps[] = {
        NULL,
        load,
        "/probe two words\r",
        "hi\x1b[D\x1b[C\r",
        "\x0f/help\r",
        "/quit\r"
    };
    int wait_ms[] = { 160, 200, 180, 220, 180, 300 };
    for (int s = 0; s < 6; s++) {
        if (steps[s]) {
            ssize_t w = write(master_fd, steps[s], strlen(steps[s]));
            (void)w;
        }
        int elapsed = 0;
        while (elapsed < wait_ms[s]) {
            struct pollfd pfd;
            pfd.fd = master_fd;
            pfd.events = POLLIN;
            pfd.revents = 0;
            int pr = poll(&pfd, 1, 20);
            if (pr > 0 && (pfd.revents & POLLIN)) {
                char tmp[2048];
                ssize_t nr = read(master_fd, tmp, sizeof(tmp));
                if (nr <= 0) break;
                if (clen + (size_t)nr < 65535) {
                    memcpy(cap + clen, tmp, (size_t)nr);
                    clen += (size_t)nr;
                    cap[clen] = '\0';
                }
            }
            elapsed += 20;
        }
    }
    int status = 0;
    waitpid(pid, &status, 0);
    close(master_fd);

    char *plain = (char *)calloc(1, 65536);
    strip_ansi_csi(cap, plain, 65536);

    PM_ASSERT(WIFEXITED(status) && WEXITSTATUS(status) == 0, "tui exits cleanly on /quit");
    PM_ASSERT(strstr(plain, "Pi-ASM") != NULL, "original Pi-ASM wordmark rendered");
    PM_ASSERT(strstr(plain, "ARM64") != NULL, "Pi-ASM subtitle rendered");
    PM_ASSERT(strstr(plain, "v1.4.0") != NULL, "header version rendered");
    PM_ASSERT(strstr(plain, "escape interrupt") != NULL, "header hints rendered");
    PM_ASSERT(strstr(cap, "\xe2\x96\x80") == NULL && strstr(cap, "\xe2\x96\x88") == NULL, "no legacy block glyphs");
    PM_ASSERT(strstr(cap, "228;138;122") == NULL && strstr(cap, "79;142;179") == NULL && strstr(cap, "234;182;93") == NULL, "no legacy emblem palette");
    PM_ASSERT(strstr(plain, "PROBE_OK") != NULL, "native command received arguments");
    PM_ASSERT(strstr(plain, "EXACT_HI_OK") != NULL, "prompt text exact without trailing slash or leaked esc");
    PM_ASSERT(strstr(plain, "BAD_INPUT") == NULL, "no corrupted prompt input");
    PM_ASSERT(strstr(plain, "TRANSCRIPT") == NULL, "no old TRANSCRIPT box chrome");
    PM_ASSERT(strstr(plain, "SUBAGENTS") == NULL, "no permanent SUBAGENTS sidebar");
    PM_ASSERT(strstr(plain, "PROMPT") == NULL, "no old PROMPT box chrome");
    PM_ASSERT(strstr(cap, "PI-ASM") == NULL, "no raw debug header");
    PM_ASSERT(strstr(plain, "/200k (auto)") != NULL, "footer context stats rendered");
    free(plain);
    free(cap);
    return 0;
}

static void write_test_file(const char *path, const char *data) {
    FILE *f = fopen(path, "wb");
    if (f) {
        fwrite(data, 1, strlen(data), f);
        fclose(f);
    }
}

static int test_catalog_grok_opencode_pi_and_model_switch(void) {
    char tmpl[] = "/tmp/pm_cat_home_XXXXXX";
    char *home = mkdtemp(tmpl);
    PM_ASSERT(home != NULL, "mkdtemp sandbox home");

    char pbuf[512];
    snprintf(pbuf, sizeof(pbuf), "%s/.grok", home);
    mkdir(pbuf, 0755);
    snprintf(pbuf, sizeof(pbuf), "%s/.grok/bin", home);
    mkdir(pbuf, 0755);
    snprintf(pbuf, sizeof(pbuf), "%s/.config", home);
    mkdir(pbuf, 0755);
    snprintf(pbuf, sizeof(pbuf), "%s/.config/opencode", home);
    mkdir(pbuf, 0755);
    snprintf(pbuf, sizeof(pbuf), "%s/.cache", home);
    mkdir(pbuf, 0755);
    snprintf(pbuf, sizeof(pbuf), "%s/.cache/opencode", home);
    mkdir(pbuf, 0755);
    snprintf(pbuf, sizeof(pbuf), "%s/.local", home);
    mkdir(pbuf, 0755);
    snprintf(pbuf, sizeof(pbuf), "%s/.local/share", home);
    mkdir(pbuf, 0755);
    snprintf(pbuf, sizeof(pbuf), "%s/.local/share/opencode", home);
    mkdir(pbuf, 0755);
    snprintf(pbuf, sizeof(pbuf), "%s/.pi", home);
    mkdir(pbuf, 0755);
    snprintf(pbuf, sizeof(pbuf), "%s/.pi/agent", home);
    mkdir(pbuf, 0755);

    char cmd_path[512];
    snprintf(cmd_path, sizeof(cmd_path), "%s/.grok/bin/lutheos-tok", home);
    write_test_file(cmd_path, "#!/bin/sh\necho tok-lutheos-test\n");
    chmod(cmd_path, 0755);

    char grok_toml[2048];
    snprintf(grok_toml, sizeof(grok_toml),
        "[models]\n"
        "default = \"deepseek-v4.1-flash\"\n"
        "[model.grok-4.5]\n"
        "hidden = true\n"
        "base_url = \"https://example.invalid/v1\"\n"
        "[model.\"deepseek-v4.1-flash\"]\n"
        "model = \"deepseek-v4.1-flash\"\n"
        "model_provider = \"qwen-intl\"\n"
        "context_window = 1000000\n"
        "[model.\"glm-5.3-flash-zai\"]\n"
        "model = \"GLM-5.3-Flash\"\n"
        "model_provider = \"zai\"\n"
        "context_window = 1048576\n"
        "[model.\"deepseek-v4.1-flash-lutheos\"]\n"
        "model = \"deepseek-v4.1-flash\"\n"
        "base_url = \"https://lutheos.com/v1\"\n"
        "auth_provider = \"lutheos\"\n"
        "context_window = 1000000\n"
        "[auth_provider.lutheos]\n"
        "command = \"%s\"\n"
        "[model_providers.qwen-intl]\n"
        "base_url = \"https://dashscope-intl.aliyuncs.com/compatible-mode/v1\"\n"
        "env_key = \"DASHSCOPE_API_KEY\"\n"
        "api_key = \"toml-dash-test\"\n"
        "[model_providers.zai]\n"
        "base_url = \"https://api.z.ai/api/paas/v4\"\n"
        "env_key = \"ZAI_API_KEY\"\n",
        cmd_path);
    snprintf(pbuf, sizeof(pbuf), "%s/.grok/config.toml", home);
    write_test_file(pbuf, grok_toml);

    snprintf(pbuf, sizeof(pbuf), "%s/.config/opencode/opencode.jsonc", home);
    write_test_file(pbuf,
        "{\n"
        "  // opencode custom gateway\n"
        "  \"model\": \"opencode-go/deepseek-v4.1-flash\",\n"
        "  \"provider\": {\n"
        "    \"lintlabs\": {\n"
        "      \"npm\": \"@ai-sdk/openai-compatible\",\n"
        "      \"options\": { \"baseURL\": \"https://llm.lintware.com/v1\", },\n"
        "      \"models\": {\n"
        "        \"deepseek-v4.1-flash\": { \"name\": \"DeepSeek V4.1 Flash\" },\n"
        "        \"gpt-6-astra\": { \"name\": \"GPT-6 Astra\" },\n"
        "      },\n"
        "    },\n"
        "  },\n"
        "}\n");

    snprintf(pbuf, sizeof(pbuf), "%s/.cache/opencode/models.json", home);
    write_test_file(pbuf,
        "{\"other\":{\"id\":\"other\",\"models\":{}},"
        "\"opencode\":{\"id\":\"opencode\",\"api\":\"https://opencode.ai/inference/openai/v1\",\"models\":{"
        "\"deepseek-v4.1-flash-ultra-fast\":{\"id\":\"deepseek-v4.1-flash-ultra-fast\",\"limit\":{\"context\":1000000,\"output\":384000}},"
        "\"gemini-3-flash\":{\"id\":\"gemini-3-flash\",\"provider\":{\"npm\":\"@ai-sdk/google\"},\"limit\":{\"context\":1000000,\"output\":65536}}"
        "}},"
        "\"opencode-go\":{\"id\":\"opencode-go\",\"api\":\"https://opencode.ai/inference/go/openai/v1\",\"models\":{"
        "\"deepseek-v4.1-flash\":{\"id\":\"deepseek-v4.1-flash\",\"limit\":{\"context\":1000000,\"output\":384000}}"
        "}}}");

    snprintf(pbuf, sizeof(pbuf), "%s/.local/share/opencode/auth.json", home);
    write_test_file(pbuf,
        "{\"opencode\":{\"type\":\"api\",\"key\":\"oc-file-test\"},\"lintlabs\":{\"type\":\"api\",\"key\":\"ll-file-test\"}}");

    snprintf(pbuf, sizeof(pbuf), "%s/.pi/agent/models.json", home);
    write_test_file(pbuf,
        "{\"providers\":{\"gemini-enterprise\":{\"baseUrl\":\"http://127.0.0.1:8791/v1\",\"api\":\"openai-completions\",\"apiKey\":\"ge-local-test\","
        "\"models\":[{\"id\":\"gemini-4-hydrogen\",\"contextWindow\":1000000}]}}}");

    const char *orig_home = getenv("HOME");
    char saved_home[512];
    saved_home[0] = '\0';
    if (orig_home) strncpy(saved_home, orig_home, sizeof(saved_home) - 1);
    saved_home[sizeof(saved_home) - 1] = '\0';

    setenv("HOME", home, 1);
    unsetenv("OPENCODE_API_KEY");
    unsetenv("DASHSCOPE_API_KEY");
    unsetenv("PM_ENV_ONLY");
    pm_catalog_reset_global();

    pm_model_catalog_t cat;
    pm_catalog_init(&cat);
    PM_ASSERT(cat.count >= 12, "catalog loaded builtins + grok + opencode + pi");
    PM_ASSERT(pm_catalog_find(&cat, NULL, "grok-4.5") == NULL, "hidden grok model skipped");
    PM_ASSERT(pm_catalog_find(&cat, "opencode", "gemini-3-flash") == NULL, "google protocol model skipped");

    pm_provider_config_t cfg;
    memset(&cfg, 0, sizeof(cfg));
    cfg.model = "opencode/deepseek-v4.1-flash-ultra-fast";
    PM_ASSERT(pm_catalog_apply_cfg(&cat, &cfg), "apply opencode/deepseek-v4.1-flash-ultra-fast");
    PM_ASSERT(cfg.kind == PM_PROV_OPENAI, "opencode is openai-compatible");
    PM_ASSERT(strcmp(cfg.base_url, "https://opencode.ai/inference/openai/v1") == 0, "opencode endpoint exact");
    PM_ASSERT(strcmp(cfg.model, "deepseek-v4.1-flash-ultra-fast") == 0, "ultra-fast wire model exact");
    PM_ASSERT(strcmp(cfg.provider_name, "opencode") == 0, "provider label exact");
    PM_ASSERT(cfg.context_window == 1000000, "1M context window exact");

    char kbuf[128];
    PM_ASSERT(pm_catalog_resolve_key(&cfg, kbuf, sizeof(kbuf)) > 0, "resolve opencode auth fallback");
    PM_ASSERT(strcmp(kbuf, "oc-file-test") == 0, "opencode auth fallback matches sandbox");
    setenv("OPENCODE_API_KEY", "oc-env-wins", 1);
    PM_ASSERT(pm_catalog_resolve_key(&cfg, kbuf, sizeof(kbuf)) > 0, "resolve opencode env");
    PM_ASSERT(strcmp(kbuf, "oc-env-wins") == 0, "env var takes precedence over auth file");
    unsetenv("OPENCODE_API_KEY");
    setenv("PM_ENV_ONLY", "1", 1);
    PM_ASSERT(pm_catalog_resolve_key(&cfg, kbuf, sizeof(kbuf)) == 0, "PM_ENV_ONLY disables file fallback");
    unsetenv("PM_ENV_ONLY");

    memset(&cfg, 0, sizeof(cfg));
    cfg.provider_name = "grok";
    cfg.model = "glm-5.3-flash-zai";
    PM_ASSERT(pm_catalog_apply_cfg(&cat, &cfg), "apply grok glm-5.3-flash-zai");
    PM_ASSERT(strcmp(cfg.base_url, "https://api.z.ai/api/paas/v4") == 0, "zai /v4 base_url exact");
    PM_ASSERT(strcmp(cfg.model, "GLM-5.3-Flash") == 0, "zai wire model exact");
    PM_ASSERT(strcmp(cfg.api_key_env, "ZAI_API_KEY") == 0, "zai env_key inherited from model_providers");

    memset(&cfg, 0, sizeof(cfg));
    cfg.provider_name = "grok";
    cfg.model = "deepseek-v4.1-flash";
    PM_ASSERT(pm_catalog_apply_cfg(&cat, &cfg), "apply grok deepseek-v4.1-flash");
    PM_ASSERT(strcmp(cfg.base_url, "https://dashscope-intl.aliyuncs.com/compatible-mode/v1") == 0, "grok qwen-intl url");
    PM_ASSERT(pm_catalog_resolve_key(&cfg, kbuf, sizeof(kbuf)) > 0 && strcmp(kbuf, "toml-dash-test") == 0, "grok toml fallback");

    memset(&cfg, 0, sizeof(cfg));
    cfg.model = "deepseek-v4.1-flash-lutheos";
    PM_ASSERT(pm_catalog_apply_cfg(&cat, &cfg), "apply lutheos auth_provider model");
    PM_ASSERT(cfg.auth_src == PM_AUTH_GROK_CMD, "lutheos uses auth_cmd");
    PM_ASSERT(pm_catalog_resolve_key(&cfg, kbuf, sizeof(kbuf)) > 0 && strcmp(kbuf, "tok-lutheos-test") == 0, "auth_provider command resolved token");

    memset(&cfg, 0, sizeof(cfg));
    cfg.model = "lintlabs/deepseek-v4.1-flash";
    PM_ASSERT(pm_catalog_apply_cfg(&cat, &cfg), "apply opencode jsonc lintlabs");
    PM_ASSERT(strcmp(cfg.base_url, "https://llm.lintware.com/v1") == 0, "lintlabs baseURL exact");
    PM_ASSERT(pm_catalog_resolve_key(&cfg, kbuf, sizeof(kbuf)) > 0 && strcmp(kbuf, "ll-file-test") == 0, "lintlabs opencode auth");

    memset(&cfg, 0, sizeof(cfg));
    cfg.model = "gemini-4-hydrogen";
    PM_ASSERT(pm_catalog_apply_cfg(&cat, &cfg), "apply pi models.json gemini-4-hydrogen");
    PM_ASSERT(strcmp(cfg.base_url, "http://127.0.0.1:8791/v1") == 0, "pi models url exact");
    PM_ASSERT(pm_catalog_resolve_key(&cfg, kbuf, sizeof(kbuf)) > 0 && strcmp(kbuf, "ge-local-test") == 0, "pi models apiKey fallback");

    pm_catalog_free(&cat);

    int master_fd = -1;
    int slave_fd = -1;
    struct winsize ws;
    memset(&ws, 0, sizeof(ws));
    ws.ws_col = 120;
    ws.ws_row = 36;
    PM_ASSERT(openpty(&master_fd, &slave_fd, NULL, NULL, &ws) == 0, "openpty picker");

    pid_t pid = fork();
    PM_ASSERT(pid >= 0, "fork picker");
    if (pid == 0) {
        close(master_fd);
        setsid();
        dup2(slave_fd, 0);
        dup2(slave_fd, 1);
        dup2(slave_fd, 2);
        if (slave_fd > 2) close(slave_fd);
        int rc = pm_tui_run_interactive_cfg("/tmp", false, tui_pty_check_stream, NULL, NULL);
        _exit(rc);
    }
    close(slave_fd);

    char *cap = (char *)calloc(1, 131072);
    size_t clen = 0;
    const char *steps[5] = {
        NULL,
        "/model\r",
        "ultra-fast\r\x0c",
        "/model glm-5.3-flash-zai\r\x0c",
        "/quit\r"
    };
    int wait_ms[5] = { 160, 200, 240, 240, 260 };
    for (int s = 0; s < 5; s++) {
        if (steps[s]) {
            ssize_t w = write(master_fd, steps[s], strlen(steps[s]));
            (void)w;
        }
        int elapsed = 0;
        while (elapsed < wait_ms[s]) {
            struct pollfd pfd;
            pfd.fd = master_fd;
            pfd.events = POLLIN;
            pfd.revents = 0;
            int pr = poll(&pfd, 1, 20);
            if (pr > 0 && (pfd.revents & POLLIN)) {
                char tmp[2048];
                ssize_t nr = read(master_fd, tmp, sizeof(tmp));
                if (nr <= 0) break;
                if (clen + (size_t)nr < 131071) {
                    memcpy(cap + clen, tmp, (size_t)nr);
                    clen += (size_t)nr;
                    cap[clen] = '\0';
                }
            }
            elapsed += 20;
        }
    }
    int status = 0;
    waitpid(pid, &status, 0);
    close(master_fd);

    PM_ASSERT(WIFEXITED(status) && WEXITSTATUS(status) == 0, "picker tui exits 0");
    PM_ASSERT(strstr(cap, "Select Model") != NULL, "interactive /model picker opened");
    PM_ASSERT(strstr(cap, "Switched to opencode/deepseek-v4.1-flash-ultra-fast") != NULL, "ultra-fast selected in /model picker");
    PM_ASSERT(strstr(cap, "(opencode) deepseek-v4.1-flash-ultra-fast") != NULL, "footer shows opencode ultra-fast");
    PM_ASSERT(strstr(cap, "/1.0M (auto)") != NULL, "footer updated to 1.0M context window");
    PM_ASSERT(strstr(cap, "(zai) GLM-5.3-Flash") != NULL, "direct /model glm-5.3-flash-zai switched");
    free(cap);

    if (saved_home[0]) setenv("HOME", saved_home, 1);
    else unsetenv("HOME");
    pm_catalog_reset_global();

    char rmcmd[600];
    snprintf(rmcmd, sizeof(rmcmd), "rm -rf '%s'", home);
    int rrc = system(rmcmd);
    (void)rrc;
    return 0;
}

typedef struct {
    char provider[32];
    pm_auth_cred_t cred;
    int rc;
} auth_lock_writer_t;

static void *auth_lock_writer_fn(void *arg) {
    auth_lock_writer_t *w = (auth_lock_writer_t *)arg;
    w->rc = pm_auth_write(w->provider, &w->cred);
    return NULL;
}

static int test_auth_storage_lock_and_resolution(void) {
    char tmpl[] = "/tmp/pm_auth_home_XXXXXX";
    char *home = mkdtemp(tmpl);
    PM_ASSERT(home != NULL, "mkdtemp auth home");

    const char *orig_home = getenv("HOME");
    const char *orig_dir = getenv("PI_CODING_AGENT_DIR");
    char saved_home[512], saved_dir[512];
    saved_home[0] = '\0';
    saved_dir[0] = '\0';
    if (orig_home) strncpy(saved_home, orig_home, sizeof(saved_home) - 1);
    if (orig_dir) strncpy(saved_dir, orig_dir, sizeof(saved_dir) - 1);
    saved_home[sizeof(saved_home) - 1] = '\0';
    saved_dir[sizeof(saved_dir) - 1] = '\0';

    setenv("HOME", home, 1);
    unsetenv("PI_CODING_AGENT_DIR");
    unsetenv("PM_ENV_ONLY");
    pm_auth_reset_cmd_cache();

    PM_ASSERT(pm_auth_provider_count() == 43, "43 Pi 1.4.0 providers registered");
    pm_provider_meta_t meta;
    PM_ASSERT(pm_auth_provider_find("anthropic", &meta) >= 0 && strcmp(meta.display_name, "Anthropic") == 0, "find anthropic");
    PM_ASSERT(pm_auth_provider_find("DeepSeek", &meta) >= 0 && strcmp(meta.id, "deepseek") == 0, "find by display name");

    char apath[512], adir[512];
    PM_ASSERT(pm_auth_path(apath, sizeof(apath)) > 0, "default auth path");
    PM_ASSERT(strstr(apath, "/.pi/agent/auth.json") != NULL, "default path ends with .pi/agent/auth.json");

    setenv("PI_CODING_AGENT_DIR", "~/custom_pi_dir", 1);
    PM_ASSERT(pm_auth_agent_dir(adir, sizeof(adir)) > 0, "tilde agent dir");
    char expected_dir[512];
    snprintf(expected_dir, sizeof(expected_dir), "%s/custom_pi_dir", home);
    PM_ASSERT(strcmp(adir, expected_dir) == 0, "PI_CODING_AGENT_DIR tilde expansion exact");

    PM_ASSERT(pm_auth_path(apath, sizeof(apath)) > 0, "custom auth path");
    pm_auth_cred_t c;
    memset(&c, 0, sizeof(c));
    c.type = PM_AUTH_CRED_API_KEY;
    snprintf(c.key, sizeof(c.key), "%s", "sk-test-deepseek-001");
    PM_ASSERT(pm_auth_write("deepseek", &c) == 0, "write deepseek cred");

    struct stat st_dir, st_file;
    PM_ASSERT(stat(adir, &st_dir) == 0 && (st_dir.st_mode & 0777) == 0700, "agent dir mode 0700");
    PM_ASSERT(stat(apath, &st_file) == 0 && (st_file.st_mode & 0777) == 0600, "auth.json mode 0600");

    write_test_file(apath,
        "{\n"
        "  \"custom-unknown\": {\"type\": \"api_key\", \"key\": \"keep-me\", \"customField\": 42, \"nested\": {\"x\": true}},\n"
        "  \"deepseek\": {\"type\": \"api_key\", \"key\": \"sk-old\"}\n"
        "}\n");
    chmod(apath, 0600);
    PM_ASSERT(pm_auth_write("deepseek", &c) == 0, "overwrite deepseek keeping unknown");

    FILE *rf = fopen(apath, "rb");
    PM_ASSERT(rf != NULL, "reopen auth.json");
    char fbuf[4096];
    size_t fn = fread(fbuf, 1, sizeof(fbuf) - 1, rf);
    fbuf[fn] = '\0';
    fclose(rf);
    PM_ASSERT(strstr(fbuf, "\"custom-unknown\"") != NULL, "unknown entry preserved");
    PM_ASSERT(strstr(fbuf, "\"customField\":42") != NULL, "unknown nested field preserved");
    PM_ASSERT(strstr(fbuf, "\"sk-test-deepseek-001\"") != NULL, "updated key written");

    pm_auth_cred_t rd;
    PM_ASSERT(pm_auth_read("deepseek", &rd) == 1 && rd.type == PM_AUTH_CRED_API_KEY && strcmp(rd.key, "sk-test-deepseek-001") == 0, "read back deepseek");

    pm_auth_cred_t oc;
    memset(&oc, 0, sizeof(oc));
    oc.type = PM_AUTH_CRED_OAUTH;
    snprintf(oc.key, sizeof(oc.key), "%s", "acc_tok_123");
    snprintf(oc.refresh, sizeof(oc.refresh), "%s", "ref_tok_456");
    oc.expires = 1800000000000LL;
    snprintf(oc.extra_id, sizeof(oc.extra_id), "%s", "cid_789");
    snprintf(oc.extra_scope, sizeof(oc.extra_scope), "%s", "openid offline_access");
    PM_ASSERT(pm_auth_write("openai", &oc) == 0, "write oauth cred");
    PM_ASSERT(pm_auth_read("openai", &rd) == 1 && rd.type == PM_AUTH_CRED_OAUTH && strcmp(rd.key, "acc_tok_123") == 0 && strcmp(rd.refresh, "ref_tok_456") == 0 && rd.expires == 1800000000000LL && strcmp(rd.extra_id, "cid_789") == 0, "read back oauth cred");

    char ids[16][48];
    uint8_t types[16];
    size_t lcnt = pm_auth_list(ids, types, 16);
    PM_ASSERT(lcnt == 3, "auth_list returns 3 entries");

    char lock_path[560];
    PM_ASSERT(pm_auth_lock(apath, lock_path, sizeof(lock_path), 2000) == 0, "acquire auth lock");
    auth_lock_writer_t lw;
    memset(&lw, 0, sizeof(lw));
    snprintf(lw.provider, sizeof(lw.provider), "%s", "groq");
    lw.cred.type = PM_AUTH_CRED_API_KEY;
    snprintf(lw.cred.key, sizeof(lw.cred.key), "%s", "gsk_locked_ok");
    lw.rc = -99;
    pthread_t lth;
    pthread_create(&lth, NULL, auth_lock_writer_fn, &lw);
    usleep(80000);
    PM_ASSERT(lw.rc == -99, "writer waits while lock is held");
    pm_auth_unlock(lock_path);
    pthread_join(lth, NULL);
    PM_ASSERT(lw.rc == 0, "writer succeeds after unlock");
    PM_ASSERT(pm_auth_read("groq", &rd) == 1 && strcmp(rd.key, "gsk_locked_ok") == 0, "locked write persisted");

    PM_ASSERT(mkdir(lock_path, 0700) == 0, "create stale lock dir");
    struct timeval tv[2];
    gettimeofday(&tv[0], NULL);
    tv[0].tv_sec -= 60;
    tv[1] = tv[0];
    utimes(lock_path, tv);
    PM_ASSERT(pm_auth_delete("groq") == 1, "stale lock reclaimed and groq deleted");
    PM_ASSERT(pm_auth_read("groq", &rd) == 0, "groq gone after delete");

    pm_auth_cred_t evc;
    memset(&evc, 0, sizeof(evc));
    evc.type = PM_AUTH_CRED_API_KEY;
    snprintf(evc.key, sizeof(evc.key), "%s", "${MY_SUB_TOK}-$EXTRA_TOK-$$-$!");
    evc.env_count = 1;
    snprintf(evc.env[0].name, sizeof(evc.env[0].name), "%s", "MY_SUB_TOK");
    snprintf(evc.env[0].value, sizeof(evc.env[0].value), "%s", "from_cred_env");
    setenv("MY_SUB_TOK", "from_proc_env", 1);
    setenv("EXTRA_TOK", "proc2", 1);
    char rbuf[256];
    PM_ASSERT(pm_auth_resolve_value(evc.key, &evc, rbuf, sizeof(rbuf)) > 0, "resolve template");
    PM_ASSERT(strcmp(rbuf, "from_cred_env-proc2-$-!") == 0, "cred env overrides proc env + escapes work");

    char cnt_file[512];
    snprintf(cnt_file, sizeof(cnt_file), "%s/cmd_runs", home);
    char bang_cmd[600];
    snprintf(bang_cmd, sizeof(bang_cmd), "!sh -c 'echo x >> \"%s\"; echo bang_secret_77'", cnt_file);
    PM_ASSERT(pm_auth_resolve_value(bang_cmd, NULL, rbuf, sizeof(rbuf)) > 0 && strcmp(rbuf, "bang_secret_77") == 0, "!command resolves stdout");
    PM_ASSERT(pm_auth_resolve_value(bang_cmd, NULL, rbuf, sizeof(rbuf)) > 0 && strcmp(rbuf, "bang_secret_77") == 0, "!command cached");
    FILE *cf = fopen(cnt_file, "rb");
    PM_ASSERT(cf != NULL, "cnt file exists");
    char cbuf[64];
    size_t cn = fread(cbuf, 1, sizeof(cbuf) - 1, cf);
    fclose(cf);
    PM_ASSERT(cn == 2, "!command executed once and cached");
    PM_ASSERT(pm_auth_resolve_value("!exit 1", NULL, rbuf, sizeof(rbuf)) == 0, "failing !command returns 0");

    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_OPENAI;
    pcfg.provider_name = "deepseek";
    pcfg.api_key_env = "DEEPSEEK_API_KEY";
    setenv("DEEPSEEK_API_KEY", "env-should-lose", 1);
    PM_ASSERT(pm_catalog_resolve_key(&pcfg, rbuf, sizeof(rbuf)) > 0 && strcmp(rbuf, "sk-test-deepseek-001") == 0, "auth.json wins over ambient env");
    pcfg.auth_flags = PM_AFLAG_CLI_ENV;
    PM_ASSERT(pm_catalog_resolve_key(&pcfg, rbuf, sizeof(rbuf)) > 0 && strcmp(rbuf, "env-should-lose") == 0, "explicit CLI flag wins over auth.json");
    pcfg.auth_flags = 0;

    pm_auth_cred_t badcmd;
    memset(&badcmd, 0, sizeof(badcmd));
    badcmd.type = PM_AUTH_CRED_API_KEY;
    snprintf(badcmd.key, sizeof(badcmd.key), "%s", "!exit 2");
    PM_ASSERT(pm_auth_write("deepseek", &badcmd) == 0, "store failing bang cmd");
    PM_ASSERT(pm_catalog_resolve_key(&pcfg, rbuf, sizeof(rbuf)) == 0, "stored cred owns provider (no silent env fallback)");
    unsetenv("DEEPSEEK_API_KEY");
    unsetenv("MY_SUB_TOK");
    unsetenv("EXTRA_TOK");

    pm_auth_zero_cred(&oc);
    PM_ASSERT(oc.key[0] == '\0' && oc.refresh[0] == '\0' && oc.type == 0, "zero_cred clears all secrets");

    const char *broken = "{not valid json";
    write_test_file(apath, broken);
    PM_ASSERT(pm_auth_read("deepseek", &rd) == -2, "broken auth.json read returns -2");
    PM_ASSERT(pm_auth_write("deepseek", &c) == -2, "broken auth.json write returns -2");
    PM_ASSERT(pm_auth_delete("deepseek") == -2, "broken auth.json delete returns -2");
    rf = fopen(apath, "rb");
    PM_ASSERT(rf != NULL, "broken auth.json still present");
    fn = fread(fbuf, 1, sizeof(fbuf) - 1, rf);
    fbuf[fn] = '\0';
    fclose(rf);
    PM_ASSERT(strcmp(fbuf, broken) == 0, "broken auth.json never overwritten");

    if (saved_home[0]) setenv("HOME", saved_home, 1);
    else unsetenv("HOME");
    if (saved_dir[0]) setenv("PI_CODING_AGENT_DIR", saved_dir, 1);
    else unsetenv("PI_CODING_AGENT_DIR");
    pm_auth_reset_cmd_cache();
    pm_catalog_reset_global();
    rm_rf_dir(home);
    return 0;
}

static int test_tui_login_logout_masked_and_loopback(void) {
    char tmpl[] = "/tmp/pm_login_home_XXXXXX";
    char *home = mkdtemp(tmpl);
    PM_ASSERT(home != NULL, "mkdtemp login home");

    const char *orig_home = getenv("HOME");
    const char *orig_dir = getenv("PI_CODING_AGENT_DIR");
    char saved_home[512], saved_dir[512];
    saved_home[0] = '\0';
    saved_dir[0] = '\0';
    if (orig_home) strncpy(saved_home, orig_home, sizeof(saved_home) - 1);
    if (orig_dir) strncpy(saved_dir, orig_dir, sizeof(saved_dir) - 1);
    saved_home[sizeof(saved_home) - 1] = '\0';
    saved_dir[sizeof(saved_dir) - 1] = '\0';

    setenv("HOME", home, 1);
    unsetenv("PI_CODING_AGENT_DIR");
    unsetenv("DEEPSEEK_API_KEY");
    unsetenv("CLOUDFLARE_API_KEY");
    unsetenv("PM_ENV_ONLY");
    pm_catalog_reset_global();

    int master_fd = -1, slave_fd = -1;
    struct winsize ws;
    memset(&ws, 0, sizeof(ws));
    ws.ws_col = 120;
    ws.ws_row = 36;
    PM_ASSERT(openpty(&master_fd, &slave_fd, NULL, NULL, &ws) == 0, "openpty login");

    pid_t pid = fork();
    PM_ASSERT(pid >= 0, "fork login pty");
    if (pid == 0) {
        close(master_fd);
        setsid();
        dup2(slave_fd, 0);
        dup2(slave_fd, 1);
        dup2(slave_fd, 2);
        if (slave_fd > 2) close(slave_fd);
        int rc = pm_tui_run_interactive_cfg("/tmp", false, tui_pty_check_stream, NULL, NULL);
        _exit(rc);
    }
    close(slave_fd);

    char *cap = (char *)calloc(1, 262144);
    size_t clen = 0;
    const char *steps[13] = {
        NULL,
        "/help\r\x0c",
        "/boguscmd\r\x0c",
        "/login typesafe\r\x0c",
        "/login github-copilot\rCOPILOT_MASKED_TOK_55\r\x0c",
        "/login openai\r\x0c",
        "\x1b[B\rOAI_MASKED_KEY_44\r\x0c",
        "/login\r",
        "deepseek\r",
        "SUPER_SECRET_MASKED_KEY_9911",
        "\r\x0c",
        "/login deepseek\rCANCEL_SECRET_77\x1b",
        "\x0c/login cloudflare-workers-ai\rCF_MASKED_KEY_88\rcf_acct_42\r\x0c/quit\r"
    };
    int wait_ms[13] = { 200, 180, 180, 180, 220, 200, 220, 200, 200, 180, 180, 260, 360 };
    for (int s = 0; s < 13; s++) {
        if (steps[s]) {
            ssize_t w = write(master_fd, steps[s], strlen(steps[s]));
            (void)w;
        }
        int elapsed = 0;
        while (elapsed < wait_ms[s]) {
            struct pollfd pfd;
            pfd.fd = master_fd;
            pfd.events = POLLIN;
            pfd.revents = 0;
            int pr = poll(&pfd, 1, 20);
            if (pr > 0 && (pfd.revents & POLLIN)) {
                char tmp[2048];
                ssize_t nr = read(master_fd, tmp, sizeof(tmp));
                if (nr <= 0) break;
                if (clen + (size_t)nr < 262143) {
                    memcpy(cap + clen, tmp, (size_t)nr);
                    clen += (size_t)nr;
                    cap[clen] = '\0';
                }
            }
            elapsed += 20;
        }
    }
    int status = 0;
    waitpid(pid, &status, 0);
    close(master_fd);

    char *plain = (char *)calloc(1, 262144);
    strip_ansi_csi(cap, plain, 262144);

    PM_ASSERT(WIFEXITED(status) && WEXITSTATUS(status) == 0, "login pty exits 0");
    PM_ASSERT(strstr(plain, "/login") != NULL && strstr(plain, "/logout") != NULL, "/help and unknown cmd name /login and /logout");
    PM_ASSERT(strstr(plain, "Select Provider to Login") != NULL, "/login picker opened");
    PM_ASSERT(strstr(plain, "Sign in with account (OAuth)") != NULL, "openai offers OAuth method");
    PM_ASSERT(strstr(plain, "classifier-only") != NULL, "typesafe refused plainly");
    PM_ASSERT(strstr(plain, "Saved credentials for GitHub Copilot") != NULL, "github-copilot pasted token saved");
    PM_ASSERT(strstr(plain, "Saved credentials for OpenAI") != NULL, "openai api key saved via method picker");
    PM_ASSERT(strstr(plain, "Saved credentials for DeepSeek") != NULL, "deepseek saved notice");
    PM_ASSERT(strstr(plain, "Login cancelled.") != NULL, "escape cancels login");
    PM_ASSERT(strstr(plain, "Saved credentials for Cloudflare Workers AI") != NULL, "cloudflare workers saved");
    PM_ASSERT(strstr(cap, "COPILOT_MASKED_TOK_55") == NULL && strstr(plain, "COPILOT_MASKED_TOK_55") == NULL, "copilot token NEVER in terminal output");
    PM_ASSERT(strstr(cap, "OAI_MASKED_KEY_44") == NULL && strstr(plain, "OAI_MASKED_KEY_44") == NULL, "openai key NEVER in terminal output");
    PM_ASSERT(strstr(cap, "SUPER_SECRET_MASKED_KEY_9911") == NULL && strstr(plain, "SUPER_SECRET_MASKED_KEY_9911") == NULL, "deepseek secret NEVER in terminal output");
    PM_ASSERT(strstr(cap, "CANCEL_SECRET_77") == NULL && strstr(plain, "CANCEL_SECRET_77") == NULL, "cancelled secret NEVER in terminal output");
    PM_ASSERT(strstr(cap, "CF_MASKED_KEY_88") == NULL && strstr(plain, "CF_MASKED_KEY_88") == NULL, "cloudflare secret NEVER in terminal output");
    PM_ASSERT(strstr(plain, "****") != NULL, "masked asterisks rendered");
    free(plain);
    free(cap);

    pm_auth_cred_t *rdp = (pm_auth_cred_t *)calloc(1, sizeof(*rdp));
    PM_ASSERT(rdp != NULL, "alloc rd");
    PM_ASSERT(pm_auth_read("deepseek", rdp) == 1 && strcmp(rdp->key, "SUPER_SECRET_MASKED_KEY_9911") == 0, "deepseek saved to auth.json");
    PM_ASSERT(pm_auth_read("cloudflare-workers-ai", rdp) == 1 && strcmp(rdp->key, "CF_MASKED_KEY_88") == 0 && rdp->env_count == 1 && strcmp(rdp->env[0].value, "cf_acct_42") == 0, "cloudflare key+account saved");
    PM_ASSERT(pm_auth_read("github-copilot", rdp) == 1 && strcmp(rdp->key, "COPILOT_MASKED_TOK_55") == 0, "github-copilot pasted token saved");
    PM_ASSERT(pm_auth_read("openai", rdp) == 1 && strcmp(rdp->key, "OAI_MASKED_KEY_44") == 0, "openai api key saved");
    PM_ASSERT(pm_auth_read("typesafe", rdp) == 0, "typesafe not saved");

    pm_catalog_reset_global();
    pm_model_catalog_t *gcat = pm_catalog_global();
    const pm_model_entry_t *cf_m = pm_catalog_find(gcat, "cloudflare-workers-ai", NULL);
    PM_ASSERT(cf_m != NULL && strstr(cf_m->base_url, "/accounts/cf_acct_42/ai/v1") != NULL, "cloudflare catalog url expanded from auth.json env");

    char auth_path[512];
    PM_ASSERT(pm_auth_path(auth_path, sizeof(auth_path)) > 0, "resolve auth.json path before logout");
    FILE *af = fopen(auth_path, "rb");
    PM_ASSERT(af != NULL, "open auth.json before logout");
    char *saved_auth_json = (char *)calloc(1, 65536);
    PM_ASSERT(saved_auth_json != NULL, "alloc saved_auth_json");
    size_t saved_auth_len = fread(saved_auth_json, 1, 65535, af);
    fclose(af);
    PM_ASSERT(saved_auth_len > 0, "read auth.json before logout");

    PM_ASSERT(openpty(&master_fd, &slave_fd, NULL, NULL, &ws) == 0, "openpty logout");
    pid = fork();
    PM_ASSERT(pid >= 0, "fork logout pty");
    if (pid == 0) {
        close(master_fd);
        setsid();
        dup2(slave_fd, 0);
        dup2(slave_fd, 1);
        dup2(slave_fd, 2);
        if (slave_fd > 2) close(slave_fd);
        int rc = pm_tui_run_interactive_cfg("/tmp", false, tui_pty_check_stream, NULL, NULL);
        _exit(rc);
    }
    close(slave_fd);
    cap = (char *)calloc(1, 65536);
    clen = 0;
    const char *lsteps[4] = { NULL, "/logout\r", "deepseek\r", "/quit\r" };
    int lwait[4] = { 160, 180, 200, 240 };
    for (int s = 0; s < 4; s++) {
        if (lsteps[s]) {
            ssize_t w = write(master_fd, lsteps[s], strlen(lsteps[s]));
            (void)w;
        }
        int elapsed = 0;
        while (elapsed < lwait[s]) {
            struct pollfd pfd;
            pfd.fd = master_fd;
            pfd.events = POLLIN;
            pfd.revents = 0;
            int pr = poll(&pfd, 1, 20);
            if (pr > 0 && (pfd.revents & POLLIN)) {
                char tmp[2048];
                ssize_t nr = read(master_fd, tmp, sizeof(tmp));
                if (nr <= 0) break;
                if (clen + (size_t)nr < 65535) {
                    memcpy(cap + clen, tmp, (size_t)nr);
                    clen += (size_t)nr;
                    cap[clen] = '\0';
                }
            }
            elapsed += 20;
        }
    }
    waitpid(pid, &status, 0);
    close(master_fd);
    PM_ASSERT(WIFEXITED(status) && WEXITSTATUS(status) == 0, "logout pty exits 0");
    PM_ASSERT(strstr(cap, "Select Provider to Logout") != NULL, "/logout picker opened");
    PM_ASSERT(strstr(cap, "Removed stored credentials for deepseek") != NULL, "deepseek removed via /logout");
    free(cap);

    PM_ASSERT(pm_auth_read("deepseek", rdp) == 0, "deepseek gone from auth.json after /logout");
    PM_ASSERT(pm_auth_read("cloudflare-workers-ai", rdp) == 1, "other logins kept after /logout");

    af = fopen(auth_path, "wb");
    PM_ASSERT(af != NULL && fwrite(saved_auth_json, 1, saved_auth_len, af) == saved_auth_len, "restore pre-logout auth.json for loopback");
    fclose(af);
    chmod(auth_path, 0600);
    free(saved_auth_json);

    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/cf.txt", home);
    write_file_raw(fpath, "AUTH_JSON_LOOPBACK_OK\n", 22);
    loopback_srv_t srv;
    PM_ASSERT(start_loopback_srv(&srv, 1, fpath) == 0, "start auth loopback");
    atomic_store(&srv.hold_abort, false);
    pthread_t sth;
    pthread_create(&sth, NULL, loopback_srv_thread, &srv);

    pm_auth_cred_t cfaig;
    memset(&cfaig, 0, sizeof(cfaig));
    cfaig.type = PM_AUTH_CRED_API_KEY;
    snprintf(cfaig.key, sizeof(cfaig.key), "%s", "cfaig_tok_loopback");
    PM_ASSERT(pm_auth_write("cloudflare-ai-gateway", &cfaig) == 0, "write cfaig");

    char url[160];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1/acct/gw/compat", srv.port);
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_OPENAI;
    pcfg.provider_name = "cloudflare-ai-gateway";
    pcfg.base_url = url;
    pcfg.model = "workers-ai/@cf/moonshotai/kimi-k2.6";
    pcfg.auth_flags = PM_AFLAG_CF_AIG;
    pm_message_t um = pm_msg_user("hello");
    pm_message_t r1 = pm_provider_stream(&um, 1, NULL, NULL, NULL, &pcfg);
    pm_msg_free(&r1);

    snprintf(url, sizeof(url), "http://127.0.0.1:%d", srv.port);
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_OPENAI;
    pcfg.provider_name = "deepseek";
    pcfg.base_url = url;
    pcfg.model = "deepseek-v4-pro";
    pm_message_t r2 = pm_provider_stream(&um, 1, NULL, NULL, NULL, &pcfg);
    pm_msg_free(&r2);
    pm_message_t r3 = pm_provider_stream(&um, 1, NULL, NULL, NULL, &pcfg);
    pm_msg_free(&r3);
    pm_msg_free(&um);
    pthread_join(sth, NULL);
    close(srv.listen_fd);

    PM_ASSERT(strcmp(srv.req_paths[0], "/v1/acct/gw/compat/chat/completions") == 0, "cloudflare compat path without extra /v1");
    PM_ASSERT(strcasestr(srv.req_headers[0], "cf-aig-authorization: Bearer cfaig_tok_loopback") != NULL, "cf-aig-authorization header sent");
    PM_ASSERT(strcmp(srv.req_paths[1], "/v1/chat/completions") == 0, "deepseek path /v1/chat/completions");
    PM_ASSERT(strcasestr(srv.req_headers[1], "Authorization: Bearer SUPER_SECRET_MASKED_KEY_9911") != NULL, "deepseek auth.json key sent over loopback");
    pm_auth_zero_cred(rdp);
    free(rdp);

    if (saved_home[0]) setenv("HOME", saved_home, 1);
    else unsetenv("HOME");
    if (saved_dir[0]) setenv("PI_CODING_AGENT_DIR", saved_dir, 1);
    else unsetenv("PI_CODING_AGENT_DIR");
    pm_catalog_reset_global();
    rm_rf_dir(home);
    return 0;
}

typedef struct {
    int listen_fd;
    int port;
    int proto;
    int max_reqs;
    int req_count;
    char file_path[256];
    char req_paths[4][256];
    char req_headers[4][2048];
    char req_bodies[4][8192];
} proto_srv_t;

static void append_aws_ev(pm_buf_t *b, const char *ev_type, const char *payload) {
    size_t elen = strlen(ev_type);
    size_t plen = strlen(payload);
    size_t hlen = 1 + 11 + 1 + 2 + elen;
    uint32_t total = (uint32_t)(12 + hlen + plen + 4);
    size_t start = b->len;
    uint8_t hdr[12];
    hdr[0] = (uint8_t)(total >> 24); hdr[1] = (uint8_t)(total >> 16);
    hdr[2] = (uint8_t)(total >> 8);  hdr[3] = (uint8_t)total;
    hdr[4] = (uint8_t)(hlen >> 24);  hdr[5] = (uint8_t)(hlen >> 16);
    hdr[6] = (uint8_t)(hlen >> 8);   hdr[7] = (uint8_t)hlen;
    uint32_t pcrc = (uint32_t)crc32(0L, hdr, 8);
    hdr[8] = (uint8_t)(pcrc >> 24);  hdr[9] = (uint8_t)(pcrc >> 16);
    hdr[10] = (uint8_t)(pcrc >> 8);  hdr[11] = (uint8_t)pcrc;
    pm_buf_append(b, (const char *)hdr, 12);
    pm_buf_append_char(b, 11);
    pm_buf_append(b, ":event-type", 11);
    pm_buf_append_char(b, 7);
    pm_buf_append_char(b, (char)(elen >> 8));
    pm_buf_append_char(b, (char)elen);
    pm_buf_append(b, ev_type, elen);
    pm_buf_append(b, payload, plen);
    uint32_t mcrc = (uint32_t)crc32(0L, (const unsigned char *)b->data + start, (uInt)(b->len - start));
    uint8_t crc[4] = { (uint8_t)(mcrc >> 24), (uint8_t)(mcrc >> 16), (uint8_t)(mcrc >> 8), (uint8_t)mcrc };
    pm_buf_append(b, (const char *)crc, 4);
}

static void *proto_srv_thread(void *arg) {
    proto_srv_t *s = (proto_srv_t *)arg;
    for (int r = 0; r < s->max_reqs; r++) {
        int cfd = accept(s->listen_fd, NULL, NULL);
        if (cfd < 0) break;
        char req[16384];
        size_t len = 0;
        size_t header_end = 0;
        size_t content_len = 0;
        while (len < sizeof(req) - 1) {
            ssize_t n = read(cfd, req + len, sizeof(req) - 1 - len);
            if (n <= 0) break;
            len += (size_t)n;
            req[len] = '\0';
            if (!header_end) {
                char *sep = strstr(req, "\r\n\r\n");
                if (sep) {
                    header_end = (size_t)(sep - req) + 4;
                    char *cl = strcasestr(req, "Content-Length:");
                    if (cl && cl < sep) content_len = (size_t)atol(cl + 15);
                }
            }
            if (header_end && len >= header_end + content_len) break;
        }
        if (r < 4) {
            char *sp1 = strchr(req, ' ');
            char *sp2 = sp1 ? strchr(sp1 + 1, ' ') : NULL;
            if (sp1 && sp2 && (size_t)(sp2 - sp1 - 1) < sizeof(s->req_paths[r])) {
                memcpy(s->req_paths[r], sp1 + 1, (size_t)(sp2 - sp1 - 1));
                s->req_paths[r][sp2 - sp1 - 1] = '\0';
            }
            size_t hcp = header_end < sizeof(s->req_headers[r]) - 1 ? header_end : sizeof(s->req_headers[r]) - 1;
            memcpy(s->req_headers[r], req, hcp);
            s->req_headers[r][hcp] = '\0';
            if (header_end && len > header_end) {
                size_t bcp = len - header_end;
                if (bcp >= sizeof(s->req_bodies[r])) bcp = sizeof(s->req_bodies[r]) - 1;
                memcpy(s->req_bodies[r], req + header_end, bcp);
                s->req_bodies[r][bcp] = '\0';
            }
            s->req_count = r + 1;
        }
        char resp[8192];
        if (s->proto == 3) {
            if (r == 0) {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "data: {\"type\":\"response.output_text.delta\",\"delta\":\"Resp \"}\n\n"
                    "data: {\"type\":\"response.output_item.added\",\"output_index\":1,\"item\":{\"type\":\"function_call\",\"call_id\":\"call_r1\",\"name\":\"read\"}}\n\n"
                    "data: {\"type\":\"response.function_call_arguments.delta\",\"output_index\":1,\"delta\":\"{\\\"path\\\":\\\"%s\\\"}\"}\n\n"
                    "data: {\"type\":\"response.output_item.done\",\"output_index\":1,\"item\":{\"type\":\"function_call\",\"call_id\":\"call_r1\",\"name\":\"read\",\"arguments\":\"{\\\"path\\\":\\\"%s\\\"}\"}}\n\n"
                    "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":12,\"output_tokens\":4,\"total_tokens\":16}}}\n\n",
                    s->file_path, s->file_path);
            } else {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "data: {\"type\":\"response.output_text.delta\",\"delta\":\"Responses ok!\"}\n\n"
                    "data: {\"type\":\"response.completed\",\"response\":{\"status\":\"completed\",\"usage\":{\"input_tokens\":25,\"output_tokens\":5,\"total_tokens\":30}}}\n\n");
            }
            pm_write_all(cfd, resp, strlen(resp));
        } else if (s->proto == 7) {
            if (r == 0) {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "data: {\"choices\":[{\"index\":0,\"delta\":{\"content\":[{\"type\":\"text\",\"text\":\"Mistral \"}]},\"finish_reason\":null}]}\n\n"
                    "data: {\"choices\":[{\"index\":0,\"delta\":{\"tool_calls\":[{\"index\":0,\"id\":\"long-non-mistral-tool-id-12345\",\"type\":\"function\",\"function\":{\"name\":\"read\",\"arguments\":\"{\\\"path\\\":\\\"%s\\\"}\"}}]},\"finish_reason\":\"tool_calls\"}]}\n\n"
                    "data: [DONE]\n\n",
                    s->file_path);
            } else {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "data: {\"choices\":[{\"index\":0,\"delta\":{\"content\":[{\"type\":\"text\",\"text\":\"Mistral array ok!\"}]},\"finish_reason\":\"stop\"}],\"usage\":{\"prompt_tokens\":18,\"completion_tokens\":6,\"total_tokens\":24}}\n\n"
                    "data: [DONE]\n\n");
            }
            pm_write_all(cfd, resp, strlen(resp));
        } else if (s->proto == 9) {
            if (r == 0) {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "data: {\"type\":\"text_delta\",\"contentIndex\":0,\"delta\":\"Rad \"}\n\n"
                    "data: {\"type\":\"toolcall_start\",\"contentIndex\":1,\"id\":\"tc_rad_1\",\"name\":\"read\"}\n\n"
                    "data: {\"type\":\"toolcall_delta\",\"contentIndex\":1,\"delta\":\"{\\\"path\\\":\\\"%s\\\"}\"}\n\n"
                    "data: {\"type\":\"toolcall_end\",\"contentIndex\":1,\"toolCall\":{\"id\":\"tc_rad_1\",\"name\":\"read\",\"arguments\":{\"path\":\"%s\"}}}\n\n"
                    "data: {\"type\":\"done\",\"reason\":\"toolUse\",\"usage\":{\"input\":10,\"output\":3,\"totalTokens\":13}}\n\n",
                    s->file_path, s->file_path);
            } else {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "data: {\"type\":\"text_delta\",\"contentIndex\":0,\"delta\":\"Radius ok!\"}\n\n"
                    "data: {\"type\":\"done\",\"reason\":\"stop\",\"usage\":{\"input\":22,\"output\":7,\"totalTokens\":29}}\n\n");
            }
            pm_write_all(cfd, resp, strlen(resp));
        } else if (s->proto == 5) {
            if (r == 0) {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "data: {\"candidates\":[{\"content\":{\"parts\":[{\"thought\":true,\"text\":\"HIDDEN_THOUGHT\"},{\"text\":\"Gem \"},{\"functionCall\":{\"id\":\"gfc_1\",\"name\":\"read\",\"args\":{\"path\":\"%s\"}}}]},\"finishReason\":\"STOP\"}]}\n\n",
                    s->file_path);
            } else {
                snprintf(resp, sizeof(resp),
                    "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nConnection: close\r\n\r\n"
                    "data: {\"candidates\":[{\"content\":{\"parts\":[{\"text\":\"Gemini ok!\"}]},\"finishReason\":\"STOP\"}],\"usageMetadata\":{\"promptTokenCount\":40,\"candidatesTokenCount\":11,\"totalTokenCount\":51}}\n\n");
            }
            pm_write_all(cfd, resp, strlen(resp));
        } else if (s->proto == 60) {
            snprintf(resp, sizeof(resp),
                "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n"
                "{\"access_token\":\"adc_fresh_tok_77\",\"expires_in\":3600,\"token_type\":\"Bearer\"}");
            pm_write_all(cfd, resp, strlen(resp));
        } else if (s->proto == 8) {
            pm_buf_t body;
            pm_buf_init(&body, 512);
            if (r == 0) {
                char argj[512];
                snprintf(argj, sizeof(argj), "{\"delta\":{\"toolUse\":{\"input\":\"{\\\"path\\\":\\\"%s\\\"}\"}}}", s->file_path);
                append_aws_ev(&body, "contentBlockStart", "{\"start\":{\"toolUse\":{\"toolUseId\":\"br_tu_1\",\"name\":\"read\"}}}");
                append_aws_ev(&body, "contentBlockDelta", argj);
                append_aws_ev(&body, "contentBlockStop", "{}");
                append_aws_ev(&body, "messageStop", "{\"stopReason\":\"tool_use\"}");
            } else {
                append_aws_ev(&body, "contentBlockDelta", "{\"delta\":{\"text\":\"Bedrock ok!\"}}");
                append_aws_ev(&body, "messageStop", "{\"stopReason\":\"end_turn\"}");
                append_aws_ev(&body, "metadata", "{\"usage\":{\"inputTokens\":33,\"outputTokens\":9,\"totalTokens\":42}}");
            }
            snprintf(resp, sizeof(resp),
                "HTTP/1.1 200 OK\r\nContent-Type: application/vnd.amazon.eventstream\r\nContent-Length: %zu\r\nConnection: close\r\n\r\n",
                body.len);
            pm_write_all(cfd, resp, strlen(resp));
            pm_write_all(cfd, body.data, body.len);
            pm_buf_free(&body);
        }
        close(cfd);
    }
    return NULL;
}

static int start_proto_srv(proto_srv_t *s, int proto, int max_reqs, const char *fpath) {
    memset(s, 0, sizeof(*s));
    s->proto = proto;
    s->max_reqs = max_reqs;
    if (fpath) snprintf(s->file_path, sizeof(s->file_path), "%s", fpath);
    int fd = socket(AF_INET, SOCK_STREAM, 0);
    if (fd < 0) return -1;
    int one = 1;
    setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    addr.sin_port = 0;
    if (bind(fd, (struct sockaddr *)&addr, sizeof(addr)) != 0 || listen(fd, 8) != 0) {
        close(fd);
        return -1;
    }
    socklen_t alen = sizeof(addr);
    getsockname(fd, (struct sockaddr *)&addr, &alen);
    s->listen_fd = fd;
    s->port = ntohs(addr.sin_port);
    return 0;
}

static int test_protocols_responses_azure_mistral_radius(void) {
    char dir[] = "/tmp/pm-test-proto1-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp proto1");
    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/p.txt", dir);
    write_file_raw(fpath, "PROTO_FILE_DATA_OK\n", 19);

    proto_srv_t rsrv;
    PM_ASSERT(start_proto_srv(&rsrv, 3, 2, fpath) == 0, "start responses srv");
    pthread_t th;
    pthread_create(&th, NULL, proto_srv_thread, &rsrv);
    setenv("PM_TEST_RESP_KEY", "sk_resp_test_01", 1);
    char url[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1", rsrv.port);

    pm_agent_t ag;
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_OPENAI_RESPONSES;
    pcfg.base_url = url;
    pcfg.model = "gpt-5.5";
    pcfg.api_key_env = "PM_TEST_RESP_KEY";
    pcfg.max_tokens = 256;
    pm_agent_config_t acfg;
    memset(&acfg, 0, sizeof(acfg));
    acfg.cwd = dir;
    acfg.stream_fn = pm_provider_stream;
    acfg.stream_ctx = &pcfg;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;
    PM_ASSERT(pm_agent_prompt_text(&ag, "read p.txt") == 0, "responses prompt");
    PM_ASSERT(ag.error_message == NULL, "responses no error");
    PM_ASSERT(strcmp(ag.messages[ag.msg_count - 1].text, "Responses ok!") == 0, "responses final text");
    PM_ASSERT(ag.messages[ag.msg_count - 1].usage.total_tokens == 30, "responses usage");
    pthread_join(th, NULL);
    close(rsrv.listen_fd);
    pm_agent_destroy(&ag);
    PM_ASSERT(strcmp(rsrv.req_paths[0], "/v1/responses") == 0, "responses path /v1/responses");
    PM_ASSERT(strcasestr(rsrv.req_headers[0], "Authorization: Bearer sk_resp_test_01") != NULL, "responses bearer");
    PM_ASSERT(strstr(rsrv.req_bodies[1], "\"type\":\"function_call_output\"") != NULL && strstr(rsrv.req_bodies[1], "PROTO_FILE_DATA_OK") != NULL, "responses tool output sent");

    proto_srv_t azsrv;
    PM_ASSERT(start_proto_srv(&azsrv, 3, 2, fpath) == 0, "start azure srv");
    pthread_create(&th, NULL, proto_srv_thread, &azsrv);
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/openai/v1", azsrv.port);
    setenv("AZURE_OPENAI_BASE_URL", url, 1);
    setenv("AZURE_OPENAI_DEPLOYMENT_NAME_MAP", "gpt-5.4=my-az-deploy", 1);
    setenv("AZURE_OPENAI_API_VERSION", "2025-04-01-preview", 1);
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_AZURE_RESPONSES;
    pcfg.model = "gpt-5.4";
    pcfg.api_key_env = "PM_TEST_RESP_KEY";
    pcfg.max_tokens = 256;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;
    PM_ASSERT(pm_agent_prompt_text(&ag, "read azure") == 0, "azure prompt");
    PM_ASSERT(ag.error_message == NULL && strcmp(ag.messages[ag.msg_count - 1].text, "Responses ok!") == 0, "azure responses ok");
    pthread_join(th, NULL);
    close(azsrv.listen_fd);
    pm_agent_destroy(&ag);
    PM_ASSERT(strcmp(azsrv.req_paths[0], "/openai/v1/responses?api-version=2025-04-01-preview") == 0, "azure path + api-version");
    PM_ASSERT(strcasestr(azsrv.req_headers[0], "api-key: sk_resp_test_01") != NULL, "azure api-key header");
    PM_ASSERT(strstr(azsrv.req_bodies[0], "\"model\":\"my-az-deploy\"") != NULL, "azure deployment map applied");
    unsetenv("AZURE_OPENAI_BASE_URL");
    unsetenv("AZURE_OPENAI_DEPLOYMENT_NAME_MAP");
    unsetenv("AZURE_OPENAI_API_VERSION");

    proto_srv_t msrv;
    PM_ASSERT(start_proto_srv(&msrv, 7, 2, fpath) == 0, "start mistral srv");
    pthread_create(&th, NULL, proto_srv_thread, &msrv);
    snprintf(url, sizeof(url), "http://127.0.0.1:%d", msrv.port);
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_MISTRAL;
    pcfg.base_url = url;
    pcfg.model = "devstral-medium-latest";
    pcfg.api_key_env = "PM_TEST_RESP_KEY";
    pcfg.max_tokens = 256;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;
    PM_ASSERT(pm_agent_prompt_text(&ag, "read mistral") == 0, "mistral prompt");
    PM_ASSERT(ag.error_message == NULL && strcmp(ag.messages[ag.msg_count - 1].text, "Mistral array ok!") == 0, "mistral array content ok");
    PM_ASSERT(ag.messages[ag.msg_count - 1].usage.total_tokens == 24, "mistral usage");
    pthread_join(th, NULL);
    close(msrv.listen_fd);
    pm_agent_destroy(&ag);
    PM_ASSERT(strcmp(msrv.req_paths[0], "/v1/chat/completions") == 0, "mistral endpoint");
    PM_ASSERT(strstr(msrv.req_bodies[1], "long-non-mistral-tool-id-12345") == NULL, "mistral normalized long tool_call_id to 9 chars");
    PM_ASSERT(strstr(msrv.req_bodies[1], "PROTO_FILE_DATA_OK") != NULL, "mistral tool result sent");

    proto_srv_t radsrv;
    PM_ASSERT(start_proto_srv(&radsrv, 9, 2, fpath) == 0, "start radius srv");
    pthread_create(&th, NULL, proto_srv_thread, &radsrv);
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1", radsrv.port);
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_PI_MESSAGES;
    pcfg.base_url = url;
    pcfg.model = "balanced";
    pcfg.api_key_env = "PM_TEST_RESP_KEY";
    pcfg.max_tokens = 256;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;
    PM_ASSERT(pm_agent_prompt_text(&ag, "read radius") == 0, "radius prompt");
    PM_ASSERT(ag.error_message == NULL && strcmp(ag.messages[ag.msg_count - 1].text, "Radius ok!") == 0, "radius pi-messages ok");
    PM_ASSERT(ag.messages[ag.msg_count - 1].usage.total_tokens == 29, "radius usage");
    pthread_join(th, NULL);
    close(radsrv.listen_fd);
    pm_agent_destroy(&ag);
    PM_ASSERT(strcmp(radsrv.req_paths[0], "/v1/messages") == 0, "radius /messages path");
    PM_ASSERT(strstr(radsrv.req_bodies[0], "\"context\":{") != NULL, "radius pi-messages context body");
    PM_ASSERT(strstr(radsrv.req_bodies[1], "\"role\":\"toolResult\"") != NULL && strstr(radsrv.req_bodies[1], "PROTO_FILE_DATA_OK") != NULL, "radius toolResult sent");

    unsetenv("PM_TEST_RESP_KEY");
    rm_rf_dir(dir);
    return 0;
}

static int test_protocols_google_vertex_and_bedrock_sigv4(void) {
    char dir[] = "/tmp/pm-test-proto2-XXXXXX";
    PM_ASSERT(mkdtemp(dir) != NULL, "mkdtemp proto2");
    char fpath[256];
    snprintf(fpath, sizeof(fpath), "%s/g.txt", dir);
    write_file_raw(fpath, "CLOUD_PROTO_OK\n", 15);

    const char *orig_home = getenv("HOME");
    char saved_home[512];
    saved_home[0] = '\0';
    if (orig_home) strncpy(saved_home, orig_home, sizeof(saved_home) - 1);
    saved_home[sizeof(saved_home) - 1] = '\0';
    setenv("HOME", dir, 1);
    unsetenv("PI_CODING_AGENT_DIR");

    proto_srv_t gsrv;
    PM_ASSERT(start_proto_srv(&gsrv, 5, 2, fpath) == 0, "start google srv");
    pthread_t th;
    pthread_create(&th, NULL, proto_srv_thread, &gsrv);
    setenv("PM_TEST_GOOG_KEY", "AIza_test_goog_01", 1);
    char url[160];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1beta", gsrv.port);

    pm_agent_t ag;
    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_GOOGLE;
    pcfg.base_url = url;
    pcfg.model = "gemini-3.1-pro-preview";
    pcfg.api_key_env = "PM_TEST_GOOG_KEY";
    pcfg.max_tokens = 256;
    pm_agent_config_t acfg;
    memset(&acfg, 0, sizeof(acfg));
    acfg.cwd = dir;
    acfg.stream_fn = pm_provider_stream;
    acfg.stream_ctx = &pcfg;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;
    PM_ASSERT(pm_agent_prompt_text(&ag, "read google") == 0, "google prompt");
    PM_ASSERT(ag.error_message == NULL && strcmp(ag.messages[ag.msg_count - 1].text, "Gemini ok!") == 0, "google stream + tool ok");
    PM_ASSERT(strstr(ag.messages[1].text, "HIDDEN_THOUGHT") == NULL, "google thought part excluded from text");
    PM_ASSERT(ag.messages[ag.msg_count - 1].usage.total_tokens == 51, "google usageMetadata");
    pthread_join(th, NULL);
    close(gsrv.listen_fd);
    pm_agent_destroy(&ag);
    PM_ASSERT(strcmp(gsrv.req_paths[0], "/v1beta/models/gemini-3.1-pro-preview:streamGenerateContent?alt=sse") == 0, "google path");
    PM_ASSERT(strcasestr(gsrv.req_headers[0], "x-goog-api-key: AIza_test_goog_01") != NULL, "google x-goog-api-key header");
    PM_ASSERT(strstr(gsrv.req_bodies[1], "\"functionResponse\"") != NULL && strstr(gsrv.req_bodies[1], "CLOUD_PROTO_OK") != NULL, "google functionResponse sent");

    proto_srv_t tok_srv, vx_srv;
    PM_ASSERT(start_proto_srv(&tok_srv, 60, 1, NULL) == 0, "start adc token srv");
    PM_ASSERT(start_proto_srv(&vx_srv, 5, 1, fpath) == 0, "start vertex srv");
    char adc_path[320], adc_json[512];
    snprintf(adc_path, sizeof(adc_path), "%s/adc.json", dir);
    snprintf(adc_json, sizeof(adc_json),
        "{\"type\":\"authorized_user\",\"client_id\":\"cid_t\",\"client_secret\":\"csec_t\",\"refresh_token\":\"rtok_t\",\"token_uri\":\"http://127.0.0.1:%d/token\"}",
        tok_srv.port);
    write_test_file(adc_path, adc_json);
    pthread_t th_tok, th_vx;
    pthread_create(&th_tok, NULL, proto_srv_thread, &tok_srv);
    pthread_create(&th_vx, NULL, proto_srv_thread, &vx_srv);
    snprintf(url, sizeof(url), "http://127.0.0.1:%d", vx_srv.port);
    setenv("GOOGLE_APPLICATION_CREDENTIALS", adc_path, 1);
    setenv("GOOGLE_CLOUD_PROJECT", "my-gcp-proj", 1);
    setenv("GOOGLE_CLOUD_LOCATION", "us-central1", 1);
    unsetenv("GOOGLE_CLOUD_API_KEY");
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_VERTEX;
    pcfg.provider_name = "google-vertex";
    pcfg.base_url = url;
    pcfg.model = "gemini-2.5-pro";
    pcfg.max_tokens = 256;
    pm_message_t um = pm_msg_user("hello vertex");
    pm_message_t vm = pm_provider_stream(&um, 1, NULL, NULL, NULL, &pcfg);
    pm_msg_free(&vm);
    pthread_join(th_tok, NULL);
    pthread_join(th_vx, NULL);
    close(tok_srv.listen_fd);
    close(vx_srv.listen_fd);
    PM_ASSERT(strstr(tok_srv.req_bodies[0], "refresh_token=rtok_t") != NULL, "vertex adc refresh posted");
    PM_ASSERT(strcmp(vx_srv.req_paths[0], "/v1/projects/my-gcp-proj/locations/us-central1/publishers/google/models/gemini-2.5-pro:streamGenerateContent?alt=sse") == 0, "vertex adc path exact");
    PM_ASSERT(strcasestr(vx_srv.req_headers[0], "Authorization: Bearer adc_fresh_tok_77") != NULL, "vertex adc bearer header");
    unsetenv("PM_VERTEX_TOKEN_URL");
    unsetenv("GOOGLE_APPLICATION_CREDENTIALS");
    unsetenv("GOOGLE_CLOUD_PROJECT");
    unsetenv("GOOGLE_CLOUD_LOCATION");

    char aws_dir[320], aws_creds[360];
    snprintf(aws_dir, sizeof(aws_dir), "%s/.aws", dir);
    mkdir(aws_dir, 0700);
    snprintf(aws_creds, sizeof(aws_creds), "%s/credentials", aws_dir);
    write_test_file(aws_creds, "[testprof]\naws_access_key_id = AKIA_PROF_KEY\naws_secret_access_key = secret_prof_val\naws_session_token = sess_tok_99\n");
    setenv("AWS_PROFILE", "testprof", 1);
    setenv("AWS_REGION", "us-west-2", 1);
    unsetenv("AWS_ACCESS_KEY_ID");
    unsetenv("AWS_SECRET_ACCESS_KEY");
    unsetenv("AWS_BEARER_TOKEN_BEDROCK");

    proto_srv_t bsrv;
    PM_ASSERT(start_proto_srv(&bsrv, 8, 2, fpath) == 0, "start bedrock srv");
    pthread_create(&th, NULL, proto_srv_thread, &bsrv);
    snprintf(url, sizeof(url), "http://127.0.0.1:%d", bsrv.port);
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.kind = PM_PROV_BEDROCK;
    pcfg.provider_name = "amazon-bedrock";
    pcfg.base_url = url;
    pcfg.model = "us.anthropic.claude:0";
    pcfg.max_tokens = 256;
    pm_agent_init(&ag, &acfg);
    pm_register_builtin_tools(&ag.tools);
    pcfg.tools = &ag.tools;
    PM_ASSERT(pm_agent_prompt_text(&ag, "read bedrock") == 0, "bedrock sigv4 prompt");
    PM_ASSERT(ag.error_message == NULL && strcmp(ag.messages[ag.msg_count - 1].text, "Bedrock ok!") == 0, "bedrock eventstream + tool ok");
    PM_ASSERT(ag.messages[ag.msg_count - 1].usage.total_tokens == 42, "bedrock metadata usage");
    pthread_join(th, NULL);
    close(bsrv.listen_fd);
    pm_agent_destroy(&ag);
    PM_ASSERT(strcmp(bsrv.req_paths[0], "/model/us.anthropic.claude%3A0/converse-stream") == 0, "bedrock url-encoded model path");
    PM_ASSERT(strcasestr(bsrv.req_headers[0], "Authorization: AWS4-HMAC-SHA256 Credential=AKIA_PROF_KEY/") != NULL, "bedrock SigV4 profile credential header");
    PM_ASSERT(strcasestr(bsrv.req_headers[0], "x-amz-security-token: sess_tok_99") != NULL, "bedrock session token header");
    PM_ASSERT(strstr(bsrv.req_bodies[1], "\"toolResult\"") != NULL && strstr(bsrv.req_bodies[1], "CLOUD_PROTO_OK") != NULL, "bedrock toolResult sent");

    pm_msg_free(&um);
    unsetenv("AWS_PROFILE");
    unsetenv("AWS_REGION");
    unsetenv("PM_TEST_GOOG_KEY");
    if (saved_home[0]) setenv("HOME", saved_home, 1);
    else unsetenv("HOME");
    rm_rf_dir(dir);
    return 0;
}

typedef struct {
    int listen_fd;
    int port;
    int mode;
    char req_line[256];
    char req_headers[2048];
    char req_body[1024];
} http_stream_srv_t;

static void *http_stream_srv_thread(void *arg) {
    http_stream_srv_t *s = (http_stream_srv_t *)arg;
    int cfd = accept(s->listen_fd, NULL, NULL);
    if (cfd < 0) return NULL;
    char buf[4096];
    ssize_t n = read(cfd, buf, sizeof(buf) - 1);
    if (n > 0) {
        buf[n] = '\0';
        char *eol = strstr(buf, "\r\n");
        if (eol) {
            size_t rl = (size_t)(eol - buf);
            if (rl >= sizeof(s->req_line)) rl = sizeof(s->req_line) - 1;
            memcpy(s->req_line, buf, rl);
            s->req_line[rl] = '\0';
        }
        char *hdr_end = strstr(buf, "\r\n\r\n");
        if (hdr_end) {
            size_t hl = (size_t)(hdr_end - buf);
            if (hl >= sizeof(s->req_headers)) hl = sizeof(s->req_headers) - 1;
            memcpy(s->req_headers, buf, hl);
            s->req_headers[hl] = '\0';
            snprintf(s->req_body, sizeof(s->req_body), "%s", hdr_end + 4);
        }
    }
    const char *resp = "HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: 9\r\nConnection: close\r\n\r\nstream-ok";
    if (s->mode == 1) {
        resp = "HTTP/1.1 302 Found\r\nLocation: http://127.0.0.1:1/nope\r\nContent-Length: 4\r\nConnection: close\r\n\r\nredi";
    }
    ssize_t wr = write(cfd, resp, strlen(resp));
    (void)wr;
    close(cfd);
    return NULL;
}

static int http_stream_collect_cb(const char *p, size_t n, void *ctx) {
    pm_buf_t *b = (pm_buf_t *)ctx;
    pm_buf_append(b, p, n);
    return 0;
}

static int test_http_stream_and_large_tokens(void) {
    char dir[256];
    snprintf(dir, sizeof(dir), "/tmp/pm_hs_test_%d", (int)getpid());
    rm_rf_dir(dir);
    mkdir(dir, 0700);
    const char *old_home = getenv("HOME");
    char saved_home[256] = {0};
    if (old_home) snprintf(saved_home, sizeof(saved_home), "%s", old_home);
    setenv("HOME", dir, 1);
    unsetenv("PI_CODING_AGENT_DIR");

    pm_auth_cred_t *big = (pm_auth_cred_t *)calloc(1, sizeof(*big));
    pm_auth_cred_t *rd = (pm_auth_cred_t *)calloc(1, sizeof(*rd));
    PM_ASSERT(big && rd, "alloc big creds");
    big->type = PM_AUTH_CRED_OAUTH;
    big->expires = 1900000000000LL;
    memset(big->key, 'A', 2600);
    big->key[2600] = '\0';
    memset(big->refresh, 'R', 1600);
    big->refresh[1600] = '\0';
    snprintf(big->extra_id, sizeof(big->extra_id), "acct_big_jwt_1");
    PM_ASSERT(pm_auth_write("openai-codex", big) == 0, "write 2600B jwt oauth cred");
    PM_ASSERT(pm_auth_read("openai-codex", rd) == 1, "read back 2600B jwt oauth cred");
    PM_ASSERT(strlen(rd->key) == 2600 && memcmp(rd->key, big->key, 2600) == 0, "2600B access token intact");
    PM_ASSERT(strlen(rd->refresh) == 1600 && memcmp(rd->refresh, big->refresh, 1600) == 0, "1600B refresh token intact");
    PM_ASSERT(strcmp(rd->extra_id, "acct_big_jwt_1") == 0, "accountId round-tripped");

    pm_provider_config_t pcfg;
    memset(&pcfg, 0, sizeof(pcfg));
    pcfg.provider_name = "openai-codex";
    char *kbuf = (char *)calloc(1, PM_AUTH_KEY_MAX);
    PM_ASSERT(kbuf != NULL, "alloc kbuf");
    PM_ASSERT(pm_catalog_resolve_key(&pcfg, kbuf, PM_AUTH_KEY_MAX) == 2600, "resolve 2600B jwt token");
    char small[256];
    PM_ASSERT(pm_catalog_resolve_key(&pcfg, small, sizeof(small)) < 0, "reject truncation when key buffer too small");
    free(kbuf);
    pm_auth_zero_cred(big);
    pm_auth_zero_cred(rd);
    free(big);
    free(rd);

    int lfd = socket(AF_INET, SOCK_STREAM, 0);
    int opt = 1;
    setsockopt(lfd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    struct sockaddr_in sin;
    memset(&sin, 0, sizeof(sin));
    sin.sin_family = AF_INET;
    sin.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    sin.sin_port = 0;
    PM_ASSERT(bind(lfd, (struct sockaddr *)&sin, sizeof(sin)) == 0 && listen(lfd, 4) == 0, "bind hs srv");
    socklen_t slen = sizeof(sin);
    getsockname(lfd, (struct sockaddr *)&sin, &slen);
    int port = ntohs(sin.sin_port);

    http_stream_srv_t srv;
    memset(&srv, 0, sizeof(srv));
    srv.listen_fd = lfd;
    srv.port = port;
    srv.mode = 0;
    pthread_t th;
    pthread_create(&th, NULL, http_stream_srv_thread, &srv);

    char url[128], errbuf[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1/test", port);
    const char *hdrs[] = { "Content-Type: application/json", "X-Test: yes", NULL };
    pm_buf_t out;
    pm_buf_init(&out, 64);
    long status = 0;
    int rc = pm_http_stream(url, hdrs, "{\"ok\":1}", 8, NULL, http_stream_collect_cb, &out, &status, errbuf, sizeof(errbuf));
    pthread_join(th, NULL);
    PM_ASSERT(rc == 0 && status == 200, "pm_http_stream POST 200");
    PM_ASSERT(out.len == 9 && memcmp(out.data, "stream-ok", 9) == 0, "pm_http_stream body collected");
    PM_ASSERT(strcasestr(srv.req_headers, "User-Agent: pi-asm/") != NULL, "pm_http_stream honest pi-asm User-Agent");
    PM_ASSERT(strstr(srv.req_body, "{\"ok\":1}") != NULL, "pm_http_stream POST payload delivered");

    memset(&srv, 0, sizeof(srv));
    srv.listen_fd = lfd;
    srv.port = port;
    srv.mode = 1;
    pthread_create(&th, NULL, http_stream_srv_thread, &srv);
    pm_buf_clear(&out);
    status = 0;
    rc = pm_http_stream(url, NULL, NULL, 0, NULL, http_stream_collect_cb, &out, &status, errbuf, sizeof(errbuf));
    pthread_join(th, NULL);
    PM_ASSERT(rc == 0 && status == 302, "pm_http_stream GET does not follow redirects");
    PM_ASSERT(strncmp(srv.req_line, "GET ", 4) == 0, "pm_http_stream NULL body sends GET");

    pm_buf_free(&out);
    close(lfd);
    if (saved_home[0]) setenv("HOME", saved_home, 1);
    else unsetenv("HOME");
    rm_rf_dir(dir);
    return 0;
}

static int anth_id_valid_64(const char *s, size_t n) {
    if (!s || n == 0 || n > 64) return 0;
    for (size_t i = 0; i < n; i++) {
        unsigned char c = (unsigned char)s[i];
        int ok = (c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z') ||
                 (c >= 'a' && c <= 'z') || c == '_' || c == '-';
        if (!ok) return 0;
    }
    return 1;
}

typedef struct {
    int listen_fd;
    char req_body[16384];
} anth_norm_srv_t;

static void *anth_norm_srv_thread(void *arg) {
    anth_norm_srv_t *s = (anth_norm_srv_t *)arg;
    int cfd = accept(s->listen_fd, NULL, NULL);
    if (cfd < 0) return NULL;
    char buf[16384];
    size_t total = 0;
    size_t content_len = 0;
    char *hdr_end = NULL;
    while (total + 1 < sizeof(buf)) {
        ssize_t n = read(cfd, buf + total, sizeof(buf) - 1 - total);
        if (n <= 0) break;
        total += (size_t)n;
        buf[total] = '\0';
        if (!hdr_end) {
            hdr_end = strstr(buf, "\r\n\r\n");
            if (hdr_end) {
                char *cl = strcasestr(buf, "Content-Length:");
                if (cl && cl < hdr_end) content_len = (size_t)strtoull(cl + 15, NULL, 10);
            }
        }
        if (hdr_end && (total - (size_t)(hdr_end + 4 - buf)) >= content_len) break;
    }
    if (hdr_end) {
        size_t blen = total - (size_t)(hdr_end + 4 - buf);
        if (blen >= sizeof(s->req_body)) blen = sizeof(s->req_body) - 1;
        memcpy(s->req_body, hdr_end + 4, blen);
        s->req_body[blen] = '\0';
    }
    const char *sse =
        "event: message_start\ndata: {\"type\":\"message_start\",\"message\":{\"usage\":{\"input_tokens\":5}}}\n\n"
        "event: content_block_start\ndata: {\"type\":\"content_block_start\",\"index\":0,\"content_block\":{\"type\":\"text\",\"text\":\"\"}}\n\n"
        "event: content_block_delta\ndata: {\"type\":\"content_block_delta\",\"index\":0,\"delta\":{\"type\":\"text_delta\",\"text\":\"ok\"}}\n\n"
        "event: message_delta\ndata: {\"type\":\"message_delta\",\"delta\":{\"stop_reason\":\"end_turn\"},\"usage\":{\"output_tokens\":2}}\n\n"
        "event: message_stop\ndata: {\"type\":\"message_stop\"}\n\n";
    char resp[2048];
    int rn = snprintf(resp, sizeof(resp),
        "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nContent-Length: %zu\r\nConnection: close\r\n\r\n%s",
        strlen(sse), sse);
    ssize_t wr = write(cfd, resp, (size_t)rn);
    (void)wr;
    close(cfd);
    return NULL;
}

static int test_review_fixes_15_12_23_26(void) {
    char dir[256];
    snprintf(dir, sizeof(dir), "/tmp/pm_revfix_%d", (int)getpid());
    rm_rf_dir(dir);
    mkdir(dir, 0700);
    char pi_dir[320], ag_dir[352], mpath[384];
    snprintf(pi_dir, sizeof(pi_dir), "%s/.pi", dir);
    snprintf(ag_dir, sizeof(ag_dir), "%s/.pi/agent", dir);
    snprintf(mpath, sizeof(mpath), "%s/models.json", ag_dir);
    mkdir(pi_dir, 0700);
    mkdir(ag_dir, 0700);

    const char *old_home = getenv("HOME");
    const char *old_dir = getenv("PI_CODING_AGENT_DIR");
    const char *old_oai = getenv("OPENAI_API_KEY");
    const char *old_anth = getenv("ANTHROPIC_API_KEY");
    const char *old_gem = getenv("GEMINI_API_KEY");
    char saved_home[256] = {0}, saved_dir[256] = {0}, saved_oai[256] = {0}, saved_anth[256] = {0}, saved_gem[256] = {0};
    if (old_home) snprintf(saved_home, sizeof(saved_home), "%s", old_home);
    if (old_dir) snprintf(saved_dir, sizeof(saved_dir), "%s", old_dir);
    if (old_oai) snprintf(saved_oai, sizeof(saved_oai), "%s", old_oai);
    if (old_anth) snprintf(saved_anth, sizeof(saved_anth), "%s", old_anth);
    if (old_gem) snprintf(saved_gem, sizeof(saved_gem), "%s", old_gem);

    setenv("HOME", dir, 1);
    unsetenv("PI_CODING_AGENT_DIR");
    unsetenv("PM_ENV_ONLY");
    setenv("OPENAI_API_KEY", "sk-wrong-openai-secret", 1);
    setenv("ANTHROPIC_API_KEY", "sk-wrong-anth-secret", 1);

    write_test_file(mpath,
        "{\"providers\":{"
        "\"mygw\":{\"baseUrl\":\"http://127.0.0.1:9/v1\",\"api\":\"openai-completions\",\"apiKey\":\"literal-mygw-key\",\"models\":[{\"id\":\"mygw-1\"}]},"
        "\"nokeygw\":{\"baseUrl\":\"http://127.0.0.1:9/v1\",\"api\":\"openai-completions\",\"models\":[{\"id\":\"nokey-1\"}]}"
        "}}");

    pm_model_catalog_t cat;
    pm_catalog_init(&cat);
    pm_provider_config_t cfg;
    char *kbuf = (char *)calloc(1, PM_AUTH_KEY_MAX);
    PM_ASSERT(kbuf != NULL, "alloc kbuf");

    memset(&cfg, 0, sizeof(cfg));
    cfg.provider_name = "mygw";
    cfg.model = "mygw-1";
    PM_ASSERT(pm_catalog_apply_cfg(&cat, &cfg), "apply custom models.json mygw");
    int kl = pm_catalog_resolve_key(&cfg, kbuf, PM_AUTH_KEY_MAX);
    PM_ASSERT(kl == (int)strlen("literal-mygw-key") && strcmp(kbuf, "literal-mygw-key") == 0,
              "#15 custom provider resolves its own literal models.json key, not OPENAI_API_KEY");

    memset(&cfg, 0, sizeof(cfg));
    cfg.provider_name = "nokeygw";
    cfg.model = "nokey-1";
    PM_ASSERT(pm_catalog_apply_cfg(&cat, &cfg), "apply custom nokeygw");
    kl = pm_catalog_resolve_key(&cfg, kbuf, PM_AUTH_KEY_MAX);
    PM_ASSERT(kl == 0 && kbuf[0] == '\0', "#15 custom provider without key never receives OPENAI_API_KEY");

    static const struct { pm_provider_kind_t k; const char *name; } non_oai[] = {
        { PM_PROV_AZURE_RESPONSES, "azure" },
        { PM_PROV_GOOGLE, "google" },
        { PM_PROV_VERTEX, "google-vertex" },
        { PM_PROV_MISTRAL, "mistral" },
        { PM_PROV_BEDROCK, "amazon-bedrock" },
        { PM_PROV_PI_MESSAGES, "radius" },
        { PM_PROV_OPENAI, "mygw" },
        { PM_PROV_ANTHROPIC, "mygw" },
    };
    for (size_t i = 0; i < sizeof(non_oai) / sizeof(non_oai[0]); i++) {
        memset(&cfg, 0, sizeof(cfg));
        cfg.kind = non_oai[i].k;
        cfg.provider_name = non_oai[i].name;
        kl = pm_catalog_resolve_key(&cfg, kbuf, PM_AUTH_KEY_MAX);
        PM_ASSERT(kl == 0 && kbuf[0] == '\0', "#15 non-openai/anthropic provider never falls back to OPENAI_API_KEY or ANTHROPIC_API_KEY");
    }

    memset(&cfg, 0, sizeof(cfg));
    cfg.kind = PM_PROV_OPENAI;
    cfg.provider_name = "openai";
    kl = pm_catalog_resolve_key(&cfg, kbuf, PM_AUTH_KEY_MAX);
    PM_ASSERT(kl > 0 && strcmp(kbuf, "sk-wrong-openai-secret") == 0, "#15 real openai still resolves OPENAI_API_KEY");

    memset(&cfg, 0, sizeof(cfg));
    cfg.kind = PM_PROV_ANTHROPIC;
    cfg.provider_name = "anthropic";
    kl = pm_catalog_resolve_key(&cfg, kbuf, PM_AUTH_KEY_MAX);
    PM_ASSERT(kl > 0 && strcmp(kbuf, "sk-wrong-anth-secret") == 0, "#15 real anthropic still resolves ANTHROPIC_API_KEY");

    char *big_key = (char *)malloc(9001);
    PM_ASSERT(big_key != NULL, "alloc 9000B key");
    memset(big_key, 'K', 9000);
    big_key[9000] = '\0';
    setenv("GEMINI_API_KEY", big_key, 1);

    memset(&cfg, 0, sizeof(cfg));
    cfg.kind = PM_PROV_GOOGLE;
    cfg.provider_name = "google";
    cfg.api_key_env = "GEMINI_API_KEY";
    kbuf[0] = 'X';
    kl = pm_catalog_resolve_key(&cfg, kbuf, PM_AUTH_KEY_MAX);
    PM_ASSERT(kl < 0 && kbuf[0] == '\0', "#23 9000B GEMINI_API_KEY returns -1 instead of truncating to 8191");

    memset(&cfg, 0, sizeof(cfg));
    cfg.provider_name = "mygw";
    cfg.model = "mygw-1";
    PM_ASSERT(pm_catalog_apply_cfg(&cat, &cfg), "reapply mygw for small buf test");
    char tiny[8];
    tiny[0] = 'X';
    kl = pm_catalog_resolve_key(&cfg, tiny, sizeof(tiny));
    PM_ASSERT(kl < 0 && tiny[0] == '\0', "#23 models.json literal key exceeding out_cap returns -1");

    int lfd = socket(AF_INET, SOCK_STREAM, 0);
    int opt = 1;
    setsockopt(lfd, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));
    struct sockaddr_in sin;
    memset(&sin, 0, sizeof(sin));
    sin.sin_family = AF_INET;
    sin.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    sin.sin_port = 0;
    PM_ASSERT(bind(lfd, (struct sockaddr *)&sin, sizeof(sin)) == 0 && listen(lfd, 4) == 0, "bind revfix srv");
    socklen_t slen = sizeof(sin);
    getsockname(lfd, (struct sockaddr *)&sin, &slen);
    int port = ntohs(sin.sin_port);
    char url[128], errbuf[128];
    snprintf(url, sizeof(url), "http://127.0.0.1:%d/v1/messages", port);

    const char *bad_hdr_crlf[] = { "Authorization: Bearer tok\r\nX-Evil: 1", NULL };
    const char *bad_hdr_lf[] = { "X-Custom: ok\nInjected: 1", NULL };
    pm_buf_t out;
    pm_buf_init(&out, 32);
    long status = 0;
    int rc = pm_http_stream(url, bad_hdr_crlf, "{}", 2, NULL, http_stream_collect_cb, &out, &status, errbuf, sizeof(errbuf));
    PM_ASSERT(rc < 0 && strstr(errbuf, "CR") != NULL, "#12 pm_http_stream rejects CRLF header with error message");
    rc = pm_http_stream(url, bad_hdr_lf, "{}", 2, NULL, http_stream_collect_cb, &out, &status, errbuf, sizeof(errbuf));
    PM_ASSERT(rc < 0 && strstr(errbuf, "CR") != NULL, "#12 pm_http_stream rejects LF header with error message");
    pm_buf_free(&out);

    setenv("TEST_CRLF_KEY", "made-up\r\nX-Evil: 1", 1);
    pm_message_t umsg = pm_msg_user("hi");
    memset(&cfg, 0, sizeof(cfg));
    cfg.kind = PM_PROV_ANTHROPIC;
    cfg.base_url = url;
    cfg.model = "claude-sonnet-4-20250514";
    cfg.provider_name = "anthropic";
    cfg.api_key_env = "TEST_CRLF_KEY";
    pm_message_t m_crlf_a = pm_provider_stream(&umsg, 1, NULL, NULL, NULL, &cfg);
    PM_ASSERT(m_crlf_a.stop_reason == PM_STOP_ERROR && m_crlf_a.error_message && strstr(m_crlf_a.error_message, "CR") != NULL,
              "#12 Anthropic provider_stream rejects CR/LF in API key");
    pm_msg_free(&m_crlf_a);

    cfg.kind = PM_PROV_OPENAI;
    cfg.provider_name = "openai";
    pm_message_t m_crlf_o = pm_provider_stream(&umsg, 1, NULL, NULL, NULL, &cfg);
    PM_ASSERT(m_crlf_o.stop_reason == PM_STOP_ERROR && m_crlf_o.error_message && strstr(m_crlf_o.error_message, "CR") != NULL,
              "#12 OpenAI provider_stream rejects CR/LF in API key");
    pm_msg_free(&m_crlf_o);
    unsetenv("TEST_CRLF_KEY");

    cfg.api_key_env = "GEMINI_API_KEY";
    pm_message_t m_big = pm_provider_stream(&umsg, 1, NULL, NULL, NULL, &cfg);
    PM_ASSERT(m_big.stop_reason == PM_STOP_ERROR && m_big.error_message && strstr(m_big.error_message, "length") != NULL,
              "#23 provider_stream returns clear error on 9000B key");
    pm_msg_free(&m_big);

    struct pollfd pfd;
    pfd.fd = lfd;
    pfd.events = POLLIN;
    pfd.revents = 0;
    PM_ASSERT(poll(&pfd, 1, 0) == 0, "#12/#23 zero network connections attempted for rejected keys/headers");

    char long_a[128], long_b[128];
    memset(long_a, 'a', 70);
    memcpy(long_a, "call_long_", 10);
    strcpy(long_a + 70, "|item_ALPHA_01234567890123456789");
    memset(long_b, 'a', 70);
    memcpy(long_b, "call_long_", 10);
    strcpy(long_b + 70, "|item_BETA__98765432109876543210");

    pm_message_t hist[5];
    memset(hist, 0, sizeof(hist));
    hist[0] = pm_msg_user("cross-model turn");
    hist[1] = pm_msg_assistant("", PM_STOP_TOOL_USE);
    pm_msg_add_tool_call(&hist[1], "call_1|fc_2", "read", "{\"path\":\"a\"}");
    pm_msg_add_tool_call(&hist[1], long_a, "read", "{\"path\":\"b\"}");
    pm_msg_add_tool_call(&hist[1], long_b, "read", "{\"path\":\"c\"}");
    const char *tr_ids_in[3] = { "call_1|fc_2", long_a, long_b };
    const char *tr_txts[3] = { "ok1", "ok2", "ok3" };
    for (int i = 0; i < 3; i++) {
        hist[2 + i].role = PM_ROLE_TOOL_RESULT;
        hist[2 + i].tool_call_id = strdup(tr_ids_in[i]);
        hist[2 + i].tool_name = strdup("read");
        hist[2 + i].text = strdup(tr_txts[i]);
        hist[2 + i].text_len = strlen(tr_txts[i]);
        hist[2 + i].is_error = false;
    }

    anth_norm_srv_t asrv;
    memset(&asrv, 0, sizeof(asrv));
    asrv.listen_fd = lfd;
    pthread_t th;
    pthread_create(&th, NULL, anth_norm_srv_thread, &asrv);

    memset(&cfg, 0, sizeof(cfg));
    cfg.kind = PM_PROV_ANTHROPIC;
    cfg.base_url = url;
    cfg.model = "claude-sonnet-4-20250514";
    cfg.provider_name = "anthropic";
    pm_message_t m_ok = pm_provider_stream(hist, 5, NULL, NULL, NULL, &cfg);
    pthread_join(th, NULL);
    PM_ASSERT(m_ok.stop_reason == PM_STOP_STOP, "#26 Anthropic loopback succeeded with foreign tool IDs");
    pm_msg_free(&m_ok);

    pm_arena_t arena;
    pm_arena_init(&arena, 65536);
    pm_json_val_t *root = pm_json_parse(&arena, asrv.req_body, strlen(asrv.req_body), NULL);
    PM_ASSERT(root != NULL, "#26 parsed Anthropic request JSON");
    const pm_json_val_t *msgs = pm_json_obj_get(root, "messages");
    PM_ASSERT(msgs && msgs->type == PM_JSON_ARRAY && msgs->v.arr.count == 3, "#26 3 messages in Anthropic body");
    const pm_json_val_t *asst_c = pm_json_obj_get(msgs->v.arr.items[1], "content");
    const pm_json_val_t *tr_c = pm_json_obj_get(msgs->v.arr.items[2], "content");
    PM_ASSERT(asst_c && asst_c->type == PM_JSON_ARRAY && asst_c->v.arr.count == 3, "#26 3 tool_use blocks");
    PM_ASSERT(tr_c && tr_c->type == PM_JSON_ARRAY && tr_c->v.arr.count == 3, "#26 3 tool_result blocks");

    pm_str_t tu_ids[3], tr_ids[3];
    for (int i = 0; i < 3; i++) {
        PM_ASSERT(pm_json_get_str(asst_c->v.arr.items[i], "id", &tu_ids[i]), "#26 tool_use id present");
        PM_ASSERT(pm_json_get_str(tr_c->v.arr.items[i], "tool_use_id", &tr_ids[i]), "#26 tool_result tool_use_id present");
        PM_ASSERT(anth_id_valid_64(tu_ids[i].ptr, tu_ids[i].len), "#26 tool_use id matches [A-Za-z0-9_-]{1,64}");
        PM_ASSERT(anth_id_valid_64(tr_ids[i].ptr, tr_ids[i].len), "#26 tool_result id matches [A-Za-z0-9_-]{1,64}");
        PM_ASSERT(tu_ids[i].len == tr_ids[i].len && memcmp(tu_ids[i].ptr, tr_ids[i].ptr, tu_ids[i].len) == 0,
                  "#26 tool_result tool_use_id matches normalized tool_use id");
    }
    PM_ASSERT(tu_ids[0].len == strlen("call_1_fc_2") && memcmp(tu_ids[0].ptr, "call_1_fc_2", tu_ids[0].len) == 0,
              "#26 pipe in call_1|fc_2 normalized to call_1_fc_2");
    PM_ASSERT(tu_ids[1].len == 64 && tu_ids[2].len == 64, "#26 oversized IDs clamped to 64 chars");
    PM_ASSERT(memcmp(tu_ids[1].ptr, tu_ids[2].ptr, 64) != 0, "#26 oversized IDs with same 70-char prefix stay distinct");

    pm_arena_destroy(&arena);
    for (int i = 0; i < 5; i++) pm_msg_free(&hist[i]);
    pm_msg_free(&umsg);

    pm_auth_cred_t *exp_oa = (pm_auth_cred_t *)calloc(1, sizeof(*exp_oa));
    PM_ASSERT(exp_oa != NULL, "alloc expired oauth cred");
    exp_oa->type = PM_AUTH_CRED_OAUTH;
    exp_oa->expires = 1000;
    snprintf(exp_oa->key, sizeof(exp_oa->key), "%s", "expired_tok");
    snprintf(exp_oa->refresh, sizeof(exp_oa->refresh), "%s", "rt_expired");
    PM_ASSERT(pm_auth_write("openai-codex", exp_oa) == 0, "write expired oauth cred");
    pm_auth_zero_cred(exp_oa);
    free(exp_oa);
    pm_abort_signal_t ab_sig;
    atomic_store(&ab_sig.aborted, true);
    memset(&cfg, 0, sizeof(cfg));
    cfg.kind = PM_PROV_OPENAI_RESPONSES;
    cfg.provider_name = "openai-codex";
    kbuf[0] = 'Z';
    kl = pm_catalog_resolve_key_sig(&cfg, kbuf, PM_AUTH_KEY_MAX, &ab_sig);
    PM_ASSERT(kl == 0 && kbuf[0] == '\0', "#19 pm_catalog_resolve_key_sig aborts expired OAuth refresh immediately when sig is aborted");
    PM_ASSERT(pm_auth_delete("openai-codex") == 1, "cleanup expired oauth cred");

    close(lfd);
    free(big_key);
    free(kbuf);
    pm_catalog_free(&cat);
    pm_catalog_reset_global();
    if (saved_home[0]) setenv("HOME", saved_home, 1); else unsetenv("HOME");
    if (saved_dir[0]) setenv("PI_CODING_AGENT_DIR", saved_dir, 1); else unsetenv("PI_CODING_AGENT_DIR");
    if (saved_oai[0]) setenv("OPENAI_API_KEY", saved_oai, 1); else unsetenv("OPENAI_API_KEY");
    if (saved_anth[0]) setenv("ANTHROPIC_API_KEY", saved_anth, 1); else unsetenv("ANTHROPIC_API_KEY");
    if (saved_gem[0]) setenv("GEMINI_API_KEY", saved_gem, 1); else unsetenv("GEMINI_API_KEY");
    rm_rf_dir(dir);
    return 0;
}

static int test_skill_prompt(void) {
    char path[] = "/tmp/pi-skill-XXXXXX";
    int fd = mkstemp(path);
    PM_ASSERT(fd >= 0, "skill fixture");
    const char doc[] = "---\r\nname: review\r\ndescription: internal\r\n---\r\nCheck bounds.\n";
    PM_ASSERT(write(fd, doc, sizeof(doc)-1) == sizeof(doc)-1, "write skill");
    char *text = pm_skill_prompt(path, "review this");
    PM_ASSERT(text && !strcmp(text, "Check bounds.\n\nreview this"), "skill body before original prompt");
    free(text);
    char *args[] = {"pi", "--mock", "-p", "review this", "--skill", path, NULL};
    PM_ASSERT(pm_run_cli(6, args) == 0, "CLI accepts skill");
    PM_ASSERT(pm_run_cli(5, args) != 0, "missing skill argument");
    PM_ASSERT(ftruncate(fd, 65537) == 0 && !pm_skill_prompt(path, "x"), "oversized skill");
    PM_ASSERT(ftruncate(fd, 9) == 0 && !pm_skill_prompt(path, "x"), "unclosed frontmatter");
    PM_ASSERT(ftruncate(fd, 0) == 0 && !pm_skill_prompt(path, "x"), "empty skill");
    PM_ASSERT(pwrite(fd, "a\0b", 3, 0) == 3 && !pm_skill_prompt(path, "x"), "binary skill");
    close(fd);
    unlink(path);
    PM_ASSERT(pm_run_cli(6, args) != 0, "no fallback on missing skill");
    return 0;
}

int pm_run_all_tests(void) {
    g_tests_run = 0;
    g_tests_failed = 0;
    RUN_TEST(test_tui_pi_layout_and_pty_ported);
    RUN_TEST(test_catalog_grok_opencode_pi_and_model_switch);
    RUN_TEST(test_tui_login_logout_masked_and_loopback);
    RUN_TEST(test_skill_prompt);
    RUN_TEST(test_asm_arena_and_slab);
    RUN_TEST(test_asm_lockfree_rings_and_mt);
    RUN_TEST(test_asm_neon_strings_and_hash);
    RUN_TEST(test_json_sse_jsonl_ported);
    RUN_TEST(test_jsonl_unicode_framing_ported);
    RUN_TEST(test_truncate_ported);
    RUN_TEST(test_tools_read_write_edit_ported);
    RUN_TEST(test_edit_edge_cases_ported);
    RUN_TEST(test_tools_bash_ls_find_grep_ported);
    RUN_TEST(test_agent_loop_ported);
    RUN_TEST(test_agent_advanced_ported);
    RUN_TEST(test_session_and_compaction_ported);
    RUN_TEST(test_session_branch_and_tui_extras);
    RUN_TEST(test_subagents_ported);
    RUN_TEST(test_subagent_bounded_and_abort_ported);
    RUN_TEST(test_tui_diff_ported);
    RUN_TEST(test_native_commands);
    RUN_TEST(test_metal_gpu_parity);
    RUN_TEST(test_subagent_tool_ported);
    RUN_TEST(test_image_invalid);
    RUN_TEST(test_provider_anthropic_loopback);
    RUN_TEST(test_provider_openai_loopback);
    RUN_TEST(test_provider_opencode_session_header);
    RUN_TEST(test_fast_tool_dispatch_parity);
    RUN_TEST(test_auth_storage_lock_and_resolution);
    RUN_TEST(test_protocols_responses_azure_mistral_radius);
    RUN_TEST(test_protocols_google_vertex_and_bedrock_sigv4);
    RUN_TEST(test_http_stream_and_large_tokens);
    RUN_TEST(test_review_fixes_15_12_23_26);
    printf("pi-metal tests: %d passed, %d failed\n", g_tests_run - g_tests_failed, g_tests_failed);
    return g_tests_failed == 0 ? 0 : 1;
}
