<p align="center">
  <img src="bench/hero.svg" alt="Pi-ASM: A coding agent harness rewritten in 100% pure ARM64 assembly and Metal 3/4" width="100%">
</p>

<p align="center">
  <img src="https://img.shields.io/static/v1?label=ISA&message=ARM64+ASM&color=2b2e35&labelColor=17181a&style=flat-square" alt="ARM64 ASM">
  <img src="https://img.shields.io/static/v1?label=GPU&message=Metal+3+%26+4&color=2b2e35&labelColor=17181a&style=flat-square" alt="Metal 3 and 4">
  <img src="https://img.shields.io/static/v1?label=Platform&message=macOS+Apple+Silicon&color=2b2e35&labelColor=17181a&style=flat-square" alt="macOS Apple Silicon">
  <img src="https://img.shields.io/static/v1?label=C%2FObjC&message=Zero+in+src%2F&color=2b2e35&labelColor=17181a&style=flat-square" alt="Zero C or ObjC">
  <img src="https://img.shields.io/static/v1?label=Tests&message=24%2F24+passing&color=2b2e35&labelColor=17181a&style=flat-square" alt="24 of 24 tests passing">
</p>

<p align="center">
  A native macOS Apple Silicon port of the <a href="https://github.com/earendil-works/pi">Pi</a> coding agent harness (<code>v1.4.0</code>) written in 100% pure ARM64 assembly, NEON SIMD, and Metal 3/4: 20 <code>.S</code> modules (22,262 lines), zero <code>.c</code> or <code>.m</code> files in <code>src/</code>, and a single 101.8 KB Mach-O binary.
</p>

---

## Headline Benchmarks

Measured on Apple M3 Ultra (macOS 15.6, Metal 3) with 1 warmup + median of 7 strictly interleaved alternating trials against real `@earendil-works/pi-coding-agent` v1.4.0 on Node v25.7.0. Full Apple M3 Ultra and Apple M5 (Metal 4) tables live in [BENCHMARKS.md](BENCHMARKS.md).

| Metric | Real Pi 1.4.0 (Node.js) | Pi-ASM (Pure ARM64 ASM) |
|---|---:|---:|
| **On-disk footprint** | `156 MB` npm install | **`101.8 KB`** Mach-O (`47.2 KB` gzip-9, `0 B` `__DATA`, ~1,533x smaller) |
| **Cold CLI startup (`--help`)** | `202.45 ms` (`119.9 MB` RSS) | **`4.39 ms`** (**46.2x**, `2.7 MB` RSS) |
| **Cold CLI startup (`--version`)** | `164.84 ms` (`106.2 MB` RSS) | **`4.60 ms`** (**35.9x**, `2.7 MB` RSS) |
| **ARM64 tool table lookup (`cntvct_el0`)** | n/a (JS dispatch) | **`1.24 ns/op`** Apple M5 (`1.79 ns/op` M3 Ultra) |
| **Tool parse + validate + dispatch (`100k` ops)** | `278.69 ms` (`170.9 MB` RSS) | **`8.33 ms`** (**33.5x**, `6.99 ms` on M5, `2.7 MB` RSS) |
| **Live OpenAI SSE stream + tool call (`20` turns)** | `47.15 ms` (`174.6 MB` RSS) | **`9.96 ms`** (**4.73x**, **26.5x** less RAM at `6.6 MB`) |
| **Live Anthropic SSE stream + tool use (`20` turns)** | `44.35 ms` (`176.8 MB` RSS) | **`9.60 ms`** (**4.62x**, **31.6x** less RAM at `5.6 MB`) |
| **Sustained agent loop (`1,000` turns)** | `34.40 ms` (`172.0 MB` RSS) | **`1.515 ms`** (**22.7x**, **30.9x** on M5, `3.4 MB` RSS) |
| **Concurrent subagents (`4,096` fan-out)** | `59.95 ms` (`211.2 MB` RSS) | **`2.400 ms`** (**25.0x**, **33.0x** less RAM; **184.1x** skewed steal) |
| **TUI `10k`-line scroll (`100x30`, `300` frames)** | `0.1983 ms/f` (`269.9 MB` RSS) | **`0.0062 ms/f`** (**32.0x**, **71.0x** less RAM at `3.8 MB`) |
| **Metal 3 UMA grep (`256 MB` / `8`-pat `64 MB`)** | `4.49 ms` / `8.60 ms` | **`0.541 ms`** (`495.9 GB/s`, **8.3x**) / **`0.420 ms`** (**20.5x**) |
| **Metal 3 FNV-1a batch hash + score (`64k` docs)** | `1,191.8 ms` | **`2.591 ms`** (**460.0x** M3 Ultra; **385.6x** M5 Metal 4) |

