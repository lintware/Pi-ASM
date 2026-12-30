#!/usr/bin/env python3
import re
import sys
import zlib

SELS = [
    "contents", "length", "gpuAddress", "newBufferWithLength:options:",
    "newBufferWithBytesNoCopy:length:options:deallocator:",
    "commandBufferWithUnretainedReferences", "computeCommandEncoder",
    "setComputePipelineState:", "setBuffer:offset:atIndex:",
    "dispatchThreadgroups:threadsPerThreadgroup:", "endEncoding", "commit",
    "waitUntilCompleted", "reset", "beginCommandBufferWithAllocator:",
    "endCommandBuffer", "useResidencySet:", "addResidencySet:",
    "removeResidencySet:", "addAllocation:", "removeAllocation:",
    "requestResidency", "endResidency", "setAddress:atIndex:",
    "setArgumentTable:", "commit:count:", "signalEvent:value:",
    "waitUntilSignaledValue:timeoutMS:", "release", "new", "newCommandQueue",
    "stringWithUTF8String:", "newLibraryWithSource:options:error:",
    "newFunctionWithName:", "newComputePipelineStateWithFunction:error:",
    "supportsFamily:", "respondsToSelector:", "newMTL4CommandQueue",
    "newCommandAllocator", "newCommandBuffer", "setMaxBufferBindCount:",
    "newArgumentTableWithDescriptor:error:", "setInitialCapacity:",
    "newResidencySetWithDescriptor:error:", "newSharedEvent", "name",
    "UTF8String",
]

CLASSES = [
    "NSString", "MTL4ArgumentTableDescriptor", "MTLResidencySetDescriptor",
]

KERNS = [
    "pm_gpu_grep_scan", "pm_gpu_multi_grep_scan", "pm_gpu_batch_hash_score",
    "pm_gpu_subagent_reduce", "pm_gpu_batch_route",
]

RENAME = {
    "GrepParams": "GP", "GrepMatch": "GM", "HashScoreParams": "HP",
    "SubagentSlot": "SS", "SubagentSummary": "SM", "ToolSlotGPU": "TS",
    "RouteParams": "RP", "MultiGrepParams": "MP",
    "ascii_lower": "al", "swar_has_byte": "shb",
    "corpus_len": "cl", "pattern_len": "pl", "ignore_case": "ic",
    "max_matches": "mm", "chunk_bytes": "cb", "file_id": "fi",
    "byte_offset": "bo", "match_count": "mc", "matches": "ms",
    "grid_threads": "gt", "corpus_u4": "c4", "last_off": "lo",
    "doc_count": "dc", "query_len": "ql", "doc_offsets": "do_",
    "doc_lengths": "dl", "out_hashes": "oh", "out_scores": "os",
    "total_completed": "tc", "total_failed": "tf", "total_aborted": "ta",
    "total_running": "tr", "total_tokens": "tt", "total_tool_calls": "tu",
    "max_latency_ticks": "ml", "tool_calls": "kc", "latency_ticks": "lt",
    "priority": "pr", "partials": "pt", "simd_lane": "sl", "simd_id": "si",
    "table_slots": "tb", "tool_index": "ti", "out_indices": "oi",
    "pat_count": "pc", "pat_offsets": "po", "pat_lens": "pn", "p0_packed": "pp",
    "hit_mask": "hm", "params": "pm", "corpus": "cp", "pattern": "pa",
    "verify_pat": "vp", "num_u4": "nu", "vidx": "vi",
    "limit": "lm", "stride": "sd", "query": "qr", "steps": "sp",
    "result": "rs", "num_sg": "ns", "tg_tok": "tk", "tg_tc": "tc2",
    "tg_lat": "tl", "tg_id": "ti2", "tg_size": "ts2", "clen": "cn",
    "plen": "pn2", "poff": "pf", "p0_4": "p4", "slots": "st2",
    "hashes": "hs", "pats": "ps", "qlen": "qn", "score": "sc", "base": "bs",
}

def minify_msl(chunk):
    bd = " ".join(l.strip() for l in chunk.splitlines() if l.strip())
    bd = re.sub(r"\b(" + "|".join(RENAME.keys()) + r")\b", lambda m: RENAME[m.group(1)], bd)
    bd = re.sub(r"\s*([{}();,=+\-*/&|<>?:!])\s*", r"\1", bd)
    return bd

src = open(sys.argv[1]).read()
ls = src.splitlines()
hd = ls[0] + "\n"
h_idx = src.index("struct HashScoreParams")
k_idx = src.index("kernel void pm_gpu_grep_scan")
hdr_common = "\n".join(ls[1:src[:k_idx].count("\n")])
grep_src = "\n".join(ls[1:src[:h_idx].count("\n")])
extra_src = hdr_common + "\n" + src[h_idx:]

msl_base = hd + minify_msl(grep_src) + "\n"
msl_extra = hd + minify_msl(extra_src) + "\n"

def compress_best(data):
    try:
        import zopfli.zlib as zz
        best = zz.compress(data)
    except Exception:
        best = None
    for strat in (
        zlib.Z_DEFAULT_STRATEGY,
        zlib.Z_FILTERED,
        zlib.Z_HUFFMAN_ONLY,
        zlib.Z_RLE,
        zlib.Z_FIXED,
    ):
        co = zlib.compressobj(9, zlib.DEFLATED, 15, 9, strat)
        c = co.compress(data) + co.flush()
        if best is None or len(c) < len(best):
            best = c
    return best


base_blob = ("\0".join(SELS) + "\0" + "\0".join(CLASSES) + "\0" + KERNS[0] + "\0" + msl_base + "\0").encode()
extra_blob = ("\0".join(KERNS[1:]) + "\0" + msl_extra + "\0").encode()
zb = compress_best(base_blob)
ze = compress_best(extra_blob)

with open(sys.argv[2], "w") as out:
    out.write(f".equ PM_METAL_BLOB_RAW_LEN, {len(base_blob)}\n")
    out.write(f".equ PM_METAL_BLOB_Z_LEN, {len(zb)}\n")
    out.write(f".equ PM_METAL_EXTRA_RAW_LEN, {len(extra_blob)}\n")
    out.write(f".equ PM_METAL_EXTRA_Z_LEN, {len(ze)}\n")
    out.write(".section __TEXT,__const\n")
    out.write(".p2align 2\n")
    out.write("l_pm_metal_blob_z:\n")
    for i in range(0, len(zb), 24):
        out.write("    .byte " + ",".join(str(b) for b in zb[i:i + 24]) + "\n")
    out.write(".p2align 2\n")
    out.write("l_pm_metal_extra_z:\n")
    for i in range(0, len(ze), 24):
        out.write("    .byte " + ",".join(str(b) for b in ze[i:i + 24]) + "\n")
