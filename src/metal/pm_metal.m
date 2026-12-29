#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include "pi_metal.h"
#include "pm_kernels_src.h"
#include <string.h>
#include <unistd.h>

#if defined(__MAC_OS_X_VERSION_MAX_ALLOWED) && __MAC_OS_X_VERSION_MAX_ALLOWED >= 260000
#define PM_HAS_METAL4_SDK 1
#else
#define PM_HAS_METAL4_SDK 0
#endif

typedef struct {
    uint32_t corpus_len;
    uint32_t pattern_len;
    uint32_t ignore_case;
    uint32_t max_matches;
    uint32_t chunk_bytes;
} pm_gpu_grep_params_t;

typedef struct {
    uint32_t doc_count;
    uint32_t query_len;
} pm_gpu_hash_params_t;

typedef struct {
    uint64_t hash;
    uint32_t tool_index;
    uint32_t pad;
} pm_gpu_tool_slot_t;

typedef struct {
    uint64_t mask;
    uint32_t count;
    uint32_t pad;
} pm_gpu_route_params_t;

typedef struct {
    bool initialized;
    bool available;
    bool metal4_active;
    size_t page_size;
    id<MTLDevice> device;
    id<MTLCommandQueue> queue3;
    id<MTLLibrary> library;
    id<MTLComputePipelineState> pso_grep;
    id<MTLComputePipelineState> pso_hash;
    id<MTLComputePipelineState> pso_reduce;
    id<MTLComputePipelineState> pso_route;
    id<MTLBuffer> buf_a;
    id<MTLBuffer> buf_b;
    id<MTLBuffer> buf_c;
    id<MTLBuffer> buf_d;
    id<MTLBuffer> buf_e;
    id<MTLBuffer> buf_f;
    id<MTLBuffer> buf_g;
#if PM_HAS_METAL4_SDK
    id<MTL4CommandQueue> queue4 API_AVAILABLE(macos(26.0));
    id<MTL4CommandAllocator> alloc4 API_AVAILABLE(macos(26.0));
    id<MTL4CommandBuffer> cmdbuf4 API_AVAILABLE(macos(26.0));
    id<MTL4ArgumentTable> argtable4 API_AVAILABLE(macos(26.0));
    id<MTLResidencySet> rset4 API_AVAILABLE(macos(15.0));
    id<MTLSharedEvent> event4;
    uint64_t event_val;
#endif
    pm_metal_info_t info;
} pm_metal_ctx_t;

static pm_metal_ctx_t g_metal;

static id<MTLBuffer> ensure_buffer(__strong id<MTLBuffer> *slot, size_t min_bytes) {
    if (min_bytes < 4096) min_bytes = 4096;
    if (*slot && [*slot length] >= min_bytes) {
        return *slot;
    }
    size_t alloc_bytes = 4096;
    while (alloc_bytes < min_bytes) alloc_bytes <<= 1;
    id<MTLBuffer> nb = [g_metal.device newBufferWithLength:alloc_bytes options:MTLResourceStorageModeShared];
    *slot = nb;
#if PM_HAS_METAL4_SDK
    if (g_metal.metal4_active && nb) {
        if (@available(macOS 26.0, *)) {
            [g_metal.rset4 addAllocation:nb];
            [g_metal.rset4 commit];
            [g_metal.rset4 requestResidency];
        }
    }
#endif
    return nb;
}

