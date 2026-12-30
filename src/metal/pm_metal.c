#include "pi_metal.h"
#include "pm_metal_blob_z.h"
#include <objc/message.h>
#include <objc/runtime.h>
#include <stdlib.h>
#include <string.h>
#include <zlib.h>

extern id MTLCreateSystemDefaultDevice(void);
extern void *objc_autoreleasePoolPush(void);
extern void objc_autoreleasePoolPop(void *pool);

typedef struct { unsigned long width, height, depth; } pm_mtl_size_t;
typedef struct { uint32_t corpus_len, pattern_len, ignore_case, max_matches, chunk_bytes; } pm_gpu_grep_params_t;
typedef struct { uint32_t corpus_len, pat_count, ignore_case, max_matches, pat_offsets[8], pat_lens[8], p0_packed[8]; } pm_gpu_multi_grep_params_t;
typedef struct { uint32_t doc_count, query_len; } pm_gpu_hash_params_t;
typedef struct { uint64_t hash; uint32_t tool_index, pad; } pm_gpu_tool_slot_t;
typedef struct { uint64_t mask; uint32_t count, pad; } pm_gpu_route_params_t;
struct pm_metal_buf { id mtl_buf; size_t len; };

enum {
    S_CONTENTS = 0, S_LENGTH, S_GPUADDR, S_NEWBUF, S_NEWBUFNOCOPY,
    S_CMDBUF_UNRET, S_COMP_ENC, S_SET_PSO, S_SET_BUF, S_DISPATCH,
    S_END_ENC, S_COMMIT, S_WAIT_COMP, S_RESET, S_BEGIN_CB,
    S_END_CB, S_USE_RSET, S_ADD_RSET, S_REM_RSET, S_ADD_ALLOC,
    S_REM_ALLOC, S_REQ_RES, S_END_RES, S_SET_ADDR, S_SET_ARGTBL,
    S_COMMIT_CNT, S_SIG_EV, S_WAIT_EV, S_RELEASE, S_NEW,
    S_NEW_Q3, S_STR_UTF8, S_NEW_LIB, S_NEW_FN, S_NEW_PSO,
    S_SUP_FAM, S_RESP_SEL, S_NEW_Q4, S_NEW_ALLOC, S_NEW_CB,
    S_SET_MAXBIND, S_NEW_ARGTBL, S_SET_INITCAP, S_NEW_RSET, S_NEW_EV,
    S_NAME, S_UTF8, S_COUNT
};

enum { C_NSSTR = 0, C_ARGTBL, C_RSET, C_COUNT };
enum { K_GREP = 0, K_MULTI, K_HASH, K_REDUCE, K_ROUTE, K_COUNT };

typedef struct {
    bool initialized, available, metal4_active;
    char *blob;
    const char *cls_names[C_COUNT];
    const char *kern_names[K_COUNT];
    id device, queue3, library, pso[K_COUNT], bufs[7];
    id queue4, alloc4, cmdbuf4, argtable4, rset4, event4;
    uint64_t event_val;
    SEL sel[S_COUNT];
    pm_metal_info_t info;
} pm_metal_ctx_t;

static pm_metal_ctx_t g_metal;

__attribute__((noinline))
static uintptr_t m0(id o, int s) { return ((uintptr_t (*)(id, SEL))objc_msgSend)(o, g_metal.sel[s]); }
__attribute__((noinline))
static uintptr_t m1(id o, int s, uintptr_t a) { return ((uintptr_t (*)(id, SEL, uintptr_t))objc_msgSend)(o, g_metal.sel[s], a); }
__attribute__((noinline))
static uintptr_t m2(id o, int s, uintptr_t a, uintptr_t b) { return ((uintptr_t (*)(id, SEL, uintptr_t, uintptr_t))objc_msgSend)(o, g_metal.sel[s], a, b); }
__attribute__((noinline))
static uintptr_t m3(id o, int s, uintptr_t a, uintptr_t b, uintptr_t c) { return ((uintptr_t (*)(id, SEL, uintptr_t, uintptr_t, uintptr_t))objc_msgSend)(o, g_metal.sel[s], a, b, c); }