<p align="center">
  <img src="bench/benchmarks.svg" alt="Pi-ASM vs real Pi 1.4.0 interleaved latency benchmark chart" width="100%">
</p>

See [BENCHMARKS.md](BENCHMARKS.md) for all 37 interleaved workloads on M3 Ultra and M5, `cntvct_el0` micro-op counters (`986 ps` arena alloc, `1.96 ns` SPSC, `62.2 ns` zero-copy JSON parse), Metal 3/4 CPU-vs-GPU crossover sweeps, and honest roofline analysis.

---

## Quickstart

Requires macOS on Apple Silicon (M1 through M5) with Xcode Command Line Tools.

```bash
make -j8
make check-pure-asm
./build/pi-metal-test
./build/pi-metal --tui
```

| Binary | Role |
|---|---|
| `build/pi-metal` | `101.8 KB` 100% pure-ASM production CLI, interactive TUI, live HTTPS streaming client, and Metal 3/4 host (`4` linked dylibs) |
| `build/pi-metal-test` | All 24 ported Pi and pure-ASM test suites linking the exact same `build/asm_*.o` objects |
| `build/pi-metal-bench` | Micro-ops, end-to-end workloads, live SSE streaming API, and Metal 3/4 crossover sweeps |

---

## Live Providers & Interactive `/model` Switcher

`build/pi-metal` streams directly over HTTPS/TLS via lazy `dlopen("/usr/lib/libcurl.4.dylib")` to Anthropic Messages (`/v1/messages`) and OpenAI Chat Completions (`/v1/chat/completions`, plus `/v4/chat/completions` gateways such as Z.AI) with full multi-turn tool calling (`read`, `write`, `edit`, `ls`, `find`, `grep`, `bash`, and `subagent`).

Pure ARM64 `pm_catalog.S` ships built-in presets (`anthropic`, `openai`, `opencode`, `opencode-go`, `xai`, `deepseek`, `openrouter`) and automatically discovers runtime catalogs from:

- **Grok Build**: `~/.grok/config.toml` (`[model_providers.*]`, `[model.*]`, `[auth_provider.*]`, `[models] default`)
- **OpenCode**: `~/.config/opencode/opencode.jsonc`, `opencode.json`, and targeted NEON scans of `~/.cache/opencode/models.json`, with automatic per-session `x-opencode-session` headers for direct `opencode.ai` / `opencode-go` access
- **Pi**: `~/.pi/agent/models.json`

API keys are never embedded in binaries, catalogs, logs, or transcripts. Environment variables (`--api-key-env`, provider `*_API_KEY`, or Keyholder `kh run` bindings) always take top precedence, with optional transient local harness resolution immediately zeroed after header setup (disable with `PM_ENV_ONLY=1`).

```bash
# Discover all configured providers and models
./build/pi-metal --list-models

# OpenCode (direct HTTPS with automatic x-opencode-session header)
./build/pi-metal --provider opencode --model deepseek-v4.1-flash-ultra-fast --tui
./build/pi-metal --model opencode/deepseek-v4.1-flash-ultra-fast -p "Summarize src/asm/pm_catalog.S"

# Grok Build
./build/pi-metal --provider grok --model deepseek-v4.1-flash --tui
./build/pi-metal --provider grok --model glm-5.3-flash-zai -p "List src/asm files"

# Anthropic & OpenAI
export ANTHROPIC_API_KEY="<your-key>"
./build/pi-metal --provider anthropic --tui

# Local OpenAI-compatible gateway (zero cloud spend)
./build/pi-metal --provider openai --base-url http://127.0.0.1:8081/v1 --model qwen4-35b-a3b -p "Read Makefile"
```

Inside `--tui`, type `/model` to open the live-filtered model switcher (filter by name, `Up`/`Down` + `Enter` to swap provider, endpoint, wire model, and footer context window instantaneously), or run `/model opencode/deepseek-v4.1-flash-ultra-fast` directly.