static int dispatch_compute(
    id<MTLComputePipelineState> pso,
    id<MTLBuffer> const *bufs,
    size_t buf_count,
    MTLSize grid,
    MTLSize tg,
    id<MTLBuffer> transient_buf)
{
#if PM_HAS_METAL4_SDK
    if (g_metal.metal4_active) {
        if (@available(macOS 26.0, *)) {
            @autoreleasepool {
                id<MTLResidencySet> temp_rset = nil;
                if (transient_buf) {
                    MTLResidencySetDescriptor *rdesc = [MTLResidencySetDescriptor new];
                    rdesc.initialCapacity = 1;
                    NSError *rerr = nil;
                    temp_rset = [g_metal.device newResidencySetWithDescriptor:rdesc error:&rerr];
                    if (temp_rset) {
                        [temp_rset addAllocation:transient_buf];
                        [temp_rset commit];
                        [temp_rset requestResidency];
                        [g_metal.queue4 addResidencySet:temp_rset];
                    }
                }
                [g_metal.alloc4 reset];
                [g_metal.cmdbuf4 beginCommandBufferWithAllocator:g_metal.alloc4];
                [g_metal.cmdbuf4 useResidencySet:g_metal.rset4];
                if (temp_rset) [g_metal.cmdbuf4 useResidencySet:temp_rset];
                for (size_t i = 0; i < buf_count; i++) {
                    [g_metal.argtable4 setAddress:bufs[i].gpuAddress atIndex:(NSUInteger)i];
                }
                id<MTL4ComputeCommandEncoder> enc = [g_metal.cmdbuf4 computeCommandEncoder];
                [enc setComputePipelineState:pso];
                [enc setArgumentTable:g_metal.argtable4];
                [enc dispatchThreadgroups:grid threadsPerThreadgroup:tg];
                [enc endEncoding];
                [g_metal.cmdbuf4 endCommandBuffer];
                id<MTL4CommandBuffer> cbs[1] = { g_metal.cmdbuf4 };
                [g_metal.queue4 commit:cbs count:1];
                g_metal.event_val++;
                [g_metal.queue4 signalEvent:g_metal.event4 value:g_metal.event_val];
                [g_metal.event4 waitUntilSignaledValue:g_metal.event_val timeoutMS:5000];
                if (temp_rset) {
                    [g_metal.queue4 removeResidencySet:temp_rset];
                    [temp_rset endResidency];
                }
            }
            return 0;
        }
    }
#endif
    (void)transient_buf;
    @autoreleasepool {
        id<MTLCommandBuffer> cb = [g_metal.queue3 commandBufferWithUnretainedReferences];
        id<MTLComputeCommandEncoder> enc = [cb computeCommandEncoder];
        [enc setComputePipelineState:pso];
        for (size_t i = 0; i < buf_count; i++) {
            [enc setBuffer:bufs[i] offset:0 atIndex:(NSUInteger)i];
        }
        [enc dispatchThreadgroups:grid threadsPerThreadgroup:tg];
        [enc endEncoding];
        [cb commit];
        [cb waitUntilCompleted];
    }
    return 0;
}

