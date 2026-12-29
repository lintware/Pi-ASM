#include <metal_stdlib>
using namespace metal;

struct GrepParams {
    uint corpus_len;
    uint pattern_len;
    uint ignore_case;
    uint max_matches;
    uint chunk_bytes;
};

struct GrepMatch {
    uint file_id;
    uint byte_offset;
};

static inline uchar ascii_lower(uchar c) {
    return (c >= 'A' && c <= 'Z') ? (uchar)(c | 0x20) : c;
}

static inline uint swar_has_byte(uint w, uint pat4) {
    uint x = w ^ pat4;
    return (x - 0x01010101u) & ~x & 0x80808080u;
}

kernel void pm_gpu_grep_scan(
    device const uchar *corpus [[buffer(0)]],
    device const uchar *pattern [[buffer(1)]],
    constant GrepParams &params [[buffer(2)]],
    device atomic_uint *match_count [[buffer(3)]],
    device GrepMatch *matches [[buffer(4)]],
    uint gid [[thread_position_in_grid]],
    uint grid_threads [[threads_per_grid]])
{
    uint plen = params.pattern_len;
    uint clen = params.corpus_len;
    if (plen == 0 || plen > clen) return;

    uint limit = clen - plen + 1;
    uint num_u4 = (limit + 15u) >> 4;
    uint last_off = plen - 1;
    uchar p0 = params.ignore_case ? ascii_lower(pattern[0]) : pattern[0];
    uchar plast = params.ignore_case ? ascii_lower(pattern[last_off]) : pattern[last_off];
    uint p0_4 = (uint)(params.ignore_case ? (p0 | 0x20u) : p0) * 0x01010101u;

    device const uint4 *corpus_u4 = (device const uint4 *)corpus;

    for (uint vidx = gid; vidx < num_u4; vidx += grid_threads) {
        uint base = vidx << 4;
        if (base + 16u <= clen) {
            uint4 v = corpus_u4[vidx];
            uint m0, m1, m2, m3;
            if (params.ignore_case) {
                m0 = swar_has_byte(v.x | 0x20202020u, p0_4);
                m1 = swar_has_byte(v.y | 0x20202020u, p0_4);
                m2 = swar_has_byte(v.z | 0x20202020u, p0_4);
                m3 = swar_has_byte(v.w | 0x20202020u, p0_4);
            } else {
                m0 = swar_has_byte(v.x, p0_4);
                m1 = swar_has_byte(v.y, p0_4);
                m2 = swar_has_byte(v.z, p0_4);
                m3 = swar_has_byte(v.w, p0_4);
            }
            if ((m0 | m1 | m2 | m3) == 0u) continue;
        }

        uint end = min(base + 16u, limit);
        if (params.ignore_case) {
            for (uint pos = base; pos < end; pos++) {
                if (ascii_lower(corpus[pos]) != p0) continue;
                if (plen > 1 && ascii_lower(corpus[pos + last_off]) != plast) continue;
                bool ok = true;
                for (uint j = 1; j < last_off; j++) {
                    if (ascii_lower(corpus[pos + j]) != ascii_lower(pattern[j])) {
                        ok = false;
                        break;
                    }
                }
                if (ok) {
                    uint idx = atomic_fetch_add_explicit(match_count, 1u, memory_order_relaxed);
                    if (idx < params.max_matches) {
                        matches[idx].file_id = 0u;
                        matches[idx].byte_offset = pos;
                    }
                }
            }
        } else {
            for (uint pos = base; pos < end; pos++) {
                if (corpus[pos] != p0) continue;
                if (plen > 1 && corpus[pos + last_off] != plast) continue;
                bool ok = true;
                for (uint j = 1; j < last_off; j++) {
                    if (corpus[pos + j] != pattern[j]) {
                        ok = false;
                        break;
                    }
                }
                if (ok) {
                    uint idx = atomic_fetch_add_explicit(match_count, 1u, memory_order_relaxed);
                    if (idx < params.max_matches) {
                        matches[idx].file_id = 0u;
                        matches[idx].byte_offset = pos;
                    }
                }
            }
        }
    }
}

struct HashScoreParams {
    uint doc_count;
    uint query_len;
};

kernel void pm_gpu_batch_hash_score(
    device const uchar *corpus [[buffer(0)]],
    device const uint *doc_offsets [[buffer(1)]],
    device const uint *doc_lengths [[buffer(2)]],
    device const uchar *query [[buffer(3)]],
    constant HashScoreParams &params [[buffer(4)]],
    device ulong *out_hashes [[buffer(5)]],
    device uint *out_scores [[buffer(6)]],
    uint gid [[thread_position_in_grid]])
{
    if (gid >= params.doc_count) return;
    uint off = doc_offsets[gid];
    uint len = doc_lengths[gid];
    ulong h = 0xcbf29ce484222325UL;
    for (uint i = 0; i < len; i++) {
        h ^= (ulong)corpus[off + i];
        h *= 0x100000001b3UL;
    }
    out_hashes[gid] = h;

    uint qlen = params.query_len;
    uint score = 0;
    if (qlen > 0 && qlen <= len) {
        uchar q0 = ascii_lower(query[0]);
        uint limit = len - qlen + 1;
        for (uint i = 0; i < limit; i++) {
            if (ascii_lower(corpus[off + i]) != q0) continue;
            bool ok = true;
            for (uint j = 1; j < qlen; j++) {
                if (ascii_lower(corpus[off + i + j]) != ascii_lower(query[j])) {
                    ok = false;
                    break;
                }
            }
            if (ok) score++;
        }
    }
    out_scores[gid] = score;
}