<details>
<summary><strong>CLI Flags, Offline Modes &amp; Environment Variables</strong></summary>

```bash
./build/pi-metal --mock -p "offline deterministic smoke test"
./build/pi-metal --mock --mode json -p "emit structured json events"
./build/pi-metal --mock --mode rpc
./build/pi-metal --mock --subagents 256 "parallel worker prompt"
./build/pi-metal --session ./session.jsonl -p "persist transcript to v3 jsonl"
./build/pi-metal-bench all
```

- **Flags**: `-v`/`--version`, `-h`/`--help`, `--list-models`, `-p`/`--print`, `--mode text|json|rpc`, `--tui`, `--subagents N`, `--session F`, `--no-session`, `--provider P`, `--model M`, `--base-url URL`, `--api-key-env VAR`, `--max-tokens N`, `--system PROMPT`, `--mock`
- **TUI commands**: `/help`, `/model`, `/provider`, `/compact`, `/clear`, `/settings`, `/subagents`, `/quit`, `!cmd`
- **Env vars**: `ANTHROPIC_API_KEY`, `ANTHROPIC_BASE_URL`, `OPENAI_API_KEY`, `OPENAI_BASE_URL`, `OPENCODE_API_KEY`, `XAI_API_KEY`, `DEEPSEEK_API_KEY`, `OPENROUTER_API_KEY`, `DASHSCOPE_API_KEY`, `MIMO_API_KEY`, `BASETEN_API_KEY`, `ZAI_API_KEY`, `PI_MODEL`, `PM_ENV_ONLY`

</details>

---

## Architecture

Zero `.c` or `.m` files exist in `src/` (enforced by `make check-pure-asm`). Production binaries link only 4 system dylibs (`libSystem`, `libobjc`, `libz`, `Metal`) and fit inside 5 `__TEXT` pages with `0 B` of on-disk `__DATA` and `10 B` of `__cstring`.

| Layer | Modules (`src/asm/*.S`, `src/metal/*`) | Responsibility |
|---|---|---|
| **Hot-Path Primitives** | `pm_clock_arena.S`, `pm_hash_str.S`, `pm_ring.S`, `pm_json_sse.S`, `pm_dispatch.S`, `pm_tui_diff.S` | `cntvct_el0` timing, bump arena, LSE `casal` ABA slab, SPSC/MPMC/Chase-Lev queues, 64-byte NEON string/JSON/SSE scanners, `1.24-1.79 ns` minimal-hash tool lookup, 16-byte cell NEON TUI diff |
| **Providers & Catalog** | `pm_provider.S`, `pm_catalog.S`, `pack_prov.py` | Lazy `libcurl` HTTPS streaming for Anthropic + OpenAI (`/v1` & `/v4`), `x-opencode-session` routing, zlib-9 packed schemas, Grok Build / OpenCode / Pi catalog discovery, env-first key resolver |
| **Agent, Tools & Subagents** | `pm_agent.S`, `pm_tools.S`, `pm_subagent.S`, `pm_session.S`, `pm_json.S`, `pm_stream.S`, `pm_runtime.S`, `pack_tools.py` | Pi agent loop, parallel tool execution, hooks, steering/follow-up queues, 7 core tools (`read`, `write`, `edit`, `bash`, `grep`, `find`, `ls`) + 8th model-callable `subagent` tool, v3 JSONL sessions + compaction |
| **Metal 3 & Metal 4 GPU** | `pm_metal.S`, `pm_kernels.metal`, `pack_metal.py` | Direct `objc_msgSend` Metal host (zero ObjC metadata, zero CoreFoundation), 5 shared-UMA compute kernels across Metal 3 and native Metal 4 (`MTL4CommandQueue`, `MTLResidencySet`, `MTLSharedEvent`) |
| **Native TUI & CLI** | `pm_tui.S`, `pm_tui_app.S`, `pm_cli.S`, `pm_main.S`, `include/pm_asm_abi.inc` | Double-buffered synchronized-output TUI (`Pi-ASM` emblem, borderless transcript, markdown/code bands, inline `/model` picker, rule editor, 2-line footer), CLI flags, LF-only JSONL RPC, 4-byte `_main` |