#define M0(o, s)             m0((id)(o), (s))
#define M1(o, s, a)          m1((id)(o), (s), (uintptr_t)(a))
#define M2(o, s, a, b)       m2((id)(o), (s), (uintptr_t)(a), (uintptr_t)(b))
#define M3(o, s, a, b, c)    m3((id)(o), (s), (uintptr_t)(a), (uintptr_t)(b), (uintptr_t)(c))
#define M4(o, s, a, b, c, d) ((uintptr_t (*)(id, SEL, uintptr_t, uintptr_t, uintptr_t, uintptr_t))objc_msgSend)((id)(o), g_metal.sel[s], (uintptr_t)(a), (uintptr_t)(b), (uintptr_t)(c), (uintptr_t)(d))

static void *buf_contents(id b) { return (void *)M0(b, S_CONTENTS); }
static void obj_release(id o) { if (o) M0(o, S_RELEASE); }
static id make_nsstr(const char *s) { return (id)M1(objc_getClass(g_metal.cls_names[C_NSSTR]), S_STR_UTF8, s); }

static void rset_add_and_commit(id rset, id alloc) {
    M1(rset, S_ADD_ALLOC, alloc);
    M0(rset, S_COMMIT);
    M0(rset, S_REQ_RES);
}

static id ensure_slot_buf(int slot_idx, size_t min_bytes) {
    if (min_bytes < 4096) min_bytes = 4096;
    id cur = g_metal.bufs[slot_idx];
    if (cur && (size_t)M0(cur, S_LENGTH) >= min_bytes) return cur;
    size_t sz = 4096;
    while (sz < min_bytes) sz <<= 1;
    id nb = (id)M2(g_metal.device, S_NEWBUF, sz, 0);
    if (!nb) return NULL;
    if (g_metal.metal4_active) {
        if (cur) M1(g_metal.rset4, S_REM_ALLOC, cur);
        rset_add_and_commit(g_metal.rset4, nb);
    }
    obj_release(cur);
    g_metal.bufs[slot_idx] = nb;
    return nb;
}

static id map_or_copy_corpus(const uint8_t *ptr, size_t len, id *transient_out) {
    *transient_out = NULL;
    if (len > 0 && (((uintptr_t)ptr | len) & 16383u) == 0) {
        id b = (id)M4(g_metal.device, S_NEWBUFNOCOPY, ptr, len, 0, NULL);
        if (b) { *transient_out = b; return b; }
    }
    id b = ensure_slot_buf(0, len ? len : 16);
    if (b && len > 0) memcpy(buf_contents(b), ptr, len);
    return b;
}

static id get_pso(int kidx) {
    if (g_metal.pso[kidx]) return g_metal.pso[kidx];
    void *pool = objc_autoreleasePoolPush();
    id fn = (id)M1(g_metal.library, S_NEW_FN, make_nsstr(g_metal.kern_names[kidx]));
    if (fn) {
        id err = NULL;
        g_metal.pso[kidx] = (id)M2(g_metal.device, S_NEW_PSO, fn, &err);
        obj_release(fn);
    }
    objc_autoreleasePoolPop(pool);
    return g_metal.pso[kidx];
}

static id new_m4_obj(int cidx, int set_sel, unsigned long val, int make_sel) {
    Class cls = objc_getClass(g_metal.cls_names[cidx]);
    if (!cls) return NULL;
    id desc = (id)M0(cls, S_NEW);
    M1(desc, set_sel, val);
    id err = NULL;
    id obj = (id)M2(g_metal.device, make_sel, desc, &err);
    obj_release(desc);
    return obj;
}

