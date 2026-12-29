# pi-metal

Native macOS port of the [Pi](https://github.com/earendil-works/pi) coding agent harness written in **Apple Silicon ARM64 assembly + NEON + Metal 3 / Metal 4** with minimal C11/Objective-C glue for POSIX syscalls, pthreads, kqueue, and Metal host bindings.

**Headline verified numbers (Apple M3 Ultra, macOS 15.6, median of 7 strictly interleaved trials vs real Pi 1.4.0 on Node v25.7.0):**
- **36.6x to 42.1x** faster cold CLI startup (`4.50 ms` vs `165.1 ms` for `--version`; `4.53 ms` vs `190.8 ms` for `--help`)
- **211 KB** native Mach-O binary (`2.78 MB` RSS) vs **156 MB** npm package (`109 MB` RSS, **39.2x** less memory)
- **20.9x to 44.7x** faster JSON tool-call parse + validate + dispatch (`12.43 ms` vs `259.3 ms` for 100k ops; `124.3 ns/op`)
- **20.7x** faster 1,024-subagent fan-out/fan-in (`0.728 ms` vs `15.04 ms`, `6.4 MB` vs `147.6 MB` RSS)
- **57.0x** faster 100x30 TUI editor frame diff and ANSI emit (`0.0007 ms/frame` vs `0.0371 ms/frame`)
- **394.2x** faster 16,384-document context FNV-1a hashing and relevance scoring on Metal 3 (`0.763 ms` vs `300.8 ms` in Pi JS; `373.4x` faster on Apple M5 Metal 4)
- **324.8 GB/s** resident UMA grep scan on 128 MB corpus via Metal 3 (`0.413 ms`, `5.3x` faster than Node `Buffer.indexOf`)
- **986 ps/op** (`0.986 ns/op`) ARM64 ASM bump arena allocation, **1.99 ns/op** lock-free SPSC ring push+pop, **3.12 ns/op** ASM open-addressed tool dispatch lookup

![pi-metal vs real Pi 1.4.0 benchmark comparison](bench/benchmarks.svg)

## Quickstart (macOS Apple Silicon)

```bash
make -j8
./build/pi-metal --test
./build/pi-metal --tui
```

### CLI Modes

```bash
./build/pi-metal --version
./build/pi-metal --help
./build/pi-metal --print "summarize workspace"
./build/pi-metal --mode json "run turn"
./build/pi-metal --mode rpc
./build/pi-metal --subagents 256 "parallel worker prompt"
./build/pi-metal --bench all
```

## Architecture

| Layer | Files | Responsibility |
|---|---|---|
| ARM64 ASM + NEON | `src/asm/pm_clock_arena.S`, `pm_hash_str.S`, `pm_ring.S`, `pm_json_sse.S`, `pm_dispatch.S`, `pm_tui_diff.S` | Hardware `cntvct_el0` timing, bump arena, LSE `casal` ABA-tagged lock-free slab, 128-byte cache-line separated SPSC/MPMC/Chase-Lev work-stealing queues, 64-byte NEON `memchr`/`count_byte`/`memeq`/`find_substr`/`to_lower`, NEON JSON structural scanner + escape serializer + SSE line scanner, open-addressed tool dispatch lookup, 16-byte-per-cell NEON TUI diff, fast `u32` ASCII formatter |
| Metal 3 & Metal 4 GPU | `src/metal/pm_kernels.metal`, `src/metal/pm_metal.m` | Runtime-compiled MSL compute kernels (`pm_gpu_grep_scan` coalesced `uint4` SWAR, `pm_gpu_batch_hash_score`, `pm_gpu_subagent_reduce`, `pm_gpu_batch_route`), persistent shared UMA buffers, native Metal 4 path (`MTL4CommandQueue`, `MTL4CommandAllocator`, `MTL4ArgumentTable`, `MTLResidencySet`, `MTLSharedEvent`) on macOS 26+ M5 and Metal 3 path on macOS 15.6 M3 Ultra |
| Agent Core & Tools | `src/core/pm_agent.c`, `pm_tools.c`, `pm_json.c`, `pm_session.c`, `pm_subagent.c`, `pm_runtime.c` | Faithful Pi agent loop (`agent_start`..`agent_end`), sequential and parallel tool execution (completion-order `tool_execution_end`, source-order `toolResult`), length-truncated tool guard, `beforeToolCall`/`afterToolCall`/`finishTurn`/`transformContext`/`prepareArguments`, steering/follow-up queues, `read`/`write`/`edit`/`bash`/`grep`/`find`/`ls` + truncation rules, v3 JSONL session manager + compaction projection, work-stealing subagent pool |
| Native TUI & CLI | `src/core/pm_tui.c`, `pm_cli.c`, `src/main.c` | Double-buffered 16-byte cell screen, synchronized output (`\x1b[?2026h`..`\x1b[?2026l`), minimal SGR/cursor diff emission, Graphite palette, raw `termios` + `kqueue`/`poll` loop, Pi-compatible CLI flags and LF-only JSONL RPC mode |

## Ported Pi Test Suite

All 16 test suites (`tests/test_pi_ported.c`) pass with **0 compiler or assembler warnings** (`-Wall -Wextra -Wpedantic -Werror`) and **0 failures** on both Apple M3 Ultra (Metal 3) and Apple M5 (Metal 4):

1. ARM64 ASM arena and ABA-tagged lock-free slab allocator
2. ARM64 ASM SPSC, multi-threaded Vyukov MPMC, and Chase-Lev work-stealing queues
3. ARM64 NEON `fnv1a64`, `wyhash64`, hardware `crc32c`, `memchr`, `count_byte`, `memeq`, `find_substr`, `to_lower`, `u32_to_ascii`
4. Strict JSON parse/stringify, streaming partial JSON salvage, and incremental SSE decoder
5. LF-only JSONL framing preserving U+2028/U+2029 inside strings
6. Pi `truncateHead`, `truncateTail`, and `truncateLine` boundary rules
7. Core `read`, `write`, and `edit` tools (line/byte caps, offsets, PNG magic sniff, multi-edit, BOM+CRLF preservation, fuzzy match, duplicate/overlap rejection)
8. Edit edge cases (600-line gap collapse, non-incremental matching, atomic failure, EACCES, legacy `oldText`/`newText` `prepareArguments`)
9. Core `bash`, `ls`, `find`, and `grep` tools (exit codes, signal `128+sig` mapping, timeout, `commandPrefix`, dotfiles, globs, context lines)
10. Agent loop core (truncated `length` stop guard, parallel completion-order vs source-order results, `beforeToolCall` blocking, hook-excluded monotonic `durationMs`, `continue`, `reset`)
11. Agent loop advanced (`transformContext`, `missingToolError`, `afterToolCall` overrides, all-must-terminate batch rule, tool loadout `toolsAdded` diffing, post-settlement `onUpdate` suppression)
12. Session v3 JSONL persistence, reload, `context_edit`, and compaction projection
13. Subagent pool fan-out/fan-in (256 concurrent subagents and pre-aborted batch handling)
14. Subagent bounded concurrency enforcement and mid-flight abort stopping queued tasks
15. TUI synchronized output framing, zero-byte static diff, and single-cell dirty tracking
16. Bit-exact Metal 3 (M3 Ultra) and Metal 4 (M5) GPU vs CPU ASM parity across all 4 compute kernels

## Benchmarks

See [BENCHMARKS.md](BENCHMARKS.md) for the complete 7-trial interleaved methodology, full tables for both Apple M3 Ultra and Apple M5, hardware counter micro-ops (ns/op and ps/op), Metal vs CPU crossover measurements, and roofline analysis.
