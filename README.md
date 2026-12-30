# Pi-ASM

Native macOS Apple Silicon port of the [Pi](https://github.com/earendil-works/pi) coding agent harness (`@earendil-works/pi-coding-agent` v1.4.0) written in **ARM64 assembly + NEON + Metal 3 / Metal 4**, with minimal C11 glue for POSIX syscalls, `posix_spawn`, pthreads, `poll`, and direct `objc_msgSend` Metal bindings (zero Objective-C runtime metadata, zero CoreFoundation).

**Headline verified numbers (Apple M3 Ultra, macOS 15.6, median of 7 strictly interleaved trials vs real Pi 1.4.0 on Node v25.7.0):**
- **69.4 KB native Mach-O binary** (`71,080 B` on M3 Ultra, `71,016 B` on M5; **`33.1 KB` gzip-9**), shrunk **3.04x** from `211.1 KB` (`216,216 B`) into **3 `__TEXT` pages** and **0 bytes of on-disk `__DATA`**, vs **156 MB** for real Pi's npm install (~2,250x smaller on disk)
- **37.4x to 42.8x** faster cold CLI startup (`4.39 ms` vs `164.0 ms` for `--version`; `4.42 ms` vs `189.3 ms` for `--help`) at **2.6 MB RSS** vs **107.3 MB RSS** (**40.8x** less memory)
- **24.4x to 45.5x** faster JSON tool-call parse + validate + dispatch (`10.52 ms` vs `256.7 ms` for 100k ops, `105.2 ns/op`; `88.1 ns/op` on M5)
- **75.4x** faster small-tree `ls` + `find` (`0.320 ms` vs `24.12 ms`) and **8.2x** faster 2,000-file traversal (`3.951 ms` vs `32.41 ms`)
- **7.4x** faster multi-file `edit` + unified diff + revert across 30 files / 180 hunks (`3.594 ms` vs `26.48 ms`)
- **1.36x** faster real `/bin/bash` subprocess round-trip (`22.89 ms` vs `31.22 ms` for 20 execs via `posix_spawn`, bounded by macOS process-creation floor)
- **7.4x** faster live JSONL RPC pipe round-trip (`0.449 ms` vs `3.314 ms` for 50 messages; **61.0x** faster RPC startup at `3.09 ms` vs `188.3 ms`; **10.5x** faster on M5)
- **7.4x** faster session reload, branch, `context_edit`, and compaction projection (`2.316 ms` vs `17.10 ms`) and **3.5x to 36x less RAM** across 1k to 100k transcript messages (`69.1 MB` vs `244.1 MB` at 100k messages)
- **41.2x to 70.0x** faster sustained multi-turn agent loop (`0.059 ms` vs `4.130 ms` for 100 turns; `0.769 ms` vs `31.66 ms` for 1,000 turns)
- **23.2x** faster 4,096-subagent fan-out/fan-in (`2.415 ms` vs `56.05 ms`, `6.3 MB` vs `213.1 MB` RSS = **33.8x** less RAM), **182.2x** faster on 10x skewed work-stealing (`0.876 ms` vs `159.6 ms`), and **15.4x** faster bounded-concurrency backpressure
- **11.5x to 62.5x** faster 100x30 TUI rendering across static diff, editor updates, 10k-line scroll (**74.6x less RAM**: `3.8 MB` vs `283.6 MB`), token streaming, markdown/code styling, and 64-subagent dashboards
- **503.6 GB/s** resident UMA grep scan at 256 MB on Metal 3 (`0.533 ms`, **8.6x** vs Pi JS), **21.5x** faster 8-pattern simultaneous 64 MB scan (`0.400 ms` on M3 Ultra; **11.8x** / `0.692 ms` on M5 Metal 4), and **478.0x** faster 64k-document FNV-1a batch hashing + scoring (`2.466 ms` vs `1,178.9 ms`; **142.0x** on M5 Metal 4)
- **986 ps/op** (`0.986 ns/op`) ARM64 ASM bump arena allocation on M3 Ultra (**926 ps/op** on M5), **1.99 ns/op** lock-free SPSC ring push+pop (**1.78 ns/op** on M5), **3.07 ns/op** ASM tool table lookup (**2.40 ns/op** on M5)

![Pi-ASM vs real Pi 1.4.0 expanded benchmark comparison](bench/benchmarks.svg)

## Quickstart (macOS Apple Silicon)

```bash
make -j8
./build/pi-metal-test
./build/pi-metal --tui
```

`make` produces three clean binaries so test and benchmark harnesses add zero bytes to the production CLI:
- `build/pi-metal` (`69.4 KB` production CLI + TUI + ARM64 ASM + Metal 3/4 runtime)
- `build/pi-metal-test` (all 17 ported Pi test suites)
- `build/pi-metal-bench` (micro-ops, end-to-end workloads, and Metal 3/4 sweeps)

### CLI Modes

```bash
./build/pi-metal --version
./build/pi-metal --help
./build/pi-metal --print "summarize workspace"
./build/pi-metal --mode json "run turn"
./build/pi-metal --mode rpc
./build/pi-metal --subagents 256 "parallel worker prompt"
./build/pi-metal-bench all
```

## Architecture

| Layer | Files | Responsibility |
|---|---|---|
| ARM64 ASM + NEON | `src/asm/pm_clock_arena.S`, `pm_hash_str.S`, `pm_ring.S`, `pm_json_sse.S`, `pm_dispatch.S`, `pm_tui_diff.S` | Hardware `cntvct_el0` timing (`1 GHz` / `1 ns` tick resolution), bump arena, LSE `casal` ABA-tagged lock-free slab, 128-byte cache-line separated SPSC/MPMC/Chase-Lev work-stealing queues, 64-byte NEON `memchr`/`count_byte`/`memeq`/`find_substr`/`to_lower`, single-pass NEON JSON string/structural scanner + escape serializer + SSE line scanner, open-addressed tool dispatch lookup, 16-byte-per-cell NEON TUI diff + compact UTF-8 codec + fast `u32` ASCII formatter |
| Metal 3 & Metal 4 GPU | `src/metal/pm_kernels.metal`, `src/metal/pack_metal.py`, `src/metal/pm_metal.c` | Pure-C Metal host using direct `objc_msgSend` trampolines (no Objective-C metadata or CoreFoundation). `pack_metal.py` minifies and zlib-9 compresses 47 selectors, 3 class names, 5 kernel names, and all 5 MSL compute kernels (`pm_gpu_grep_scan`, `pm_gpu_multi_grep_scan`, `pm_gpu_batch_hash_score`, `pm_gpu_subagent_reduce`, `pm_gpu_batch_route`) into `2,459 B` (`6,782 B` raw). Persistent shared UMA buffers with native Metal 4 (`MTL4CommandQueue`, `MTL4CommandAllocator`, `MTL4ArgumentTable`, `MTLResidencySet`, `MTLSharedEvent`) on macOS 26+ M5 and Metal 3 on macOS 15.6 M3 Ultra |
| Agent Core & Tools | `src/core/pm_agent.c`, `pm_tools.c`, `pm_json.c`, `pm_stream.c`, `pm_session.c`, `pm_subagent.c`, `pm_runtime.c` | Faithful Pi agent loop (`agent_start`..`agent_end`), sequential and parallel tool execution (completion-order `tool_execution_end`, source-order `toolResult`), length-truncated tool guard, `beforeToolCall`/`afterToolCall`/`finishTurn`/`transformContext`/`prepareArguments`, steering/follow-up queues, `read`/`write`/`edit`/`bash` (`posix_spawn` + `/bin/bash`)/`grep`/`find`/`ls` + truncation rules, v3 JSONL session manager + branching + compaction projection, work-stealing subagent pool |
| Native TUI & CLI | `src/core/pm_tui.c`, `pm_cli.c`, `src/main.c` | Double-buffered 16-byte cell screen, synchronized output (`\x1b[?2026h`..`\x1b[?2026l`), minimal SGR/cursor diff emission, inline markdown/code styling, multi-pane subagent grid, Graphite palette, raw `termios` + `poll` loop, Pi-compatible CLI flags and LF-only JSONL RPC mode |

## Ported Pi Test Suite

All 17 test suites (`tests/test_pi_ported.c`) pass with **0 compiler or assembler warnings** (`-Wall -Wextra -Wpedantic -Werror`) and **0 failures** on both Apple M3 Ultra (Metal 3) and Apple M5 (Metal 4):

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
13. Session branching projection and TUI markdown + subagent grid rendering
14. Subagent pool fan-out/fan-in (256 concurrent subagents and pre-aborted batch handling)
15. Subagent bounded concurrency enforcement and mid-flight abort stopping queued tasks
16. TUI synchronized output framing, zero-byte static diff, and single-cell dirty tracking
17. Bit-exact Metal 3 (M3 Ultra) and Metal 4 (M5) GPU vs CPU ASM parity across all 5 compute kernels (literal grep, case-insensitive grep, 8-pattern multi-grep, batch FNV-1a + scoring, and state reduction)

## Benchmarks & Binary Size Audit

See [BENCHMARKS.md](BENCHMARKS.md) for the exact before/after Mach-O section breakdown (`216,216 B -> 71,080 B`), the complete 30+ workload 7-trial interleaved tables on both Apple M3 Ultra and Apple M5, hardware counter micro-ops (`ns/op` and `ps/op`), full Metal 3 / Metal 4 crossover sweeps, and honest roofline analysis.