__attribute__((noinline))
static int dispatch_compute(int kidx, const id *bufs, size_t buf_count, uint32_t num_tg, id transient) {
    id pso = get_pso(kidx);
    if (!pso) return -1;
    pm_mtl_size_t grid = { num_tg, 1, 1 }, tg = { 256, 1, 1 };
    void *pool = objc_autoreleasePoolPush();
    bool m4 = g_metal.metal4_active;
    id tr = NULL, cb = NULL, enc = NULL;
    if (m4) {
        if (transient) {
            tr = new_m4_obj(C_RSET, S_SET_INITCAP, 1, S_NEW_RSET);
            if (tr) { rset_add_and_commit(tr, transient); M1(g_metal.queue4, S_ADD_RSET, tr); }
        }
        M0(g_metal.alloc4, S_RESET);
        M1(g_metal.cmdbuf4, S_BEGIN_CB, g_metal.alloc4);
        M1(g_metal.cmdbuf4, S_USE_RSET, g_metal.rset4);
        if (tr) M1(g_metal.cmdbuf4, S_USE_RSET, tr);
        for (size_t i = 0; i < buf_count; i++) M2(g_metal.argtable4, S_SET_ADDR, M0(bufs[i], S_GPUADDR), i);
        enc = (id)M0(g_metal.cmdbuf4, S_COMP_ENC);
        M1(enc, S_SET_ARGTBL, g_metal.argtable4);
    } else {
        cb = (id)M0(g_metal.queue3, S_CMDBUF_UNRET);
        enc = (id)M0(cb, S_COMP_ENC);
        for (size_t i = 0; i < buf_count; i++) M3(enc, S_SET_BUF, bufs[i], 0, i);
    }
    M1(enc, S_SET_PSO, pso);
    ((void (*)(id, SEL, pm_mtl_size_t, pm_mtl_size_t))objc_msgSend)(enc, g_metal.sel[S_DISPATCH], grid, tg);
    M0(enc, S_END_ENC);
    if (m4) {
        M0(g_metal.cmdbuf4, S_END_CB);
        M2(g_metal.queue4, S_COMMIT_CNT, &g_metal.cmdbuf4, 1);
        M2(g_metal.queue4, S_SIG_EV, g_metal.event4, ++g_metal.event_val);
        M2(g_metal.event4, S_WAIT_EV, g_metal.event_val, 5000);
        if (tr) { M1(g_metal.queue4, S_REM_RSET, tr); M0(tr, S_END_RES); obj_release(tr); }
    } else {
        M0(cb, S_COMMIT);
        M0(cb, S_WAIT_COMP);
    }
    objc_autoreleasePoolPop(pool);
    return 0;
}

__attribute__((noinline))
int pm_metal_init(pm_metal_info_t *info_out) {
    if (g_metal.initialized) goto done;
    g_metal.initialized = true;

    uLongf raw_len = (uLongf)pm_metal_blob_raw_len;
    g_metal.blob = (char *)malloc((size_t)raw_len);
    if (!g_metal.blob || uncompress((Bytef *)g_metal.blob, &raw_len, pm_metal_blob_z, (uLong)sizeof(pm_metal_blob_z)) != Z_OK) goto done;
    const char *sp = g_metal.blob;
    for (int i = 0; i < S_COUNT; i++) { g_metal.sel[i] = sel_registerName(sp); sp += strlen(sp) + 1; }
    for (int i = 0; i < C_COUNT; i++) { g_metal.cls_names[i] = sp; sp += strlen(sp) + 1; }
    for (int i = 0; i < K_COUNT; i++) { g_metal.kern_names[i] = sp; sp += strlen(sp) + 1; }

    void *pool = objc_autoreleasePoolPush();
    g_metal.device = MTLCreateSystemDefaultDevice();
    if (!g_metal.device || !(g_metal.queue3 = (id)M0(g_metal.device, S_NEW_Q3))) goto pop_done;
    id err = NULL;
    g_metal.library = (id)M3(g_metal.device, S_NEW_LIB, make_nsstr(sp), NULL, &err);
    if (!g_metal.library || !get_pso(K_GREP)) goto pop_done;

    if ((M1(g_metal.device, S_RESP_SEL, g_metal.sel[S_NEW_Q4]) & 1) && (M1(g_metal.device, S_SUP_FAM, 5002) & 1)) {
        static const uint8_t m4s[4] = { S_NEW_Q4, S_NEW_ALLOC, S_NEW_CB, S_NEW_EV };
        id *m4d[4] = { &g_metal.queue4, &g_metal.alloc4, &g_metal.cmdbuf4, &g_metal.event4 };
        for (int i = 0; i < 4; i++) *m4d[i] = (id)M0(g_metal.device, m4s[i]);
        g_metal.argtable4 = new_m4_obj(C_ARGTBL, S_SET_MAXBIND, 8, S_NEW_ARGTBL);
        g_metal.rset4 = new_m4_obj(C_RSET, S_SET_INITCAP, 16, S_NEW_RSET);
        if (g_metal.queue4 && g_metal.alloc4 && g_metal.cmdbuf4 && g_metal.argtable4 && g_metal.rset4 && g_metal.event4) {
            M0(g_metal.rset4, S_COMMIT);
            M0(g_metal.rset4, S_REQ_RES);
            M1(g_metal.queue4, S_ADD_RSET, g_metal.rset4);
            g_metal.metal4_active = true;
        }
    }

    g_metal.available = g_metal.info.available = true;
    g_metal.info.metal4_active = g_metal.metal4_active;
    const char *utf8 = (const char *)M0(M0(g_metal.device, S_NAME), S_UTF8);
    if (utf8) strncpy(g_metal.info.device_name, utf8, sizeof(g_metal.info.device_name) - 1);
    g_metal.info.max_threads_per_tg = 1024;
pop_done:
    objc_autoreleasePoolPop(pool);
done:
    if (info_out) *info_out = g_metal.info;
    return g_metal.available ? 0 : -1;
}