`subagent` is registered as a first-class 8th tool wired directly to the Chase-Lev work-stealing `pm_subagent_pool_t`, supporting single `task` or parallel `tasks` fan-out, `max_concurrency`/`model`/`system` overrides, and cooperative parent abort propagation. See [BENCHMARKS.md](BENCHMARKS.md) for the exact per-object `.o` byte table and Mach-O segment audit.

---

## Verification

<details>
<summary><strong>24/24 Ported Pi &amp; Pure-ASM Test Suites</strong> (click to expand)</summary>

All 24 suites in `tests/test_pi_ported.c` link `build/asm_*.o` and pass with zero warnings (`-Wall -Wextra -Wpedantic -Werror`) on both Apple M3 Ultra (Metal 3) and Apple M5 (Metal 4), alongside `make check-pure-asm`:

1. ARM64 ASM bump arena and ABA-tagged lock-free slab allocator
2. ARM64 ASM SPSC, multi-threaded Vyukov MPMC, and Chase-Lev work-stealing queues
3. ARM64 NEON `fnv1a64`, `wyhash64`, hardware `crc32c`, `memchr`, `count_byte`, `memeq`, `find_substr`, `to_lower`, `u32_to_ascii`
4. Strict JSON parse/stringify, streaming partial JSON salvage, and incremental SSE decoder
5. LF-only JSONL framing preserving U+2028/U+2029 inside strings
6. Pi `truncateHead`, `truncateTail`, and `truncateLine` boundary rules
7. Core `read`, `write`, and `edit` tools (line/byte caps, offsets, PNG sniff, multi-edit, BOM+CRLF preservation, fuzzy match, duplicate/overlap rejection)
8. Edit edge cases (600-line gap collapse, non-incremental matching, atomic failure, EACCES, legacy `oldText`/`newText` `prepareArguments`)
9. Core `bash`, `ls`, `find`, and `grep` tools (exit codes, `128+sig` signals, timeout, `commandPrefix`, dotfiles, globs, context lines)
10. Agent loop core (truncated `length` stop guard, parallel completion-order vs source-order results, `beforeToolCall` blocking, monotonic `durationMs`, `continue`, `reset`)
11. Agent loop advanced (`transformContext`, `missingToolError`, `afterToolCall` overrides, all-must-terminate batch rule, tool loadout diffing, post-settlement `onUpdate` suppression)
12. Session v3 JSONL persistence, reload, `context_edit`, and compaction projection
13. Session branching projection and TUI markdown + subagent grid rendering
14. Subagent pool fan-out/fan-in (256 concurrent subagents and pre-aborted batch handling)
15. Subagent bounded concurrency enforcement and mid-flight abort stopping queued tasks
16. TUI synchronized output framing, zero-byte static diff, and single-cell dirty tracking
17. Bit-exact Metal 3 (M3 Ultra) and Metal 4 (M5) GPU vs CPU ASM parity across all 5 compute kernels
18. Model-callable 8th `subagent` tool (single task, parallel `tasks` fan-out, `max_concurrency`, parent abort propagation)
19. Live Anthropic Messages API loopback test (SSE deltas, `x-api-key`, `anthropic-version`, multi-turn `tool_use` -> `tool_result`)
20. Live OpenAI Chat Completions API loopback test (SSE chunked `tool_calls`, `Authorization: Bearer`, multi-turn `tool` role round-trip)
21. Fast ARM64 `_pm_tool_dispatch_asm` lookup parity across all 8 built-in tools, dynamic registrations, and miss paths
22. Real macOS PTY end-to-end interactive TUI test verifying the original `Pi-ASM` emblem, CSI/arrow editing, `/help`, and `/quit`
23. Grok Build, OpenCode, and Pi catalog discovery, `PM_ENV_ONLY`, `/v4` gateway routing, and live PTY `/model` picker switching
24. OpenCode Go / `opencode.ai` loopback test verifying a stable per-session `x-opencode-session: ses_...` header on OpenCode endpoints and omission elsewhere

</details>

---

**Deep Dive:** Read [BENCHMARKS.md](BENCHMARKS.md) for the full 3-way Mach-O binary size audit, per-object byte breakdown, complete 37-workload Apple M3 Ultra and Apple M5 tables, hardware counter micro-ops, Metal 3/4 crossover sweeps, and roofline analysis.

## License

MIT, see [LICENSE](LICENSE). Pi-ASM is a port of [Pi](https://github.com/earendil-works/pi) by Earendil Inc., which is also MIT licensed.
