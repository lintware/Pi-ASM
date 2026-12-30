<h1 align="center">Pi-ASM</h1>

<p align="center">
  <strong>A native macOS Apple Silicon port of Pi in pure ARM64 assembly and Metal.</strong>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/hero-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/hero-light.svg">
    <img alt="Pi-ASM disk footprint: Pi 1.4.0 npm install 156 MB vs Pi-ASM single binary 101.8 KB, about 1,500x smaller." src="bench/charts/hero-light.svg">
  </picture>
</p>

<p align="center">
  <a href="#quickstart">Quickstart</a> &middot;
  <a href="#benchmarks">Benchmarks</a> &middot;
  <a href="#providers-and-configuration">Providers</a> &middot;
  <a href="#architecture-and-tests">Architecture</a> &middot;
  <a href="BENCHMARKS.md">Full benchmarks</a>
</p>

Pi-ASM is a native macOS Apple Silicon port of the [Pi](https://github.com/earendil-works/pi) coding agent harness (v1.4.0). It streams from Anthropic, OpenAI, and compatible providers, edits files, runs shell commands, runs parallel subagents, and includes an interactive terminal UI with a `/model` switcher. The harness is written in 22,817 lines of ARM64 assembly plus Metal GPU kernels, with no C or Objective-C files in `src/`, compiling to a single 101.8 KB binary.

## Quickstart

Requires macOS on Apple Silicon (M1 through M5) with Xcode Command Line Tools.

```bash
make -j8
make check-pure-asm
./build/pi-metal-test
./build/pi-metal --tui
```

## Benchmarks

Measured on Apple M3 Ultra against real Pi 1.4.0 on Node 25.7 ([method and hardware](BENCHMARKS.md#method-and-conditions)). All Apple M3 Ultra timings and memory figures come from a fresh run of the current code. The Apple M5 was not measured again, so its figures still come from an older build.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/readme-startup-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/readme-startup-light.svg">
    <img alt="Cold start (--help) on Apple M3 Ultra: Pi 1.4.0 takes 189.48 ms vs Pi-ASM 4.51 ms (42.0x faster), linear scale from 0 ms." src="bench/charts/readme-startup-light.svg">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/readme-memory-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/readme-memory-light.svg">
    <img alt="Peak memory (RSS) on Apple M3 Ultra: cold start 119.5 MB vs 2.7 MB, local Anthropic SSE 20 turns 170.9 MB vs 5.4 MB (31.4x less), TUI 10k-line scroll 176.3 MB vs 3.8 MB (45.9x less)." src="bench/charts/readme-memory-light.svg">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/readme-subagents-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/readme-subagents-light.svg">
    <img alt="4,096 subagents (scripted answers, no model involved) on Apple M3 Ultra: total time 51.89 ms vs 2.457 ms (21.1x faster), peak memory 219.0 MB vs 6.5 MB (33.6x less)." src="bench/charts/readme-subagents-light.svg">
  </picture>
</p>

Where the work is bound by the macOS kernel (`posix_spawn` for `bash`), APFS and DRAM throughput, or local loopback TCP sockets, the speedup is much smaller:

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/readme-honest-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/readme-honest-light.svg">
    <img alt="Where the speedup is smaller over Pi 1.4.0 on Apple M3 Ultra: bash commands 1.40x, transcript 100,000 messages 1.88x, local test server stream 4.91x, multi-file edits 5.47x." src="bench/charts/readme-honest-light.svg">
  </picture>
</p>

| Workload | Pi 1.4.0 | Pi-ASM | Result |
|---|---:|---:|---:|
| Install size | 156 MB | 101.8 KB | about 1,500x smaller |
| Cold start (--help) | 189.48 ms | 4.51 ms | 42.0x faster |
| Tool dispatch (100k ops) | 255.88 ms | 7.968 ms | 32.1x faster |
| Local OpenAI SSE (20 turns) | 40.57 ms | 8.265 ms | 4.91x faster |
| 4,096 subagents (scripted) | 51.89 ms | 2.457 ms | 21.1x faster |
| TUI 10k-line scroll | 0.1748 ms/f | 0.0060 ms/f | 29.0x faster |

See [BENCHMARKS.md](BENCHMARKS.md) for all 37 workloads on Apple M3 Ultra and Apple M5, hardware counter micro-ops, Metal 3/4 CPU-vs-GPU crossover sweeps, binary size audit, and roofline analysis.

## Providers and Configuration

`build/pi-metal` streams directly over HTTPS/TLS via lazy `dlopen("/usr/lib/libcurl.4.dylib")` to Anthropic Messages (`/v1/messages`) and OpenAI Chat Completions (`/v1/chat/completions`, plus `/v4/chat/completions` gateways such as Z.AI) with multi-turn tool calling (`read`, `write`, `edit`, `ls`, `find`, `grep`, `bash`, and `subagent`). Inside `--tui`, type `/model` to filter and switch provider, endpoint, wire model, and footer context window on the fly.

<details>
<summary>Provider presets, catalog discovery, and usage examples</summary>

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

Inside `--tui`, type `/model` to open the live-filtered model switcher (`Up`/`Down` + `Enter` to swap provider, endpoint, wire model, and footer context window instantaneously), or run `/model opencode/deepseek-v4.1-flash-ultra-fast` directly.

</details>

<details>
<summary>CLI flags, offline modes, TUI commands, and environment variables</summary>

```bash
./build/pi-metal --mock -p "offline deterministic smoke test"
./build/pi-metal --mock --mode json -p "emit structured json events"
./build/pi-metal --mock --mode rpc
./build/pi-metal --mock --subagents 256 "parallel worker prompt"
./build/pi-metal --session ./session.jsonl -p "persist transcript to v3 jsonl"
./build/pi-metal-bench all
```

- **Flags**: `-v`/`--version`, `-h`/`--help`, `--list-models`, `-p`/`--print`, `--mode text|json|rpc`, `--tui`, `--subagents N`, `--session F`, `--no-session`, `--provider P`, `--model M`, `--base-url URL`, `--api-key-env VAR`, `--max-tokens N`, `--system PROMPT`, `--skill FILE`, `--mock`
- **TUI commands**: `/help`, `/model`, `/provider`, `/compact`, `/clear`, `/settings`, `/subagents`, `/trust-extension FILE`, `/quit`, `!cmd`
- **Env vars**: `ANTHROPIC_API_KEY`, `ANTHROPIC_BASE_URL`, `OPENAI_API_KEY`, `OPENAI_BASE_URL`, `OPENCODE_API_KEY`, `XAI_API_KEY`, `DEEPSEEK_API_KEY`, `OPENROUTER_API_KEY`, `DASHSCOPE_API_KEY`, `MIMO_API_KEY`, `BASETEN_API_KEY`, `ZAI_API_KEY`, `PI_MODEL`, `PI_IMAGE_PATH`, `PM_ENV_ONLY`

</details>

<details>
<summary>Skills, images and native extensions</summary>

```bash
./build/pi-metal --skill ./SKILL.md -p "review this"
PI_IMAGE_PATH=./screenshot.png ./build/pi-metal -p "what is wrong here?"
```

- **Skills**: `--skill` puts the text of a skill file (up to 64 KiB, without its front matter) before a one-shot prompt.
- **Images**: `PI_IMAGE_PATH` attaches a PNG or JPEG (up to 3 MiB) to the latest user message, for Anthropic and OpenAI. It applies to every request while it is set.
- **Extensions**: `/trust-extension /absolute/path.dylib` in the TUI adds slash commands from a native library. It runs inside the program with all your rights and without a sandbox, so load only libraries you have checked.

An extension exports `pm_extension_init_v1`, declared in `include/pi_metal.h`. During that call it registers up to 32 commands, with permanent names of 1 to 63 letters, digits, `_` or `-`. Zero means success, anything else undoes the registrations. Handlers run one at a time on the TUI thread. Their arguments are valid only during the call, and the text they return must stay valid. `tests/probe.S` is a complete example.

</details>

## Architecture and Tests

Twenty-two `.S` modules (22,817 lines) using ARM64 assembly, NEON SIMD, and 5 Metal 3/4 compute kernels compile with zero `.c` or `.m` files in `src/` (enforced by `make check-pure-asm`). The `101.8 KB` Mach-O production binary (`47.4 KB` gzip-9) links only 4 system dylibs (`libSystem`, `libobjc`, `libz`, `Metal`), fits inside 5 `__TEXT` pages with `0 B` of on-disk `__DATA` and `10 B` of `__cstring`, and persists transcripts in v3 JSONL sessions.

<details>
<summary>Build outputs, module layout, and subagent tool architecture</summary>

| Binary | Role |
|---|---|
| `build/pi-metal` | `101.8 KB` 100% pure-ASM production CLI, interactive TUI, live HTTPS streaming client, and Metal 3/4 host (4 linked dylibs) |
| `build/pi-metal-test` | All 27 ported Pi and pure-ASM test suites linking the exact same `build/asm_*.o` objects |
| `build/pi-metal-bench` | Micro-ops, end-to-end workloads, local test server SSE streaming API, and Metal 3/4 crossover sweeps |

| Layer | Modules (`src/asm/*.S`, `src/metal/*`) | Responsibility |
|---|---|---|
| Hot-Path Primitives | `pm_clock_arena.S`, `pm_hash_str.S`, `pm_ring.S`, `pm_json_sse.S`, `pm_dispatch.S`, `pm_tui_diff.S` | `cntvct_el0` timing, bump arena, LSE `casal` ABA slab, SPSC/MPMC/Chase-Lev queues, 64-byte NEON string/JSON/SSE scanners, `1.24-1.77 ns` minimal-hash tool lookup, 16-byte cell NEON TUI diff |
| Providers & Catalog | `pm_provider.S`, `pm_catalog.S`, `pack_prov.py` | Lazy `libcurl` HTTPS streaming for Anthropic + OpenAI (`/v1` & `/v4`), `x-opencode-session` routing, zlib-9 packed schemas, Grok Build / OpenCode / Pi catalog discovery, env-first key resolver |
| Agent, Tools & Subagents | `pm_agent.S`, `pm_tools.S`, `pm_subagent.S`, `pm_session.S`, `pm_json.S`, `pm_stream.S`, `pm_runtime.S`, `pack_tools.py` | Pi agent loop, parallel tool execution, hooks, steering/follow-up queues, 7 core tools (`read`, `write`, `edit`, `bash`, `grep`, `find`, `ls`) + 8th model-callable `subagent` tool, v3 JSONL sessions + compaction |
| Metal 3 & Metal 4 GPU | `pm_metal.S`, `pm_kernels.metal`, `pack_metal.py` | Direct `objc_msgSend` Metal host (zero ObjC metadata, zero CoreFoundation), 5 shared-UMA compute kernels across Metal 3 and native Metal 4 (`MTL4CommandQueue`, `MTLResidencySet`, `MTLSharedEvent`) |
| Native TUI & CLI | `pm_tui.S`, `pm_tui_app.S`, `pm_cli.S`, `pm_main.S`, `include/pm_asm_abi.inc` | Double-buffered synchronized-output TUI (`Pi-ASM` emblem, borderless transcript, markdown/code bands, inline `/model` picker, rule editor, 2-line footer), CLI flags, LF-only JSONL RPC, 4-byte `_main` |

`subagent` is registered as a first-class 8th tool wired directly to the Chase-Lev work-stealing `pm_subagent_pool_t`, supporting single `task` or parallel `tasks` fan-out, `max_concurrency`/`model`/`system` overrides, and cooperative parent abort propagation. See [BENCHMARKS.md](BENCHMARKS.md) for the exact per-object `.o` byte table and Mach-O segment audit.

</details>

<details>
<summary>27/27 ported Pi and pure-ASM test suites</summary>

All 27 suites in `tests/test_pi_ported.c` link `build/asm_*.o` and pass with zero warnings (`-Wall -Wextra -Wpedantic -Werror`) on Apple M3 Ultra (Metal 3), alongside `make check-pure-asm`. The first 24 were also run on Apple M5 (Metal 4):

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
19. Anthropic Messages API loopback test (SSE deltas, `x-api-key`, `anthropic-version`, multi-turn `tool_use` -> `tool_result`)
20. OpenAI Chat Completions API loopback test (SSE chunked `tool_calls`, `Authorization: Bearer`, multi-turn `tool` role round-trip)
21. Fast ARM64 `_pm_tool_dispatch_asm` lookup parity across all 8 built-in tools, dynamic registrations, and miss paths
22. Real macOS PTY end-to-end interactive TUI test verifying the original `Pi-ASM` emblem, CSI/arrow editing, `/help`, and `/quit`
23. Grok Build, OpenCode, and Pi catalog discovery, `PM_ENV_ONLY`, `/v4` gateway routing, and live PTY `/model` picker switching
24. OpenCode Go / `opencode.ai` loopback test verifying a stable per-session `x-opencode-session: ses_...` header on OpenCode endpoints and omission elsewhere
25. Skill files: front matter, size limits, binary and missing files
26. Images that are not regular PNG or JPEG files are refused before anything is sent
27. Native extensions: no automatic loading, no relative paths, no scripts

</details>

## Contributing

Bug reports, tests and pull requests are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) explains the setup, the rules for the code and how to test a change.

## License

MIT, see [LICENSE](LICENSE). Pi-ASM is a port of [Pi](https://github.com/earendil-works/pi) by Earendil Inc., which is also MIT licensed.