void pm_metal_shutdown(void) {
    if (!g_metal.initialized) return;
    if (g_metal.rset4) {
        if (g_metal.queue4) M1(g_metal.queue4, S_REM_RSET, g_metal.rset4);
        M0(g_metal.rset4, S_END_RES);
    }
    id *ptrs[] = { &g_metal.rset4, &g_metal.argtable4, &g_metal.cmdbuf4, &g_metal.alloc4, &g_metal.queue4, &g_metal.event4, &g_metal.library, &g_metal.queue3, &g_metal.device };
    for (size_t i = 0; i < sizeof(ptrs) / sizeof(ptrs[0]); i++) obj_release(*ptrs[i]);
    for (int i = 0; i < 7; i++) obj_release(g_metal.bufs[i]);
    for (int i = 0; i < K_COUNT; i++) obj_release(g_metal.pso[i]);
    free(g_metal.blob);
    memset(&g_metal, 0, sizeof(g_metal));
}

bool pm_metal_is_available(void) { return g_metal.available; }
void pm_metal_get_info(pm_metal_info_t *info_out) { if (info_out) *info_out = g_metal.info; }

pm_metal_buf_t *pm_metal_buf_create(size_t bytes) {
    if (!g_metal.available) return NULL;
    if (bytes < 4096) bytes = 4096;
    id mb = (id)M2(g_metal.device, S_NEWBUF, bytes, 0);
    if (!mb) return NULL;
    if (g_metal.metal4_active) rset_add_and_commit(g_metal.rset4, mb);
    pm_metal_buf_t *b = (pm_metal_buf_t *)calloc(1, sizeof(*b));
    b->mtl_buf = mb;
    b->len = bytes;
    return b;
}

void *pm_metal_buf_data(pm_metal_buf_t *buf) { return (buf && buf->mtl_buf) ? buf_contents(buf->mtl_buf) : NULL; }

void pm_metal_buf_destroy(pm_metal_buf_t *buf) {
    if (!buf) return;
    if (g_metal.metal4_active && buf->mtl_buf) { M1(g_metal.rset4, S_REM_ALLOC, buf->mtl_buf); M0(g_metal.rset4, S_COMMIT); }
    obj_release(buf->mtl_buf);
    free(buf);
}

static int run_grep_dispatch(int kidx, id b_corpus, id transient, id b_pat, id b_params, uint32_t span_bytes, pm_gpu_match_t *out_matches, size_t max_matches, size_t *out_count) {
    id b_cnt = ensure_slot_buf(3, 4), b_out = ensure_slot_buf(4, (max_matches ? max_matches : 1) * sizeof(pm_gpu_match_t));
    uint32_t *cp = (uint32_t *)buf_contents(b_cnt);
    *cp = 0;
    uint32_t threads = (((span_bytes + 15u) >> 4) + 3u) >> 2;
    id bufs[5] = { b_corpus, b_pat, b_params, b_cnt, b_out };
    dispatch_compute(kidx, bufs, 5, ((threads ? threads : 1u) + 255u) >> 8, transient);
    uint32_t found = *cp;
    size_t copy_n = found < max_matches ? found : max_matches;
    if (out_matches && copy_n) memcpy(out_matches, buf_contents(b_out), copy_n * sizeof(pm_gpu_match_t));
    if (out_count) *out_count = found;
    return 0;
}

static int run_grep_on_buf(id b_corpus, id transient, size_t corpus_len, const uint8_t *pattern, size_t pattern_len, bool ignore_case, pm_gpu_match_t *out_matches, size_t max_matches, size_t *out_count) {
    id b_pat = ensure_slot_buf(1, pattern_len), b_params = ensure_slot_buf(2, sizeof(pm_gpu_grep_params_t));
    memcpy(buf_contents(b_pat), pattern, pattern_len);
    *(pm_gpu_grep_params_t *)buf_contents(b_params) = (pm_gpu_grep_params_t){ (uint32_t)corpus_len, (uint32_t)pattern_len, ignore_case, (uint32_t)max_matches, 64u };
    return run_grep_dispatch(K_GREP, b_corpus, transient, b_pat, b_params, (uint32_t)(corpus_len - pattern_len + 1), out_matches, max_matches, out_count);
}

