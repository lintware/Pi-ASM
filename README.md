# Pi-ASM

100% pure ARM64 assembly + NEON + Metal 3 / Metal 4 native macOS Apple Silicon port of the [Pi](https://github.com/earendil-works/pi) coding agent harness (`@earendil-works/pi-coding-agent` v1.4.0).

**Zero `.c` and zero `.m` source files exist in `src/` or link into `build/pi-metal`.** Every production subsystem (CLI parser, agent loop, tool dispatch, all 7 core Pi tools plus model-callable `subagent`, zero-copy JSON/SSE/JSONL parser and serializer, live HTTPS/TLS streaming Anthropic Messages and OpenAI Chat Completions provider client via lazy `dlopen("/usr/lib/libcurl.4.dylib")`, v3 session manager, Chase-Lev work-stealing subagent pool, Metal 3/4 host runtime, and double-buffered native TUI) is hand-written in Darwin ARM64 `.S` assembly (`18` modules, `16,763` lines of assembly, verified by `make check-pure-asm`).

**Headline verified numbers (Apple M3 Ultra, macOS 15.6, median of 7 strictly interleaved trials vs real Pi 1.4.0 on Node v25.7.0):**
- **85.7 KB pure-ASM Mach-O binary** (`87,800 B` on M3 Ultra, `87,736 B` on M5; **`37.8 KB` gzip-9**), with **0 bytes of on-disk `__DATA`**, **`10 B` of `__cstring`**, only **4 linked dylibs** (`libSystem`, `libobjc`, `libz`, `Metal`), and full live HTTPS Anthropic + OpenAI streaming + 8th `subagent` tool, vs **156 MB** for real Pi's npm install (~1,820x smaller on disk)
- **1.82 ns/op** ARM64 ASM tool table lookup on M3 Ultra and **1.31 ns/op** on Apple M5 (**1.165 ns** uncontended idle M5, down from `3.07 ns` M3U / `2.40 ns` M5 in the earlier C+ASM build), **986 ps/op** (`0.986 ns/op`) bump arena allocation, **2.05 ns/op** lock-free SPSC push+pop, and **65.7 ns/op** zero-copy JSON tool-call parsing (**1.64x faster** than Clang `-Oz -flto`)
- **39.7x to 44.0x** faster cold CLI startup (`4.35 ms` vs `172.6 ms` for `--version`; `4.53 ms` vs `199.2 ms` for `--help`) at **2.7 MB RSS** vs **107.2 MB RSS** (**39.7x** less memory)
- **32.5x to 99.3x** faster JSON tool-call parse + validate + dispatch (`125 ns` vs `12,416 ns` for 1 op; `8.48 ms` vs `275.95 ms` for 100k ops, `84.8 ns/op`)
- **70.7x** faster small-tree `ls` + `find` (`0.330 ms` vs `23.33 ms`) and **7.7x** faster 2,000-file traversal (`4.141 ms` vs `32.04 ms`)
- **6.9x** faster multi-file `edit` + unified diff + revert across 30 files / 180 hunks (`3.831 ms` vs `26.39 ms`)
- **1.41x** faster real `/bin/bash` subprocess round-trip (`22.53 ms` vs `31.71 ms` for 20 execs via `posix_spawn`, bounded by macOS process-creation floor)
- **7.7x** faster live JSONL RPC pipe round-trip (`0.422 ms` vs `3.253 ms` for 50 messages; **63.6x** faster RPC startup at `3.12 ms` vs `198.3 ms`)
- **9.1x** faster 10k-event JSONL append (`23.99 ms` vs `217.26 ms`), **7.0x** faster session reload, branch, `context_edit`, and compaction projection (`2.466 ms` vs `17.26 ms`), and **3.5x to 36x less RAM** across 1k to 100k transcript messages (`69.0 MB` vs `243.7 MB` at 100k messages)
- **23.2x to 58.0x** faster sustained multi-turn agent loop (`0.076 ms` vs `4.404 ms` for 100 turns; `1.431 ms` vs `33.21 ms` for 1,000 turns)
- **26.1x** faster 4,096-subagent fan-out/fan-in (`2.422 ms` vs `63.11 ms`, `6.3 MB` vs `217.2 MB` RSS = **34.5x** less RAM), **192.1x** faster on 10x skewed work-stealing (`0.893 ms` vs `171.53 ms`), and **14.8x** faster bounded-concurrency backpressure
- **16.6x to 66.9x** faster 100x30 TUI rendering across static diff (`66.9x`), editor updates (`60.9x`), 10k-line scroll (`36.1x`, **75.2x less RAM**: `3.8 MB` vs `285.7 MB`), token streaming (`20.6x`), markdown/code styling (`35.6x`), and 64-subagent dashboards (`16.6x`)
- **497.8 GB/s** resident UMA grep scan at 256 MB on Metal 3 (`0.539 ms`, **8.8x** vs Pi JS, **9.2x** vs CPU NEON), **22.7x** faster 8-pattern simultaneous 64 MB scan (`0.406 ms` on M3 Ultra; **7.9x** on M5 Metal 4), and **603.5x** faster 64k-document FNV-1a batch hashing + scoring (`2.091 ms` vs `1,261.7 ms`, bit-exact parity; **323.5x** on M5 Metal 4)

![Pi-ASM vs real Pi 1.4.0 expanded benchmark comparison](bench/benchmarks.svg)

## Quickstart (macOS Apple Silicon)

```bash
make -j8
make check-pure-asm
./build/pi-metal-test
./build/pi-metal --tui
```

`make` produces three clean binaries linking the exact same pure-ASM production objects (`build/asm_*.o`):
- `build/pi-metal` (`85.7 KB` 100% pure ARM64 ASM production CLI + TUI + live Anthropic/OpenAI streaming + Metal 3/4 runtime)
- `build/pi-metal-test` (all 21 ported Pi + pure-ASM test suites)
- `build/pi-metal-bench` (micro-ops, end-to-end workloads, and Metal 3/4 sweeps)

## Live Provider Usage (Anthropic & OpenAI-Compatible Gateways)

By default, `build/pi-metal` talks directly over HTTPS/TLS (lazy-loaded macOS `/usr/lib/libcurl.4.dylib`) to Anthropic Messages API (`/v1/messages`) or OpenAI Chat Completions API (`/v1/chat/completions`) with streaming SSE and full multi-turn tool calling (`read`, `write`, `edit`, `ls`, `find`, `grep`, `bash`, and `subagent`). API keys are read strictly from environment variables at runtime.

```bash
# Anthropic Messages API (default when ANTHROPIC_API_KEY is set or model starts with claude)
export ANTHROPIC_API_KEY="..."
./build/pi-metal -p "Inspect Makefile and summarize build targets"

# Anthropic-compatible gateway
./build/pi-metal --provider anthropic --base-url https://gateway.example.com --model claude-sonnet-4-20250514 -p "List src/asm files"

# OpenAI Chat Completions API
export OPENAI_API_KEY="..."
./build/pi-metal --provider openai --model gpt-4o -p "Search for pm_tool_dispatch_asm"

# OpenAI-compatible local gateway (e.g. local MLX/vLLM/llama.cpp server, no API key required on loopback)
./build/pi-metal --provider openai --base-url http://127.0.0.1:8081/v1 --model qwen4-35b-a3b --max-tokens 1024 -p "Read the first 2 lines of Makefile"

# Custom key environment variable, system prompt, JSON event stream, or interactive TUI
./build/pi-metal --provider openai --base-url https://openrouter.ai/api/v1 --api-key-env OPENROUTER_API_KEY --model anthropic/claude-sonnet-4 --system "Be concise" --mode json -p "Spawn 2 subagents to audit src/asm and src/metal"
./build/pi-metal --provider anthropic --tui
```

### All CLI Flags & Offline Modes

```bash
./build/pi-metal --version
./build/pi-metal --help
./build/pi-metal --mock -p "offline deterministic smoke test"
./build/pi-metal --mock --mode json -p "emit structured json events"
./build/pi-metal --mock --mode rpc
./build/pi-metal --mock --subagents 256 "parallel worker prompt"
./build/pi-metal --session ./session.jsonl -p "persist transcript to v3 jsonl"
./build/pi-metal-bench all
```

Supported flags: `-v` / `--version`, `-h` / `--help`, `-p` / `--print`, `--mode text|json|rpc`, `--tui`, `--subagents N`, `--session F`, `--no-session`, `--provider anthropic|openai`, `--model M`, `--base-url URL`, `--api-key-env VAR`, `--max-tokens N`, `--system PROMPT`, `--mock`.

Supported environment variables: `ANTHROPIC_API_KEY`, `ANTHROPIC_BASE_URL`, `OPENAI_API_KEY`, `OPENAI_BASE_URL`, `PI_MODEL`.

## Model-Callable `subagent` Tool

`subagent` is registered as a first-class 8th model-callable tool alongside `read`, `write`, `edit`, `ls`, `find`, `grep`, and `bash`, wired directly to the Chase-Lev work-stealing `pm_subagent_pool_t`:
- Accepts either a single `task` string or a `tasks` array of concurrent prompts
- Supports optional `max_concurrency`, `model`, and `system` overrides
- Propagates the parent agent's `pm_abort_signal_t` for cooperative mid-flight cancellation
- Returns structured per-subagent completion results directly into the parent conversation loop

## Architecture (0 C/ObjC Files in `src/`)

| Layer | Pure ARM64 `.S` / `.metal` Files | Responsibility |
|---|---|---|
| Hot-Path Primitives | `src/asm/pm_clock_arena.S`, `pm_hash_str.S`, `pm_ring.S`, `pm_json_sse.S`, `pm_dispatch.S`, `pm_tui_diff.S` | Hardware `cntvct_el0` timing (`1 GHz` / `1 ns` resolution), bump arena, LSE `casal` ABA-tagged lock-free slab, 128-byte cache-line separated SPSC/MPMC/Chase-Lev work-stealing queues, 64-byte NEON `memchr`/`count_byte`/`memeq`/`find_substr`/`to_lower`, single-pass NEON JSON string/structural scanner + escape serializer + SSE line scanner, fast 1-to-2 ns minimal-hash ARM64 tool table dispatch (`_pm_tool_dispatch_asm`), 16-byte-per-cell NEON TUI diff + UTF-8 codec |
| Live HTTP/TLS Provider | `src/asm/pm_provider.S`, `src/asm/pack_prov.py` | Lazy `dlopen("/usr/lib/libcurl.4.dylib")` + `dlsym` loader, Anthropic Messages (`/v1/messages`, `x-api-key`, `anthropic-version: 2023-06-01`, `tool_use`/`tool_result`) and OpenAI Chat Completions (`/v1/chat/completions`, `Authorization: Bearer`, `tool_calls`/`tool`) streaming SSE + non-SSE fallback, zlib-9 packed tool schemas and protocol strings |
| Agent Loop, Tools & Subagents | `src/asm/pm_agent.S`, `pm_tools.S`, `pack_tools.py`, `pm_subagent.S`, `pm_session.S`, `pm_json.S`, `pm_stream.S`, `pm_runtime.S` | Faithful Pi agent loop (`agent_start`..`agent_end`), sequential and parallel tool execution (completion-order `tool_execution_end`, source-order `toolResult`), length-truncated tool guard, hooks (`beforeToolCall`/`afterToolCall`/`finishTurn`/`transformContext`/`prepareArguments`), steering/follow-up queues, all 7 core Pi tools (`read`/`write`/`edit`/`bash` via `posix_spawn`+`/bin/bash`/`grep`/`find`/`ls`) + 8th `subagent` tool, v3 JSONL session manager + branching + compaction projection, work-stealing subagent pool, shared AAPCS64 prologue/epilogue and zlib-unpack helpers |
| Metal 3 & Metal 4 GPU | `src/asm/pm_metal.S`, `src/metal/pm_kernels.metal`, `src/metal/pack_metal.py` | Pure ARM64 ASM Metal host calling `objc_msgSend` directly (zero Objective-C metadata, zero CoreFoundation). `pack_metal.py` splits zlib-9 compressed selectors + `pm_gpu_grep_scan` (`1,275 B`) from lazy extra kernels (`1,822 B`) so `ld64 -dead_strip` keeps `build/pi-metal` tight while exposing all 5 MSL compute kernels (`pm_gpu_grep_scan`, `pm_gpu_multi_grep_scan`, `pm_gpu_batch_hash_score`, `pm_gpu_subagent_reduce`, `pm_gpu_batch_route`) on persistent shared UMA buffers across Metal 3 (macOS 15.6 M3 Ultra) and native Metal 4 (`MTL4CommandQueue`, `MTL4CommandAllocator`, `MTL4ArgumentTable`, `MTLResidencySet`, `MTLSharedEvent` on macOS 26+ M5) |
| Native TUI & CLI | `src/asm/pm_tui.S`, `pm_cli.S`, `pm_main.S`, `include/pm_asm_abi.inc` | Double-buffered 16-byte cell screen, synchronized output (`\x1b[?2026h`..`\x1b[?2026l`), minimal SGR/cursor diff emission, inline markdown/code styling, multi-pane subagent grid, Graphite palette, raw `termios` + `poll` loop, Pi-compatible CLI flags, LF-only JSONL RPC mode, and 4-byte `_main` trampoline |

## Ported Pi Test Suite (21/21 Passing)

All 21 test suites (`tests/test_pi_ported.c`) link the exact same pure-ASM production objects (`ASM_LIB_OBJS`) and pass with **0 compiler or assembler warnings** (`-Wall -Wextra -Wpedantic -Werror`) and **0 failures** on both Apple M3 Ultra (Metal 3) and Apple M5 (Metal 4), alongside `make check-pure-asm` (`0 C/ObjC files in src/`):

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
18. Model-callable 8th `subagent` tool (single task, parallel `tasks` fan-out, `max_concurrency`, and parent abort propagation)
19. Live Anthropic Messages API loopback test (SSE `content_block_start`/`input_json_delta`/`message_delta`, `x-api-key`, `anthropic-version`, multi-turn `tool_use` -> `tool_result` round-trip)
20. Live OpenAI Chat Completions API loopback test (SSE chunked `tool_calls` + `Authorization: Bearer` + multi-turn `tool` role round-trip)
21. Fast ARM64 `_pm_tool_dispatch_asm` lookup parity across all 8 built-in tools plus dynamic registrations and miss paths

## Benchmarks & Binary Size Audit

See [BENCHMARKS.md](BENCHMARKS.md) for the exact 3-way Mach-O section breakdown (`216,216 B` v1 -> `71,080 B` v2 C `-Oz` mock-only -> `87,800 B` M3U / `87,736 B` M5 v3 100% pure ARM64 ASM with live HTTPS Anthropic/OpenAI + `subagent` tool), per-object byte breakdown, complete 35-workload 7-trial interleaved tables on both Apple M3 Ultra and Apple M5, hardware counter micro-ops (`ns/op` and `ps/op`), full Metal 3 / Metal 4 crossover sweeps, and honest roofline analysis.
