# Pi-ASM

100% pure ARM64 assembly + NEON + Metal 3 / Metal 4 native macOS Apple Silicon port of the [Pi](https://github.com/earendil-works/pi) coding agent harness (`@earendil-works/pi-coding-agent` v1.4.0).

**Zero `.c` and zero `.m` source files exist in `src/` or link into `build/pi-metal`.** Every production subsystem (CLI parser, agent loop, tool dispatch, all 7 core Pi tools plus model-callable `subagent`, zero-copy JSON/SSE/JSONL parser and serializer, live HTTPS/TLS streaming Anthropic Messages and OpenAI Chat Completions provider client via lazy `dlopen("/usr/lib/libcurl.4.dylib")` with direct `x-opencode-session` support for OpenCode Go / `opencode.ai`, Grok Build / OpenCode / Pi dynamic model catalog and runtime credential resolver, v3 session manager, Chase-Lev work-stealing subagent pool, Metal 3/4 host runtime, and double-buffered native TUI with original `Pi-ASM` emblem and interactive `/model` switcher) is hand-written in Darwin ARM64 `.S` assembly (`20` modules, `22,262` lines of assembly, verified by `make check-pure-asm`).

**Headline verified numbers (Apple M3 Ultra, macOS 15.6, 1 warmup + median of 7 strictly interleaved trials vs real Pi 1.4.0 on Node v25.7.0):**
- **101.8 KB pure-ASM Mach-O binary** (`104,312 B` on M3 Ultra, `104,248 B` on M5), with **0 bytes of on-disk `__DATA`**, **`10 B` of `__cstring`**, only **4 linked dylibs** (`libSystem`, `libobjc`, `libz`, `Metal`), full live HTTPS Anthropic + OpenAI streaming (including direct `x-opencode-session` routing for OpenCode Go / `opencode.ai`), Grok Build / OpenCode / Pi config discovery (`269` models parsed in `15.6 ms` on M5), native interactive TUI + `/model` switcher, and 8th `subagent` tool, vs **156 MB** for real Pi's npm install (~1,533x smaller on disk)
- **1.24 ns/op** ARM64 ASM tool table lookup on Apple M5 (`1.79 ns/op` on M3 Ultra, down from `2.40 ns` M5 / `3.07 ns` M3U in the earlier C+ASM build), **986 ps/op** (`0.986 ns/op`) bump arena allocation (`1.03 ns/op` M5), **1.96 ns/op** lock-free SPSC push+pop (`1.98 ns/op` M5), and **62.2 ns/op** zero-copy JSON tool-call parsing on both M3 Ultra and M5 (**1.55x to 1.73x faster** than Clang `-Oz -flto`)
- **35.9x to 46.2x** faster cold CLI startup (`4.60 ms` vs `164.8 ms` for `--version`; `4.39 ms` vs `202.5 ms` for `--help`) at **2.7 MB RSS** vs **106.2 MB RSS** (**39.3x** less memory)
- **33.5x to 102.7x** faster JSON tool-call parse + validate + dispatch (`125 ns` vs `12,834 ns` for 1 op; `8.33 ms` vs `278.69 ms` for 100k ops, `83.3 ns/op`; **`6.99 ms` / `69.9 ns/op`** on M5)
- **4.6x to 5.2x** faster live HTTP SSE streaming API round-trip with chunked tool calls (`9.96 ms` vs `47.15 ms` OpenAI SSE at **26.5x less RAM**: `6.6 MB` vs `174.6 MB`; `9.60 ms` vs `44.35 ms` Anthropic SSE at **31.6x less RAM**: `5.6 MB` vs `176.8 MB`; **5.2x / 5.1x** on M5)
- **71.3x** faster small-tree `ls` + `find` (`0.356 ms` vs `25.37 ms`) and **8.4x** faster 2,000-file traversal (`4.106 ms` vs `34.33 ms`)
- **7.3x** faster multi-file `edit` + unified diff + revert across 30 files / 180 hunks (`4.053 ms` vs `29.59 ms`)
- **1.30x to 1.36x** faster real `/bin/bash` subprocess round-trip (`28.35 ms` vs `36.91 ms` for 20 execs via `posix_spawn`, bounded by macOS process-creation floor)
- **7.3x** faster live JSONL RPC pipe round-trip (`0.490 ms` vs `3.554 ms` for 50 messages; **58.5x** faster RPC startup at `3.65 ms` vs `213.4 ms`; **9.7x / 62.5x** on M5)
- **9.9x** faster 10k-event JSONL append (`23.35 ms` vs `229.95 ms`), **7.5x** faster session reload, branch, `context_edit`, and compaction projection (`2.669 ms` vs `20.08 ms`), and **3.5x to 36x less RAM** across 1k to 100k transcript messages (`69.2 MB` vs `245.0 MB` at 100k messages)
- **22.7x to 58.7x** faster sustained multi-turn agent loop (`0.078 ms` vs `4.579 ms` for 100 turns; `1.515 ms` vs `34.40 ms` for 1,000 turns; **30.9x to 40.1x** on M5)
- **25.0x** faster 4,096-subagent fan-out/fan-in (`2.400 ms` vs `59.95 ms`, `6.4 MB` vs `211.2 MB` RSS = **33.0x** less RAM; **26.5x** on M5), **184.1x** faster on 10x skewed work-stealing (`0.867 ms` vs `159.60 ms`), and **16.9x** faster bounded-concurrency backpressure
- **15.5x to 65.1x** faster 100x30 TUI rendering across static diff (`65.1x`), editor updates (`58.1x`, **`68.4x`** M5), 10k-line scroll (`32.0x`, **71.0x less RAM**: `3.8 MB` vs `269.9 MB`), token streaming (`19.6x`), markdown/code styling (`33.8x`), and 64-subagent dashboards (`15.5x`)
- **495.9 GB/s** resident UMA grep scan at 256 MB on Metal 3 (`0.541 ms`, **8.3x** vs Pi JS, **8.7x** vs CPU NEON), **20.5x** faster 8-pattern simultaneous 64 MB scan (`0.420 ms` on M3 Ultra; **6.4x** on M5 Metal 4), and **460.0x** faster 64k-document FNV-1a batch hashing + scoring (`2.591 ms` vs `1,191.8 ms`, bit-exact parity; **385.6x** on M5 Metal 4)

![Pi-ASM vs real Pi 1.4.0 expanded benchmark comparison](bench/benchmarks.svg)

## Quickstart (macOS Apple Silicon)

```bash
make -j8
make check-pure-asm
./build/pi-metal-test
./build/pi-metal --tui
```

`make` produces three clean binaries linking the exact same pure-ASM production objects (`build/asm_*.o`):
- `build/pi-metal` (`101.8 KB` 100% pure ARM64 ASM production CLI + native TUI + live Anthropic/OpenAI/OpenCode/Grok Build streaming + Metal 3/4 runtime)
- `build/pi-metal-test` (all 24 ported Pi + pure-ASM test suites)
- `build/pi-metal-bench` (micro-ops, end-to-end workloads, live SSE streaming API, and Metal 3/4 sweeps)

## Live Provider Usage (Anthropic, OpenAI, OpenCode & Grok Build)

By default, `build/pi-metal` talks directly over HTTPS/TLS (lazy-loaded macOS `/usr/lib/libcurl.4.dylib`) to Anthropic Messages API (`/v1/messages`) or OpenAI Chat Completions API (`/v1/chat/completions`, plus `/v4/chat/completions` gateways such as Z.AI) with streaming SSE and full multi-turn tool calling (`read`, `write`, `edit`, `ls`, `find`, `grep`, `bash`, and `subagent`).

Pure ARM64 `pm_catalog.S` ships built-in presets (`anthropic`, `openai`, `opencode`, `opencode-go`, `xai`, `deepseek`, `openrouter`) and automatically discovers configured models and endpoints at runtime from:
- **Grok Build**: `~/.grok/config.toml` (`[model_providers.*]`, `[model.*]`, `[auth_provider.*]`, `[models] default`, skipping `hidden = true`)
- **OpenCode**: `~/.config/opencode/opencode.jsonc`, `~/.config/opencode/opencode.json`, `~/opencode.json`, and targeted NEON slice scans of `~/.cache/opencode/models.json` (`opencode` and `opencode-go`, including `opencode/deepseek-v4.1-flash-ultra-fast`; `pm_provider.S` automatically sends a stable per-session `x-opencode-session` header on `opencode.ai` and `opencode`/`opencode-go` requests so Pi-ASM connects directly with no local relay)
- **Pi**: `~/.pi/agent/models.json`

API keys are never stored in binaries, catalogs, logs, or transcripts. At request time, environment variables (`--api-key-env`, `OPENCODE_API_KEY`, `DASHSCOPE_API_KEY`, `MIMO_API_KEY`, `BASETEN_API_KEY`, `ZAI_API_KEY`, `XAI_API_KEY`, `DEEPSEEK_API_KEY`, `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, or Keyholder `kh run` bindings) always take top precedence, with optional transient local harness runtime resolution (immediately zeroed after setting curl headers; disable with `PM_ENV_ONLY=1`).

```bash
./build/pi-metal --list-models

./build/pi-metal --provider opencode --model deepseek-v4.1-flash-ultra-fast --tui
./build/pi-metal --model opencode/deepseek-v4.1-flash-ultra-fast -p "Summarize src/asm/pm_catalog.S"
./build/pi-metal --model opencode-go/deepseek-v4.1-flash --tui

./build/pi-metal --provider grok --model deepseek-v4.1-flash --tui
./build/pi-metal --provider grok --model glm-5.3-flash-zai -p "List src/asm files"
./build/pi-metal --model lintlabs/deepseek-v4.1-flash --tui

export ANTHROPIC_API_KEY="..."
./build/pi-metal -p "Inspect Makefile and summarize build targets"

./build/pi-metal --provider openai --base-url http://127.0.0.1:8081/v1 --model qwen4-35b-a3b --max-tokens 1024 -p "Read the first 2 lines of Makefile"
./build/pi-metal --provider anthropic --tui
```

Inside `--tui`, type `/model` to open the live filtered model selector (type to filter e.g. `deepseek-v4.1` or `grok`, `Up`/`Down` + `Enter` to switch provider, endpoint, wire model, and footer context window instantaneously), or run `/model opencode/deepseek-v4.1-flash-ultra-fast` or `/provider grok` directly.

### All CLI Flags & Offline Modes

```bash
./build/pi-metal --version
./build/pi-metal --help
./build/pi-metal --list-models
./build/pi-metal --mock -p "offline deterministic smoke test"
./build/pi-metal --mock --mode json -p "emit structured json events"
./build/pi-metal --mock --mode rpc
./build/pi-metal --mock --subagents 256 "parallel worker prompt"
./build/pi-metal --session ./session.jsonl -p "persist transcript to v3 jsonl"
./build/pi-metal-bench all
```

Supported flags: `-v` / `--version`, `-h` / `--help`, `--list-models`, `-p` / `--print`, `--mode text|json|rpc`, `--tui`, `--subagents N`, `--session F`, `--no-session`, `--provider P`, `--model M`, `--base-url URL`, `--api-key-env VAR`, `--max-tokens N`, `--system PROMPT`, `--mock`.

Supported environment variables: `ANTHROPIC_API_KEY`, `ANTHROPIC_BASE_URL`, `OPENAI_API_KEY`, `OPENAI_BASE_URL`, `OPENCODE_API_KEY`, `XAI_API_KEY`, `DEEPSEEK_API_KEY`, `OPENROUTER_API_KEY`, `DASHSCOPE_API_KEY`, `MIMO_API_KEY`, `BASETEN_API_KEY`, `ZAI_API_KEY`, `PI_MODEL`, `PM_ENV_ONLY`.

## Model-Callable `subagent` Tool

`subagent` is registered as a first-class 8th model-callable tool alongside `read`, `write`, `edit`, `ls`, `find`, `grep`, and `bash`, wired directly to the Chase-Lev work-stealing `pm_subagent_pool_t`:
- Accepts either a single `task` string or a `tasks` array of concurrent prompts
- Supports optional `max_concurrency`, `model`, and `system` overrides
- Propagates the parent agent's `pm_abort_signal_t` for cooperative mid-flight cancellation
- Returns structured per-subagent completion results directly into the parent conversation loop

## Architecture (0 C/ObjC Files in `src/`)

| Layer | Pure ARM64 `.S` / `.metal` Files | Responsibility |
|---|---|---|
| Hot-Path Primitives | `src/asm/pm_clock_arena.S`, `pm_hash_str.S`, `pm_ring.S`, `pm_json_sse.S`, `pm_dispatch.S`, `pm_tui_diff.S` | Hardware `cntvct_el0` timing (`1 GHz` / `1 ns` resolution), bump arena, LSE `casal` ABA-tagged lock-free slab, 128-byte cache-line separated SPSC/MPMC/Chase-Lev work-stealing queues, 64-byte NEON `memchr`/`count_byte`/`memeq`/`find_substr`/`to_lower`, single-pass NEON JSON string/structural scanner + escape serializer + SSE line scanner, fast 1.2-to-1.8 ns minimal-hash ARM64 tool table dispatch (`_pm_tool_dispatch_asm`), 16-byte-per-cell NEON TUI diff + UTF-8 codec |
| Live HTTP/TLS Provider & Catalog | `src/asm/pm_provider.S`, `src/asm/pack_prov.py`, `src/asm/pm_catalog.S` | Lazy `dlopen("/usr/lib/libcurl.4.dylib")` + `dlsym` loader, Anthropic Messages (`/v1/messages`) and OpenAI Chat Completions (`/v1` and `/v4` gateways) streaming SSE + non-SSE fallback, stable per-session `x-opencode-session` header for OpenCode Go / `opencode.ai` endpoints, zlib-9 packed tool schemas, pure ARM64 Grok Build (`~/.grok/config.toml`) + OpenCode (`opencode.jsonc` & NEON-sliced `models.json`) + Pi (`models.json`) model catalog discovery, and env-first runtime key resolution with immediate buffer zeroing |
| Agent Loop, Tools & Subagents | `src/asm/pm_agent.S`, `pm_tools.S`, `pack_tools.py`, `pm_subagent.S`, `pm_session.S`, `pm_json.S`, `pm_stream.S`, `pm_runtime.S` | Faithful Pi agent loop (`agent_start`..`agent_end`), sequential and parallel tool execution (completion-order `tool_execution_end`, source-order `toolResult`), length-truncated tool guard, hooks (`beforeToolCall`/`afterToolCall`/`finishTurn`/`transformContext`/`prepareArguments`), steering/follow-up queues, all 7 core Pi tools (`read`/`write`/`edit`/`bash` via `posix_spawn`+`/bin/bash`/`grep`/`find`/`ls`) + 8th `subagent` tool, v3 JSONL session manager + branching + compaction projection, work-stealing subagent pool, shared AAPCS64 prologue/epilogue and zlib-unpack helpers |
| Metal 3 & Metal 4 GPU | `src/asm/pm_metal.S`, `src/metal/pm_kernels.metal`, `src/metal/pack_metal.py` | Pure ARM64 ASM Metal host calling `objc_msgSend` directly (zero Objective-C metadata, zero CoreFoundation). `pack_metal.py` splits zlib-9 compressed selectors + `pm_gpu_grep_scan` (`1,275 B`) from lazy extra kernels (`1,822 B`) so `ld64 -dead_strip` keeps `build/pi-metal` tight while exposing all 5 MSL compute kernels (`pm_gpu_grep_scan`, `pm_gpu_multi_grep_scan`, `pm_gpu_batch_hash_score`, `pm_gpu_subagent_reduce`, `pm_gpu_batch_route`) on persistent shared UMA buffers across Metal 3 (macOS 15.6 M3 Ultra) and native Metal 4 (`MTL4CommandQueue`, `MTL4CommandAllocator`, `MTL4ArgumentTable`, `MTLResidencySet`, `MTLSharedEvent` on macOS 26+ M5) |
| Native TUI & CLI | `src/asm/pm_tui.S`, `pm_tui_app.S`, `pm_cli.S`, `pm_main.S`, `include/pm_asm_abi.inc` | Native interactive TUI in pure ARM64 ASM (original `Pi-ASM` rounded geometric mark + wordmark + `v1.4.0` + key hints + `ctrl+o` expandable help, borderless full-width transcript with tinted user/tool bands and markdown/code styling, inline live-filtered `/model` interactive picker, full-width horizontal-rule editor with CSI/SS3/Kitty key decoding, live provider SSE streaming redraws, `/help`/`/model`/`/provider`/`/compact`/`/clear`/`/settings`/`/subagents`/`!cmd` commands, and 2-line `cwd (branch)` + dynamic context% + `(provider) model` footer), double-buffered 16-byte cell screen with synchronized output (`\x1b[?2026h`..`\x1b[?2026l`), Pi-compatible CLI flags (`--list-models`, `--provider`, `--model`), LF-only JSONL RPC mode, and 4-byte `_main` trampoline |

## Ported Pi Test Suite (24/24 Passing)

All 24 test suites (`tests/test_pi_ported.c`) link the exact same pure-ASM production objects (`ASM_LIB_OBJS`) and pass with **0 compiler or assembler warnings** (`-Wall -Wextra -Wpedantic -Werror`) and **0 failures** on both Apple M3 Ultra (Metal 3) and Apple M5 (Metal 4), alongside `make check-pure-asm` (`0 C/ObjC files in src/`):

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
22. Real macOS PTY end-to-end interactive TUI test verifying the original `Pi-ASM` emblem/wordmark (`v1.4.0`, `ARM64`, key hints, 2-line footer, zero legacy block-logo glyphs/colors), arrow-key/CSI editing with exact prompt submission (zero leaked escape bytes or trailing `/`), `/help`, and clean `/quit` exit
23. Grok Build (`config.toml` + `auth_provider` command), OpenCode (`opencode.jsonc` + `models.json` slice + `auth.json`), and Pi (`models.json`) model catalog discovery, env-first key resolution (`PM_ENV_ONLY`), `/v4` gateway routing, and live PTY `/model` interactive picker switching (`opencode/deepseek-v4.1-flash-ultra-fast`, `zai/glm-5.3-flash-zai`)
24. OpenCode Go / `opencode.ai` loopback header test verifying a stable per-session `x-opencode-session: ses_...` header is sent across multi-turn requests (matched by `opencode.ai` URL and `opencode-go` provider name) and omitted on non-OpenCode endpoints

## Benchmarks & Binary Size Audit

See [BENCHMARKS.md](BENCHMARKS.md) for the exact 3-way Mach-O section breakdown (`216,216 B` v1 -> `71,080 B` v2 C `-Oz` mock-only -> `104,248 B` M3U / `104,200 B` M5 v3 100% pure ARM64 ASM with live HTTPS Anthropic/OpenAI + Grok Build/OpenCode/Pi catalog + faithful Pi 1.4.0 TUI + `subagent` tool), per-object byte breakdown, complete 37-workload 1-warmup + 7-trial interleaved tables on both Apple M3 Ultra and Apple M5, hardware counter micro-ops (`ns/op` and `ps/op`), full Metal 3 / Metal 4 crossover sweeps, and honest roofline analysis.