int pm_metal_grep_resident(pm_metal_buf_t *corpus_buf, size_t corpus_len, const uint8_t *pattern, size_t pattern_len, bool ignore_case, pm_gpu_match_t *out_matches, size_t max_matches, size_t *out_count) {
    if (!g_metal.available || !corpus_buf || !corpus_buf->mtl_buf) return -1;
    if (!pattern_len || pattern_len > corpus_len) { if (out_count) *out_count = 0; return 0; }
    return run_grep_on_buf(corpus_buf->mtl_buf, NULL, corpus_len, pattern, pattern_len, ignore_case, out_matches, max_matches, out_count);
}

__attribute__((noinline))
int pm_metal_grep_scan(const uint8_t *corpus, size_t corpus_len, const uint8_t *pattern, size_t pattern_len, bool ignore_case, pm_gpu_match_t *out_matches, size_t max_matches, size_t *out_count) {
    if (!g_metal.available) return -1;
    if (!pattern_len || pattern_len > corpus_len) { if (out_count) *out_count = 0; return 0; }
    id transient = NULL;
    id b_corpus = map_or_copy_corpus(corpus, corpus_len, &transient);
    int rc = run_grep_on_buf(b_corpus, transient, corpus_len, pattern, pattern_len, ignore_case, out_matches, max_matches, out_count);
    obj_release(transient);
    return rc;
}

int pm_metal_multi_grep_resident(pm_metal_buf_t *corpus_buf, size_t corpus_len, const uint8_t *const *patterns, const uint32_t *pat_lens, size_t pat_count, bool ignore_case, pm_gpu_match_t *out_matches, size_t max_matches, size_t *out_count) {
    if (!g_metal.available || !corpus_buf || !corpus_buf->mtl_buf) return -1;
    if (!pat_count || pat_count > 8 || !corpus_len) { if (out_count) *out_count = 0; return 0; }
    pm_gpu_multi_grep_params_t p;
    memset(&p, 0, sizeof(p));
    p.corpus_len = (uint32_t)corpus_len;
    p.pat_count = (uint32_t)pat_count;
    p.ignore_case = ignore_case ? 1u : 0u;
    p.max_matches = (uint32_t)max_matches;
    size_t total = 0;
    for (size_t i = 0; i < pat_count; i++) {
        p.pat_offsets[i] = (uint32_t)total;
        p.pat_lens[i] = pat_lens[i];
        uint8_t b0 = pat_lens[i] ? patterns[i][0] : 0;
        if (ignore_case) b0 |= 0x20u;
        p.p0_packed[i] = (uint32_t)b0 * 0x01010101u;
        total += pat_lens[i];
    }
    id b_pats = ensure_slot_buf(1, total ? total : 16), b_params = ensure_slot_buf(2, sizeof(p));
    uint8_t *dst = (uint8_t *)buf_contents(b_pats);
    for (size_t i = 0; i < pat_count; i++) if (pat_lens[i]) memcpy(dst + p.pat_offsets[i], patterns[i], pat_lens[i]);
    memcpy(buf_contents(b_params), &p, sizeof(p));
    return run_grep_dispatch(K_MULTI, corpus_buf->mtl_buf, NULL, b_pats, b_params, (uint32_t)corpus_len, out_matches, max_matches, out_count);
}