int pm_metal_init(pm_metal_info_t *info_out) {
    if (g_metal.initialized) {
        if (info_out) *info_out = g_metal.info;
        return g_metal.available ? 0 : -1;
    }
    memset(&g_metal.info, 0, sizeof(g_metal.info));
    g_metal.available = false;
    g_metal.metal4_active = false;
    g_metal.initialized = true;
    long ps = sysconf(_SC_PAGESIZE);
    g_metal.page_size = ps > 0 ? (size_t)ps : 16384u;

    @autoreleasepool {
        g_metal.device = MTLCreateSystemDefaultDevice();
        if (!g_metal.device) {
            if (info_out) *info_out = g_metal.info;
            return -1;
        }
        g_metal.queue3 = [g_metal.device newCommandQueue];
        if (!g_metal.queue3) {
            if (info_out) *info_out = g_metal.info;
            return -1;
        }

        NSString *src = [NSString stringWithUTF8String:(const char *)pm_kernels_metal_src];
        MTLCompileOptions *opts = [MTLCompileOptions new];
        NSError *err = nil;
        g_metal.library = [g_metal.device newLibraryWithSource:src options:opts error:&err];
        if (!g_metal.library) {
            if (err) fprintf(stderr, "pm_metal compile error: %s\n", [[err localizedDescription] UTF8String]);
            if (info_out) *info_out = g_metal.info;
            return -1;
        }

        id<MTLFunction> fn_grep = [g_metal.library newFunctionWithName:@"pm_gpu_grep_scan"];
        id<MTLFunction> fn_hash = [g_metal.library newFunctionWithName:@"pm_gpu_batch_hash_score"];
        id<MTLFunction> fn_reduce = [g_metal.library newFunctionWithName:@"pm_gpu_subagent_reduce"];
        id<MTLFunction> fn_route = [g_metal.library newFunctionWithName:@"pm_gpu_batch_route"];
        if (!fn_grep || !fn_hash || !fn_reduce || !fn_route) {
            if (info_out) *info_out = g_metal.info;
            return -1;
        }

        g_metal.pso_grep = [g_metal.device newComputePipelineStateWithFunction:fn_grep error:&err];
        g_metal.pso_hash = [g_metal.device newComputePipelineStateWithFunction:fn_hash error:&err];
        g_metal.pso_reduce = [g_metal.device newComputePipelineStateWithFunction:fn_reduce error:&err];
        g_metal.pso_route = [g_metal.device newComputePipelineStateWithFunction:fn_route error:&err];
        if (!g_metal.pso_grep || !g_metal.pso_hash || !g_metal.pso_reduce || !g_metal.pso_route) {
            if (info_out) *info_out = g_metal.info;
            return -1;
        }

#if PM_HAS_METAL4_SDK
        if (@available(macOS 26.0, *)) {
            if ([g_metal.device supportsFamily:MTLGPUFamilyMetal4]) {
                g_metal.queue4 = [g_metal.device newMTL4CommandQueue];
                g_metal.alloc4 = [g_metal.device newCommandAllocator];
                g_metal.cmdbuf4 = [g_metal.device newCommandBuffer];
                MTL4ArgumentTableDescriptor *adesc = [MTL4ArgumentTableDescriptor new];
                adesc.maxBufferBindCount = 8;
                NSError *aerr = nil;
                g_metal.argtable4 = [g_metal.device newArgumentTableWithDescriptor:adesc error:&aerr];
                MTLResidencySetDescriptor *rdesc = [MTLResidencySetDescriptor new];
                rdesc.initialCapacity = 16;
                NSError *rerr = nil;
                g_metal.rset4 = [g_metal.device newResidencySetWithDescriptor:rdesc error:&rerr];
                g_metal.event4 = [g_metal.device newSharedEvent];
                if (g_metal.queue4 && g_metal.alloc4 && g_metal.cmdbuf4 && g_metal.argtable4 && g_metal.rset4 && g_metal.event4) {
                    [g_metal.rset4 commit];
                    [g_metal.rset4 requestResidency];
                    [g_metal.queue4 addResidencySet:g_metal.rset4];
                    g_metal.metal4_active = true;
                }
            }
        }
#endif

        g_metal.available = true;
        g_metal.info.available = true;
        g_metal.info.metal4_active = g_metal.metal4_active;
        const char *dev_name = [[g_metal.device name] UTF8String];
        if (dev_name) {
            strncpy(g_metal.info.device_name, dev_name, sizeof(g_metal.info.device_name) - 1);
        }
        g_metal.info.max_threads_per_tg = (uint32_t)g_metal.pso_grep.maxTotalThreadsPerThreadgroup;
        g_metal.info.recommended_working_set = g_metal.device.recommendedMaxWorkingSetSize;
    }

    if (info_out) *info_out = g_metal.info;
    return 0;
}