struct SubagentSlot {
    uint status;
    uint tool_calls;
    ulong tokens;
    ulong latency_ticks;
    ulong priority;
};

struct SubagentSummary {
    uint total_completed;
    uint total_failed;
    uint total_aborted;
    uint total_running;
    ulong total_tokens;
    ulong total_tool_calls;
    ulong max_latency_ticks;
};

kernel void pm_gpu_subagent_reduce(
    device const SubagentSlot *slots [[buffer(0)]],
    constant uint &count [[buffer(1)]],
    device SubagentSummary *partials [[buffer(2)]],
    uint gid [[thread_position_in_grid]],
    uint tid [[thread_position_in_threadgroup]],
    uint tg_id [[threadgroup_position_in_grid]],
    uint tg_size [[threads_per_threadgroup]],
    uint simd_lane [[thread_index_in_simdgroup]],
    uint simd_id [[simdgroup_index_in_threadgroup]])
{
    uint c = 0, f = 0, a = 0, r = 0;
    ulong tok = 0, tc = 0, lat = 0;

    if (gid < count) {
        SubagentSlot s = slots[gid];
        c = (s.status == 2u) ? 1u : 0u;
        f = (s.status == 3u) ? 1u : 0u;
        a = (s.status == 4u) ? 1u : 0u;
        r = (s.status == 1u) ? 1u : 0u;
        tok = s.tokens;
        tc = (ulong)s.tool_calls;
        lat = s.latency_ticks;
    }

    c = simd_sum(c);
    f = simd_sum(f);
    a = simd_sum(a);
    r = simd_sum(r);

    threadgroup uint sg_c[32];
    threadgroup uint sg_f[32];
    threadgroup uint sg_a[32];
    threadgroup uint sg_r[32];
    threadgroup ulong tg_tok[256];
    threadgroup ulong tg_tc[256];
    threadgroup ulong tg_lat[256];

    if (simd_lane == 0) {
        sg_c[simd_id] = c;
        sg_f[simd_id] = f;
        sg_a[simd_id] = a;
        sg_r[simd_id] = r;
    }
    tg_tok[tid] = tok;
    tg_tc[tid] = tc;
    tg_lat[tid] = lat;
    threadgroup_barrier(mem_flags::mem_threadgroup);

    for (uint stride = tg_size >> 1; stride > 0; stride >>= 1) {
        if (tid < stride) {
            tg_tok[tid] += tg_tok[tid + stride];
            tg_tc[tid] += tg_tc[tid + stride];
            tg_lat[tid] = max(tg_lat[tid], tg_lat[tid + stride]);
        }
        threadgroup_barrier(mem_flags::mem_threadgroup);
    }

    if (tid == 0) {
        uint num_sg = (tg_size + 31u) / 32u;
        uint tc_c = 0, tc_f = 0, tc_a = 0, tc_r = 0;
        for (uint i = 0; i < num_sg; i++) {
            tc_c += sg_c[i];
            tc_f += sg_f[i];
            tc_a += sg_a[i];
            tc_r += sg_r[i];
        }
        partials[tg_id].total_completed = tc_c;
        partials[tg_id].total_failed = tc_f;
        partials[tg_id].total_aborted = tc_a;
        partials[tg_id].total_running = tc_r;
        partials[tg_id].total_tokens = tg_tok[0];
        partials[tg_id].total_tool_calls = tg_tc[0];
        partials[tg_id].max_latency_ticks = tg_lat[0];
    }
}

struct ToolSlotGPU {
    ulong hash;
    uint tool_index;
    uint pad;
};

struct RouteParams {
    ulong mask;
    uint count;
    uint pad;
};

kernel void pm_gpu_batch_route(
    device const ToolSlotGPU *table_slots [[buffer(0)]],
    constant RouteParams &params [[buffer(1)]],
    device const ulong *hashes [[buffer(2)]],
    device int *out_indices [[buffer(3)]],
    uint gid [[thread_position_in_grid]])
{
    if (gid >= params.count) return;
    ulong h = hashes[gid];
    if (h == 0UL) h = 1UL;
    ulong mask = params.mask;
    ulong idx = h & mask;
    ulong steps = mask + 1UL;
    int result = -1;
    for (ulong s = 0; s < steps; s++) {
        ulong sh = table_slots[idx].hash;
        if (sh == 0UL) break;
        if (sh == h) {
            result = (int)table_slots[idx].tool_index;
            break;
        }
        idx = (idx + 1UL) & mask;
    }
    out_indices[gid] = result;
}
