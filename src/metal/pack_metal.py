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

src = open(sys.argv[1]).read()
ls = src.splitlines()
hd = ls[0] + "\n"
bd = " ".join(l.strip() for l in ls[1:] if l.strip())
bd = re.sub(r"\b(" + "|".join(RENAME.keys()) + r")\b", lambda m: RENAME[m.group(1)], bd)
bd = re.sub(r"\s*([{}();,=+\-*/&|<>?:!])\s*", r"\1", bd)
msl = hd + bd + "\n"

blob = ("\0".join(SELS) + "\0" + "\0".join(CLASSES) + "\0" + "\0".join(KERNS) + "\0" + msl + "\0").encode()
z = zlib.compress(blob, 9)

with open(sys.argv[2], "w") as out:
    out.write(f"static const unsigned int pm_metal_blob_raw_len={len(blob)}u;\n")
    out.write("static const unsigned char pm_metal_blob_z[]={\n")
    for i in range(0, len(z), 24):
        out.write(",".join(str(b) for b in z[i:i + 24]) + ",\n")
    out.write("};\n")