void pm_metal_shutdown(void) {
    if (!g_metal.initialized) return;
#if PM_HAS_METAL4_SDK
    if (@available(macOS 26.0, *)) {
        if (g_metal.rset4) {
            if (g_metal.queue4) [g_metal.queue4 removeResidencySet:g_metal.rset4];
            [g_metal.rset4 endResidency];
        }
        g_metal.rset4 = nil;
        g_metal.argtable4 = nil;
        g_metal.cmdbuf4 = nil;
        g_metal.alloc4 = nil;
        g_metal.queue4 = nil;
        g_metal.event4 = nil;
    }
#endif
    g_metal.buf_a = nil;
    g_metal.buf_b = nil;
    g_metal.buf_c = nil;
    g_metal.buf_d = nil;
    g_metal.buf_e = nil;
    g_metal.buf_f = nil;
    g_metal.buf_g = nil;
    g_metal.pso_grep = nil;
    g_metal.pso_hash = nil;
    g_metal.pso_reduce = nil;
    g_metal.pso_route = nil;
    g_metal.library = nil;
    g_metal.queue3 = nil;
    g_metal.device = nil;
    g_metal.available = false;
    g_metal.initialized = false;
}

bool pm_metal_is_available(void) {
    return g_metal.available;
}

void pm_metal_get_info(pm_metal_info_t *info_out) {
    if (info_out) *info_out = g_metal.info;
}

struct pm_metal_buf {
    id<MTLBuffer> mtl_buf;
    size_t len;
};

pm_metal_buf_t *pm_metal_buf_create(size_t bytes) {
    if (!g_metal.available) return NULL;
    if (bytes < 4096) bytes = 4096;
    id<MTLBuffer> mb = [g_metal.device newBufferWithLength:bytes options:MTLResourceStorageModeShared];
    if (!mb) return NULL;
#if PM_HAS_METAL4_SDK
    if (g_metal.metal4_active) {
        if (@available(macOS 26.0, *)) {
            [g_metal.rset4 addAllocation:mb];
            [g_metal.rset4 commit];
            [g_metal.rset4 requestResidency];
        }
    }
#endif
    pm_metal_buf_t *b = (pm_metal_buf_t *)calloc(1, sizeof(pm_metal_buf_t));
    b->mtl_buf = mb;
    b->len = bytes;
    return b;
}

void *pm_metal_buf_data(pm_metal_buf_t *buf) {
    return (buf && buf->mtl_buf) ? [buf->mtl_buf contents] : NULL;
}

void pm_metal_buf_destroy(pm_metal_buf_t *buf) {
    if (!buf) return;
#if PM_HAS_METAL4_SDK
    if (g_metal.metal4_active && buf->mtl_buf) {
        if (@available(macOS 26.0, *)) {
            [g_metal.rset4 removeAllocation:buf->mtl_buf];
            [g_metal.rset4 commit];
        }
    }
#endif
    buf->mtl_buf = nil;
    free(buf);
}

int pm_metal_grep_resident(
    pm_metal_buf_t *corpus_buf,
    size_t corpus_len,
    const uint8_t *pattern,
    size_t pattern_len,
    bool ignore_case,
    pm_gpu_match_t *out_matches,
    size_t max_matches,
    size_t *out_count)
{
    if (!g_metal.available || !corpus_buf || !corpus_buf->mtl_buf) return -1;
    if (pattern_len == 0 || pattern_len > corpus_len) {
        if (out_count) *out_count = 0;
        return 0;
    }

    @autoreleasepool {
        id<MTLBuffer> b_pat = ensure_buffer(&g_metal.buf_b, pattern_len);
        id<MTLBuffer> b_params = ensure_buffer(&g_metal.buf_c, sizeof(pm_gpu_grep_params_t));
        id<MTLBuffer> b_cnt = ensure_buffer(&g_metal.buf_d, sizeof(uint32_t));
        id<MTLBuffer> b_out = ensure_buffer(&g_metal.buf_e, (max_matches > 0 ? max_matches : 1) * sizeof(pm_gpu_match_t));

        memcpy([b_pat contents], pattern, pattern_len);
        pm_gpu_grep_params_t p = {
            (uint32_t)corpus_len,
            (uint32_t)pattern_len,
            ignore_case ? 1u : 0u,
            (uint32_t)max_matches,
            64u
        };
        memcpy([b_params contents], &p, sizeof(p));
        uint32_t zero = 0;
        memcpy([b_cnt contents], &zero, sizeof(zero));

        uint32_t total_positions = (uint32_t)(corpus_len - pattern_len + 1);
        uint32_t num_u4 = (total_positions + 15u) >> 4;
        uint32_t tg_w = 256u;
        uint32_t total_threads = (num_u4 + 3u) >> 2;
        if (total_threads < 1u) total_threads = 1u;
        uint32_t num_tg = (total_threads + tg_w - 1u) / tg_w;

        id<MTLBuffer> bufs[5] = { corpus_buf->mtl_buf, b_pat, b_params, b_cnt, b_out };
        dispatch_compute(g_metal.pso_grep, bufs, 5, MTLSizeMake(num_tg, 1, 1), MTLSizeMake(tg_w, 1, 1), nil);

        uint32_t found = 0;
        memcpy(&found, [b_cnt contents], sizeof(found));
        size_t copy_n = found < max_matches ? found : max_matches;
        if (out_matches && copy_n > 0) {
            memcpy(out_matches, [b_out contents], copy_n * sizeof(pm_gpu_match_t));
        }
        if (out_count) *out_count = found;
    }
    return 0;
}

