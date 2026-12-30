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

static inline bool verify_pat(device const uchar *cp, uint pos, device const uchar *pa, uint poff, uint plen, uint ic) {
    for (uint j = 1; j < plen - 1; j++) {
        uchar ca = ic ? ascii_lower(cp[pos + j]) : cp[pos + j];
        uchar cb = ic ? ascii_lower(pa[poff + j]) : pa[poff + j];
        if (ca != cb) return false;
    }
    return true;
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
        for (uint pos = base; pos < end; pos++) {
            uchar c0 = params.ignore_case ? ascii_lower(corpus[pos]) : corpus[pos];
            if (c0 != p0) continue;
            if (plen > 1) {
                uchar cl = params.ignore_case ? ascii_lower(corpus[pos + last_off]) : corpus[pos + last_off];
                if (cl != plast) continue;
            }
            if (plen <= 2 || verify_pat(corpus, pos, pattern, 0u, plen, params.ignore_case)) {
                uint idx = atomic_fetch_add_explicit(match_count, 1u, memory_order_relaxed);
                if (idx < params.max_matches) {
                    matches[idx].file_id = 0u;
                    matches[idx].byte_offset = pos;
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
    uint4 st = uint4(0u);
    ulong tok = 0, tc = 0, lat = 0;

    if (gid < count) {
        SubagentSlot s = slots[gid];
        st = uint4(s.status == 2u, s.status == 3u, s.status == 4u, s.status == 1u);
        tok = s.tokens;
        tc = (ulong)s.tool_calls;
        lat = s.latency_ticks;
    }

    st = uint4(simd_sum(st.x), simd_sum(st.y), simd_sum(st.z), simd_sum(st.w));

    threadgroup uint4 sg[32];
    threadgroup ulong tg_tok[256];
    threadgroup ulong tg_tc[256];
    threadgroup ulong tg_lat[256];

    if (simd_lane == 0) sg[simd_id] = st;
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
        uint4 acc = uint4(0u);
        for (uint i = 0; i < num_sg; i++) acc += sg[i];
        partials[tg_id].total_completed = acc.x;
        partials[tg_id].total_failed = acc.y;
        partials[tg_id].total_aborted = acc.z;
        partials[tg_id].total_running = acc.w;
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

struct MultiGrepParams {
    uint corpus_len;
    uint pat_count;
    uint ignore_case;
    uint max_matches;
    uint pat_offsets[8];
    uint pat_lens[8];
    uint p0_packed[8];
};

kernel void pm_gpu_multi_grep_scan(
    device const uchar *corpus [[buffer(0)]],
    device const uchar *pats [[buffer(1)]],
    constant MultiGrepParams &params [[buffer(2)]],
    device atomic_uint *match_count [[buffer(3)]],
    device GrepMatch *matches [[buffer(4)]],
    uint gid [[thread_position_in_grid]],
    uint grid_threads [[threads_per_grid]])
{
    uint clen = params.corpus_len;
    uint pc = params.pat_count;
    if (pc == 0 || pc > 8 || clen == 0) return;

    uint num_u4 = (clen + 15u) >> 4;
    device const uint4 *corpus_u4 = (device const uint4 *)corpus;

    for (uint vidx = gid; vidx < num_u4; vidx += grid_threads) {
        uint base = vidx << 4;
        uint hit_mask = 0u;
        if (base + 16u <= clen) {
            uint4 v = corpus_u4[vidx];
            if (params.ignore_case) {
                v.x |= 0x20202020u;
                v.y |= 0x20202020u;
                v.z |= 0x20202020u;
                v.w |= 0x20202020u;
            }
            for (uint k = 0; k < pc; k++) {
                uint p4 = params.p0_packed[k];
                uint m = swar_has_byte(v.x, p4) | swar_has_byte(v.y, p4) | swar_has_byte(v.z, p4) | swar_has_byte(v.w, p4);
                if (m != 0u) hit_mask |= (1u << k);
            }
            if (hit_mask == 0u) continue;
        } else {
            hit_mask = (1u << pc) - 1u;
        }

        uint end = min(base + 16u, clen);
        for (uint k = 0; k < pc; k++) {
            if ((hit_mask & (1u << k)) == 0u) continue;
            uint plen = params.pat_lens[k];
            uint poff = params.pat_offsets[k];
            if (plen == 0 || base + plen > clen) continue;
            uint last_off = plen - 1;
            uchar p0 = params.ignore_case ? ascii_lower(pats[poff]) : pats[poff];
            uchar plast = params.ignore_case ? ascii_lower(pats[poff + last_off]) : pats[poff + last_off];
            uint lim = min(end, clen - plen + 1);
            for (uint pos = base; pos < lim; pos++) {
                uchar c0 = params.ignore_case ? ascii_lower(corpus[pos]) : corpus[pos];
                if (c0 != p0) continue;
                if (plen > 1) {
                    uchar cl = params.ignore_case ? ascii_lower(corpus[pos + last_off]) : corpus[pos + last_off];
                    if (cl != plast) continue;
                }
                if (plen <= 2 || verify_pat(corpus, pos, pats, poff, plen, params.ignore_case)) {
                    uint idx = atomic_fetch_add_explicit(match_count, 1u, memory_order_relaxed);
                    if (idx < params.max_matches) {
                        matches[idx].file_id = k;
                        matches[idx].byte_offset = pos;
                    }
                }
            }
        }
    }
}