int pm_metal_batch_hash_score(const uint8_t *corpus, const uint32_t *doc_offsets, const uint32_t *doc_lengths, size_t doc_count, const uint8_t *query, size_t query_len, uint64_t *out_hashes, uint32_t *out_scores) {
    if (!g_metal.available) return -1;
    if (!doc_count) return 0;
    size_t total_bytes = 0;
    for (size_t i = 0; i < doc_count; i++) {
        size_t end = (size_t)doc_offsets[i] + (size_t)doc_lengths[i];
        if (end > total_bytes) total_bytes = end;
    }
    id transient = NULL;
    id b_corpus = map_or_copy_corpus(corpus, total_bytes, &transient);
    id b_offs = ensure_slot_buf(1, doc_count * 4), b_lens = ensure_slot_buf(2, doc_count * 4);
    id b_query = ensure_slot_buf(3, query_len ? query_len : 16), b_params = ensure_slot_buf(4, sizeof(pm_gpu_hash_params_t));
    id b_hashes = ensure_slot_buf(5, doc_count * 8), b_scores = ensure_slot_buf(6, doc_count * 4);
    memcpy(buf_contents(b_offs), doc_offsets, doc_count * 4);
    memcpy(buf_contents(b_lens), doc_lengths, doc_count * 4);
    if (query_len) memcpy(buf_contents(b_query), query, query_len);
    pm_gpu_hash_params_t p = { (uint32_t)doc_count, (uint32_t)query_len };
    memcpy(buf_contents(b_params), &p, sizeof(p));
    id bufs[7] = { b_corpus, b_offs, b_lens, b_query, b_params, b_hashes, b_scores };
    dispatch_compute(K_HASH, bufs, 7, (uint32_t)((doc_count + 255u) >> 8), transient);
    if (out_hashes) memcpy(out_hashes, buf_contents(b_hashes), doc_count * 8);
    if (out_scores) memcpy(out_scores, buf_contents(b_scores), doc_count * 4);
    obj_release(transient);
    return 0;
}

int pm_metal_subagent_reduce(const pm_gpu_subagent_slot_t *slots, size_t count, pm_gpu_subagent_summary_t *out_summary) {
    if (!g_metal.available || !out_summary) return -1;
    memset(out_summary, 0, sizeof(*out_summary));
    if (!count) return 0;
    uint32_t num_tg = (uint32_t)((count + 255u) >> 8), cnt32 = (uint32_t)count;
    id b_slots = ensure_slot_buf(0, count * sizeof(*slots)), b_cnt = ensure_slot_buf(1, 4), b_parts = ensure_slot_buf(2, num_tg * sizeof(*out_summary));
    memcpy(buf_contents(b_slots), slots, count * sizeof(*slots));
    memcpy(buf_contents(b_cnt), &cnt32, 4);
    id bufs[3] = { b_slots, b_cnt, b_parts };
    dispatch_compute(K_REDUCE, bufs, 3, num_tg, NULL);
    const pm_gpu_subagent_summary_t *parts = (const pm_gpu_subagent_summary_t *)buf_contents(b_parts);
    for (uint32_t i = 0; i < num_tg; i++) {
        out_summary->total_completed += parts[i].total_completed;
        out_summary->total_failed += parts[i].total_failed;
        out_summary->total_aborted += parts[i].total_aborted;
        out_summary->total_running += parts[i].total_running;
        out_summary->total_tokens += parts[i].total_tokens;
        out_summary->total_tool_calls += parts[i].total_tool_calls;
        if (parts[i].max_latency_ticks > out_summary->max_latency_ticks) out_summary->max_latency_ticks = parts[i].max_latency_ticks;
    }
    return 0;
}

int pm_metal_batch_route(const pm_tool_table_t *table, const uint64_t *hashes, size_t count, int32_t *out_indices) {
    if (!g_metal.available || !table || !table->slots) return -1;
    if (!count) return 0;
    size_t sc = (size_t)table->mask + 1u;
    id b_table = ensure_slot_buf(0, sc * sizeof(pm_gpu_tool_slot_t)), b_params = ensure_slot_buf(1, sizeof(pm_gpu_route_params_t));
    id b_hashes = ensure_slot_buf(2, count * 8), b_out = ensure_slot_buf(3, count * 4);
    pm_gpu_tool_slot_t *gs = (pm_gpu_tool_slot_t *)buf_contents(b_table);
    for (size_t i = 0; i < sc; i++) gs[i] = (pm_gpu_tool_slot_t){ table->slots[i].hash, table->slots[i].tool_index, 0 };
    pm_gpu_route_params_t rp = { table->mask, (uint32_t)count, 0 };
    memcpy(buf_contents(b_params), &rp, sizeof(rp));
    memcpy(buf_contents(b_hashes), hashes, count * 8);
    id bufs[4] = { b_table, b_params, b_hashes, b_out };
    dispatch_compute(K_ROUTE, bufs, 4, (uint32_t)((count + 255u) >> 8), NULL);
    memcpy(out_indices, buf_contents(b_out), count * 4);
    return 0;
}