int pm_metal_grep_scan(
    const uint8_t *corpus,
    size_t corpus_len,
    const uint8_t *pattern,
    size_t pattern_len,
    bool ignore_case,
    pm_gpu_match_t *out_matches,
    size_t max_matches,
    size_t *out_count)
{
    if (!g_metal.available) return -1;
    if (pattern_len == 0 || pattern_len > corpus_len) {
        if (out_count) *out_count = 0;
        return 0;
    }

    @autoreleasepool {
        id<MTLBuffer> b_corpus = nil;
        id<MTLBuffer> transient = nil;
        size_t pmask = g_metal.page_size - 1u;
        if ((((uintptr_t)corpus & pmask) == 0) && ((corpus_len & pmask) == 0) && corpus_len > 0) {
            b_corpus = [g_metal.device newBufferWithBytesNoCopy:(void *)corpus
                                                        length:corpus_len
                                                       options:MTLResourceStorageModeShared
                                                   deallocator:nil];
            transient = b_corpus;
        }
        if (!b_corpus) {
            b_corpus = ensure_buffer(&g_metal.buf_a, corpus_len);
            memcpy([b_corpus contents], corpus, corpus_len);
        }

        id<MTLBuffer> b_pat = ensure_buffer(&g_metal.buf_b, pattern_len);
        id<MTLBuffer> b_params = ensure_buffer(&g_metal.buf_c, sizeof(pm_gpu_grep_params_t));
        id<MTLBuffer> b_cnt = ensure_buffer(&g_metal.buf_d, sizeof(uint32_t));
        id<MTLBuffer> b_out = ensure_buffer(&g_metal.buf_e, (max_matches > 0 ? max_matches : 1) * sizeof(pm_gpu_match_t));

        memcpy([b_pat contents], pattern, pattern_len);
        uint32_t chunk_bytes = 64u;
        pm_gpu_grep_params_t p = {
            (uint32_t)corpus_len,
            (uint32_t)pattern_len,
            ignore_case ? 1u : 0u,
            (uint32_t)max_matches,
            chunk_bytes
        };
        memcpy([b_params contents], &p, sizeof(p));
        uint32_t zero = 0;
        memcpy([b_cnt contents], &zero, sizeof(zero));

        uint32_t total_positions = (uint32_t)(corpus_len - pattern_len + 1);
        uint32_t num_u4 = (total_positions + 15u) >> 4;
        uint32_t tg_w = 256u;
        uint32_t total_threads = (num_u4 + 3u) >> 2;
        if (total_threads < 1u) total_threads = 1u;
        uint32_t num_tg = (total_threads + tg_w - 1u) / tg_w;

        id<MTLBuffer> bufs[5] = { b_corpus, b_pat, b_params, b_cnt, b_out };
        dispatch_compute(g_metal.pso_grep, bufs, 5, MTLSizeMake(num_tg, 1, 1), MTLSizeMake(tg_w, 1, 1), transient);

        uint32_t found = 0;
        memcpy(&found, [b_cnt contents], sizeof(found));
        size_t copy_n = found < max_matches ? found : max_matches;
        if (out_matches && copy_n > 0) {
            memcpy(out_matches, [b_out contents], copy_n * sizeof(pm_gpu_match_t));
        }
        if (out_count) *out_count = found;
    }
    return 0;
}

int pm_metal_batch_hash_score(
    const uint8_t *corpus,
    const uint32_t *doc_offsets,
    const uint32_t *doc_lengths,
    size_t doc_count,
    const uint8_t *query,
    size_t query_len,
    uint64_t *out_hashes,
    uint32_t *out_scores)
{
    if (!g_metal.available) return -1;
    if (doc_count == 0) return 0;

    size_t total_bytes = 0;
    for (size_t i = 0; i < doc_count; i++) {
        size_t end = (size_t)doc_offsets[i] + (size_t)doc_lengths[i];
        if (end > total_bytes) total_bytes = end;
    }

    @autoreleasepool {
        id<MTLBuffer> b_corpus = nil;
        id<MTLBuffer> transient = nil;
        size_t pmask = g_metal.page_size - 1u;
        if (total_bytes > 0 && (((uintptr_t)corpus & pmask) == 0) && ((total_bytes & pmask) == 0)) {
            b_corpus = [g_metal.device newBufferWithBytesNoCopy:(void *)corpus
                                                        length:total_bytes
                                                       options:MTLResourceStorageModeShared
                                                   deallocator:nil];
            transient = b_corpus;
        }
        if (!b_corpus) {
            b_corpus = ensure_buffer(&g_metal.buf_a, total_bytes ? total_bytes : 16);
            if (total_bytes > 0) memcpy([b_corpus contents], corpus, total_bytes);
        }

        id<MTLBuffer> b_offs = ensure_buffer(&g_metal.buf_b, doc_count * sizeof(uint32_t));
        id<MTLBuffer> b_lens = ensure_buffer(&g_metal.buf_c, doc_count * sizeof(uint32_t));
        id<MTLBuffer> b_query = ensure_buffer(&g_metal.buf_d, query_len ? query_len : 16);
        id<MTLBuffer> b_params = ensure_buffer(&g_metal.buf_e, sizeof(pm_gpu_hash_params_t));
        id<MTLBuffer> b_hashes = ensure_buffer(&g_metal.buf_f, doc_count * sizeof(uint64_t));
        id<MTLBuffer> b_scores = ensure_buffer(&g_metal.buf_g, doc_count * sizeof(uint32_t));

        memcpy([b_offs contents], doc_offsets, doc_count * sizeof(uint32_t));
        memcpy([b_lens contents], doc_lengths, doc_count * sizeof(uint32_t));
        if (query_len > 0) memcpy([b_query contents], query, query_len);
        pm_gpu_hash_params_t p = { (uint32_t)doc_count, (uint32_t)query_len };
        memcpy([b_params contents], &p, sizeof(p));

        uint32_t tg_w = 256u;
        uint32_t num_tg = (uint32_t)((doc_count + tg_w - 1u) / tg_w);
        id<MTLBuffer> bufs[7] = { b_corpus, b_offs, b_lens, b_query, b_params, b_hashes, b_scores };
        dispatch_compute(g_metal.pso_hash, bufs, 7, MTLSizeMake(num_tg, 1, 1), MTLSizeMake(tg_w, 1, 1), transient);

        if (out_hashes) memcpy(out_hashes, [b_hashes contents], doc_count * sizeof(uint64_t));
        if (out_scores) memcpy(out_scores, [b_scores contents], doc_count * sizeof(uint32_t));
    }
    return 0;
}

int pm_metal_subagent_reduce(
    const pm_gpu_subagent_slot_t *slots,
    size_t count,
    pm_gpu_subagent_summary_t *out_summary)
{
    if (!g_metal.available || !out_summary) return -1;
    memset(out_summary, 0, sizeof(*out_summary));
    if (count == 0) return 0;

    uint32_t tg_w = 256u;
    uint32_t num_tg = (uint32_t)((count + tg_w - 1u) / tg_w);

    id<MTLBuffer> b_slots = ensure_buffer(&g_metal.buf_a, count * sizeof(pm_gpu_subagent_slot_t));
    id<MTLBuffer> b_cnt = ensure_buffer(&g_metal.buf_b, sizeof(uint32_t));
    id<MTLBuffer> b_parts = ensure_buffer(&g_metal.buf_c, num_tg * sizeof(pm_gpu_subagent_summary_t));

    memcpy([b_slots contents], slots, count * sizeof(pm_gpu_subagent_slot_t));
    uint32_t cnt32 = (uint32_t)count;
    memcpy([b_cnt contents], &cnt32, sizeof(cnt32));

    id<MTLBuffer> bufs[3] = { b_slots, b_cnt, b_parts };
    dispatch_compute(g_metal.pso_reduce, bufs, 3, MTLSizeMake(num_tg, 1, 1), MTLSizeMake(tg_w, 1, 1), nil);

    const pm_gpu_subagent_summary_t *parts = (const pm_gpu_subagent_summary_t *)[b_parts contents];
    for (uint32_t i = 0; i < num_tg; i++) {
        out_summary->total_completed += parts[i].total_completed;
        out_summary->total_failed += parts[i].total_failed;
        out_summary->total_aborted += parts[i].total_aborted;
        out_summary->total_running += parts[i].total_running;
        out_summary->total_tokens += parts[i].total_tokens;
        out_summary->total_tool_calls += parts[i].total_tool_calls;
        if (parts[i].max_latency_ticks > out_summary->max_latency_ticks) {
            out_summary->max_latency_ticks = parts[i].max_latency_ticks;
        }
    }
    return 0;
}

int pm_metal_batch_route(
    const pm_tool_table_t *table,
    const uint64_t *hashes,
    size_t count,
    int32_t *out_indices)
{
    if (!g_metal.available || !table || !table->slots) return -1;
    if (count == 0) return 0;

    size_t slot_count = (size_t)table->mask + 1u;
    id<MTLBuffer> b_table = ensure_buffer(&g_metal.buf_a, slot_count * sizeof(pm_gpu_tool_slot_t));
    id<MTLBuffer> b_params = ensure_buffer(&g_metal.buf_b, sizeof(pm_gpu_route_params_t));
    id<MTLBuffer> b_hashes = ensure_buffer(&g_metal.buf_c, count * sizeof(uint64_t));
    id<MTLBuffer> b_out = ensure_buffer(&g_metal.buf_d, count * sizeof(int32_t));

    pm_gpu_tool_slot_t *gpu_slots = (pm_gpu_tool_slot_t *)[b_table contents];
    for (size_t i = 0; i < slot_count; i++) {
        gpu_slots[i].hash = table->slots[i].hash;
        gpu_slots[i].tool_index = table->slots[i].tool_index;
        gpu_slots[i].pad = 0;
    }
    pm_gpu_route_params_t rp = { table->mask, (uint32_t)count, 0u };
    memcpy([b_params contents], &rp, sizeof(rp));
    memcpy([b_hashes contents], hashes, count * sizeof(uint64_t));

    uint32_t tg_w = 256u;
    uint32_t num_tg = (uint32_t)((count + tg_w - 1u) / tg_w);
    id<MTLBuffer> bufs[4] = { b_table, b_params, b_hashes, b_out };
    dispatch_compute(g_metal.pso_route, bufs, 4, MTLSizeMake(num_tg, 1, 1), MTLSizeMake(tg_w, 1, 1), nil);

    memcpy(out_indices, [b_out contents], count * sizeof(int32_t));
    return 0;
}
