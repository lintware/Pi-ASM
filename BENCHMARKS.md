# Benchmarks and Binary Size Audit

Pi-ASM (100% pure ARM64 assembly and Metal 3/4, zero `.c` or `.m` files in `src/`) compared against real `@earendil-works/pi-coding-agent` v1.4.0 on Homebrew Node.js v25 across Apple M3 Ultra and Apple M5.

## Summary

Pi-ASM is faster across every end-to-end CLI, tool, directory traversal, multi-edit, subprocess, RPC pipe, local test server HTTP SSE streaming (OpenAI and Anthropic), JSONL event append, session tree, transcript scaling, sustained agent loop, concurrent subagent, TUI, and large-buffer GPU workload on both machines tested.

Compared against our previous C `-Oz -flto -moutline` + ASM build (`223000f`, mock-only, 7 tools), rewriting the entire production engine in 100% pure ARM64 assembly while adding HTTPS/TLS Anthropic + OpenAI streaming (`pm_provider.S`) and the 8th model-callable `subagent` tool also sped up the core hot paths on both Macs:
- `pm_tool_dispatch_asm` lookup: `3.070 ns -> 1.788 ns` (`1.72x` faster) on M3 Ultra, and `2.400 ns -> 1.243 ns` (`1.93x` faster) on Apple M5
- `pm_json_parse` tool-call parse: `107.77 ns -> 62.18 ns` (`1.73x` faster) on M3 Ultra, and `96.21 ns -> 62.23 ns` (`1.55x` faster) on Apple M5
- End-to-end `tool_dispatch_100k`: `10.52 ms -> 8.33 ms` (`83.3 ns/op`, `33.5x` vs Pi) on M3 Ultra, and `8.81 ms -> 6.99 ms` (`69.9 ns/op`, `32.9x` vs Pi) on Apple M5; single-op `tool_dispatch_1` reached `125 ns` (`102.7x` vs Pi) on M3 Ultra and `166 ns` (`64.8x` vs Pi) on M5
- Local test server HTTP SSE streaming (20 turns, 700 to 780 SSE events, verified `4,480` streamed text chars + `20` chunked tool calls): `4.73x` OpenAI / `4.62x` Anthropic on M3 Ultra and `5.22x` OpenAI / `5.05x` Anthropic on M5 at 20x to 32x less RAM

Honest crossover exceptions are measured explicitly below: CPU ARM64 NEON beats Metal GPU whenever payload size sits below Metal's ~230 to 500 us command-submission floor (single-pattern grep <= 1 MB on M3 Ultra, <= 64 MB on 10-core M5, and L2-resident 65,536-slot state reduction on both machines).

## Method and Conditions

Every benchmark below ran **1 uncounted alternating warmup + 7 strictly interleaved alternating timed trials** (`A, B, A, B, ...`) on the same machine, comparing real `@earendil-works/pi-coding-agent` v1.4.0 on Node.js v25 against Pi-ASM (`build/pi-metal` and `build/pi-metal-bench`). Output checksums, streamed character counts, tool-call counts, match counts, branch projections, and XOR hashes were asserted for exact parity on every warmup and timed trial.

**Important caveats:**
- **Measured build vs current binary**: The timing tables below were measured on the `87,800 B` (M3 Ultra) and `87,736 B` (M5) 100% pure ARM64 ASM builds. The current binary is `104,248 B` (`101.8 KB`) on M3 Ultra and `104,200 B` (`101.8 KB`) on M5 after adding runtime catalog discovery (`pm_catalog.S`) and the interactive TUI (`pm_tui_app.S`). Timings have not yet been re-run on the `101.8 KB` binary.
- **Local test server streaming**: The OpenAI and Anthropic SSE streaming benchmarks run against a local Python loopback HTTP test server on the same machine, not a remote live model API.
- **Scripted agent loop and subagents**: The agent loop and concurrent subagent tests run with scripted answers and no language model.
- **GPU vs CPU comparison**: The Metal 3 and Metal 4 benchmarks compare GPU compute kernels against JavaScript running on the CPU (alongside Pi-ASM CPU NEON).

| Machine | Chip | CPU / GPU Cores | Unified RAM | OS | Metal Path | Node | Load Avg During Run |
|---|---|---|---|---|---|---|---|
| Mac Studio (`hcserver`) | Apple M3 Ultra | 28 CPU / 60 GPU | 96 GB | macOS 15.6 | Metal 3 | v25.7.0 | `3.89, 3.87, 4.95` |
| MacBook Air (on AC, 100%) | Apple M5 | 10 CPU / 10 GPU | 32 GB | macOS 26.6.2 | Metal 4 (`MTL4CommandQueue`) | v25.8.2 | `1.99, 5.69, 8.37` |

```bash
make -j8
make check-pure-asm
./build/pi-metal-test
PM_WARMUP=1 PM_TRIALS=7 python3 bench/run_interleaved.py build/pi-metal build/pi-metal-bench /path/to/@earendil-works/pi-coding-agent bench/pi_real_workload.mjs
```

<details>
<summary>Binary size audit (v1 216,216 B -> v2 71,080 B -> v3 104,248 B) and per-object .o breakdown</summary>

On Apple Silicon macOS, Mach-O segments are 16 KB (`16,384 B`) page-aligned, and macOS 26 `dyld` requires `LC_UUID`. An empty `puts("ok")` C program occupies `33,352 B` (2 pages + `__LINKEDIT`).

Moving from v2 (`223000f`, C `-Oz -flto -moutline`, mock-only, 7 tools, no HTTP/TLS client) to v3 (100% pure ARM64 assembly, 0 `.c`/`.m` files in `src/`) added live HTTPS/TLS Anthropic + OpenAI streaming (`pm_provider.S`, `8,032 B`), pure ARM64 Grok Build / OpenCode / Pi model catalog + runtime auth discovery (`pm_catalog.S`, `10,242 B`), the 8th model-callable `subagent` tool (`~1.1 KB`), and the faithful Pi 1.4.0 borderless interactive TUI + `/model` picker (`pm_tui_app.S`, `11,867 B`). All of it fits inside 5 `__TEXT` pages (`81,920 B`, `73,444 B` live payload) with `0 B` on-disk `__DATA` and `10 B` of `__cstring`:

| Segment / Metric | v1 C+ObjC+ASM (Mock, 7 tools) | v2 `223000f` C `-Oz`+ASM (Mock, 7 tools) | v3 Pure ASM M3 Ultra (Live HTTPS + Catalog + Pi TUI) | v3 Pure ASM M5 (Live HTTPS + Catalog + Pi TUI) |
|---|---:|---:|---:|---:|
| C / ObjC files in `src/` | `12` | `11` | `0` | `0` |
| Total Mach-O on disk | `216,216 B` (`211.1 KB`) | `71,080 B` (`69.4 KB`) | `104,248 B` (`101.8 KB`) | `104,200 B` (`101.8 KB`) |
| gzip-9 compressed | n/a | `33,950 B` (`33.2 KB`) | `48,311 B` (`47.2 KB`) | `48,281 B` (`47.1 KB`) |
| `__TEXT` segment (file) | `163,840 B` (10 pages) | `49,152 B` (3 pages) | `81,920 B` (5 pages) | `81,920 B` (5 pages) |
| `  __TEXT.__text` | `104,148 B` | `40,788 B` | `65,448 B` | `65,448 B` |
| `  __TEXT.__stubs` | `1,308 B` | `1,020 B` | `1,068 B` | `1,068 B` |
| `  __TEXT.__const` | `12,188 B` | `3,088 B` | `6,918 B` | `6,918 B` |
| `  __TEXT.__cstring` | `38,412 B` | `2,679 B` | `10 B` | `10 B` |
| `  __TEXT` live payload total | `156,056 B` | `47,575 B` | `73,444 B` | `73,444 B` |
| `__DATA_CONST` segment (file) | `16,384 B` (1 page) | `16,384 B` (1 page) | `16,384 B` (1 page) | `16,384 B` (1 page) |
| `  __DATA_CONST.__got` | `824 B` | `696 B` | `720 B` | `720 B` |
| `__DATA` segment (file) | `16,384 B` (1 page) | `0 B` (0 pages) | `0 B` (0 pages) | `0 B` (0 pages) |
| `  __DATA.__bss` (zerofill) | `~800 B` | `800 B` | `7,060 B` | `7,060 B` |
| `__LINKEDIT` segment (file) | `19,608 B` | `5,544 B` | `5,944 B` | `5,896 B` |
| Linked dylibs (`otool -L`) | `6` | `4` | `4` (lazy `dlopen` libcurl) | `4` (lazy `dlopen` libcurl) |
| Reference: real Pi 1.4.0 npm | `156 MB` | `156 MB` | `156 MB` (about 1,500x larger) | `156 MB` (about 1,500x larger) |

Per-object pure ARM64 ASM breakdown (`size build/asm_*.o`, before `ld64 -dead_strip`):

| Object (`src/asm/*.S`) | `__TEXT` (B) | `__DATA` / `__bss` (B) | Role |
|---|---:|---:|---|
| `asm_pm_tools.o` | `15,172` | `2,312` | Core 7 Pi tools (`read`, `write`, `edit`, `bash`, `grep`, `find`, `ls`) + zlib-9 string blob |
| `asm_pm_tui_app.o` | `11,867` | `4` | Faithful Pi 1.4.0 interactive TUI + inline filtered `/model` picker, markdown/tool bands, rule editor, live streaming, dynamic footer |
| `asm_pm_catalog.o` | `10,242` | `28` | Built-in provider presets + Grok Build TOML, OpenCode JSONC/cache NEON slice, and Pi `models.json` discovery + env-first runtime key resolver |
| `asm_pm_provider.o` | `8,032` | `2,376` | Live HTTPS Anthropic + OpenAI (`/v1` & `/v4`) streaming client + schemas + lazy `libcurl` loader |
| `asm_pm_metal.o` | `7,530` | `1,024` | Metal 3 + Metal 4 `objc_msgSend` host (`1,275 B` core + `1,822 B` dead-stripped extra shaders) |
| `asm_pm_agent.o` | `5,525` | `0` | Pi agent loop, parallel tool execution, hooks, steering/follow-up queues |
| `asm_pm_session.o` | `3,606` | `8` | Session v3 JSONL persistence, reload, branching, `context_edit`, compaction |
| `asm_pm_subagent.o` | `3,604` | `0` | Chase-Lev work-stealing subagent pool + model-callable 8th `subagent` tool |
| `asm_pm_json.o` | `2,945` | `0` | Zero-copy recursive-descent JSON parser + partial salvage + object lookup |
| `asm_pm_tui.o` | `2,658` | `0` | Double-buffered screen, row fill/hline, markdown/code styling, subagent grid, ANSI diff emitter |
| `asm_pm_cli.o` | `2,394` | `1,288` | CLI parser (`--list-models`, arbitrary `--provider`/`--model`), live/mock dispatch, JSON event stream, LF-only RPC loop |
| `asm_pm_runtime.o` | `2,092` | `8` | Shared AAPCS64 prologues/epilogues, buffers, messages, zlib unpack-once |
| `asm_pm_stream.o` | `1,554` | `0` | JSON serializer, incremental SSE decoder, LF-only JSONL framer |
| `asm_pm_hash_str.o` | `1,488` | `0` | NEON `memchr`/`count_byte`/`memeq`/`find_substr`/`to_lower`, FNV-1a, wyhash, CRC32C |
| `asm_pm_json_sse.o` | `1,044` | `0` | Single-pass NEON JSON string/structural scanner + escape copy + SSE line scan |
| `asm_pm_ring.o` | `600` | `0` | Lock-free SPSC, Vyukov MPMC, and Chase-Lev work-stealing deque |
| `asm_pm_tui_diff.o` | `592` | `0` | 16-byte-per-cell NEON TUI diff + UTF-8 codec + fast `u32` ASCII formatter |
| `asm_pm_dispatch.o` | `468` | `0` | Fast minimal-hash ARM64 tool lookup (`_pm_tool_dispatch_asm`) |
| `asm_pm_clock_arena.o` | `264` | `0` | `cntvct_el0` / `cntfrq_el0`, bump arena, LSE `casal` ABA-tagged slab |
| `asm_pm_main.o` | `4` | `0` | 1-instruction `b _pm_run_cli` entry trampoline |

Note: the entire pure ARM64 ASM engine including live HTTPS providers, Grok Build/OpenCode/Pi catalog discovery (`269` models parsed in `15.6 ms` on M5), and the faithful Pi 1.4.0 interactive TUI + `/model` picker stays inside 5 `__TEXT` pages (`73,444 B` live payload inside `81,920 B`) while keeping lazy catalog loading off the `--version`/`--help` path (`3.52 ms` warm `--version` on M5).

</details>

## 1. Startup and RPC Boot

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/bench-startup-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/bench-startup-light.svg">
    <img alt="Startup and RPC boot on Apple M3 Ultra: RPC JSONL boot 213.42 ms vs 3.65 ms (58.5x), cold --help 202.45 ms vs 4.39 ms (46.2x), cold --version 164.84 ms vs 4.60 ms (35.9x)." src="bench/charts/bench-startup-light.svg">
  </picture>
</p>

<details>
<summary>Full startup and RPC tables (Apple M3 Ultra and Apple M5)</summary>

**Apple M3 Ultra** (macOS 15.6, Node v25.7.0 vs `87,800 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| Cold startup (`--version`) | wall ms | `164.84` (`163.14`..`184.76`) | `4.60` (`4.38`..`9.08`) | 35.9x | `106.2 MB` vs `2.7 MB` |
| Cold startup (`--help`) | wall ms | `202.45` (`201.95`..`205.77`) | `4.39` (`4.11`..`5.25`) | 46.2x | `119.9 MB` vs `2.7 MB` |
| RPC JSONL boot (ready) | wall ms | `213.42` (`208.88`..`217.44`) | `3.65` (`3.06`..`4.00`) | 58.5x | (pipe process) |
| RPC JSONL pipe round-trip (50 msgs) | total ms | `3.554` (`3.40`..`3.81`) | `0.490` (`0.41`..`0.60`) | 7.3x | (pipe process) |

**Apple M5** (macOS 26.6.2, Node v25.8.2 vs `87,736 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| Cold startup (`--version`) | wall ms | `144.44` (`143.29`..`168.34`) | `4.60` (`4.32`..`5.11`) | 31.4x | `107.8 MB` vs `5.6 MB` |
| Cold startup (`--help`) | wall ms | `192.09` (`181.99`..`206.99`) | `4.75` (`4.36`..`5.50`) | 40.5x | `119.8 MB` vs `5.6 MB` |
| RPC JSONL boot (ready) | wall ms | `246.96` (`235.33`..`258.51`) | `3.95` (`3.77`..`5.05`) | 62.5x | (pipe process) |
| RPC JSONL pipe round-trip (50 msgs) | total ms | `4.900` (`4.65`..`5.61`) | `0.506` (`0.36`..`1.33`) | 9.7x | (pipe process) |

</details>

## 2. Tools, Files, and Sessions

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/bench-tools-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/bench-tools-light.svg">
    <img alt="Tools, files, and sessions on Apple M3 Ultra: tool dispatch 100k 278.69 ms vs 8.332 ms (33.5x), event stream 10k 229.95 ms vs 23.35 ms (9.9x), transcript 100k 107.64 ms vs 58.50 ms (1.84x), file tools 41.91 ms vs 4.556 ms (9.2x), bash 20 execs 36.91 ms vs 28.35 ms (1.30x), multi-file edit 29.59 ms vs 4.053 ms (7.3x)." src="bench/charts/bench-tools-light.svg">
  </picture>
</p>

<details>
<summary>Full tool, file, session, and cntvct_el0 micro-op tables (Apple M3 Ultra and Apple M5)</summary>

**Apple M3 Ultra** (Node v25.7.0 vs `87,800 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| Tool parse+validate+dispatch (1 op) | ns/op | `12,834` (`12,292`..`17,750`) | `125` (`125`..`167`) | 102.7x | `133.4 MB` vs `2.7 MB` |
| Tool parse+validate+dispatch (1k ops) | total ms | `4.871` (`4.159`..`5.518`) | `0.079` (`0.078`..`0.080`) | 61.4x | `135.6 MB` vs `2.7 MB` |
| Tool parse+validate+dispatch (10k ops) | total ms | `40.34` (`38.28`..`42.35`) | `0.808` (`0.790`..`0.853`) | 49.9x | `152.9 MB` vs `2.7 MB` |
| Tool parse+validate+dispatch (100k ops) | total ms | `278.69` (`272.37`..`282.03`) | `8.332` (`8.079`..`9.135`) | 33.5x | `170.9 MB` vs `2.7 MB` |
| File tools (50 reads + grep + 40 edits) | total ms | `41.91` (`36.73`..`50.44`) | `4.556` (`4.221`..`9.432`) | 9.2x | `135.5 MB` vs `2.8 MB` |
| Directory walk `ls`+`find` (50 files) | total ms | `25.37` (`23.48`..`26.72`) | `0.356` (`0.340`..`0.378`) | 71.3x | `134.4 MB` vs `2.7 MB` |
| Directory walk `ls`+`find` (2,000 files) | total ms | `34.33` (`32.86`..`37.20`) | `4.106` (`4.033`..`4.311`) | 8.4x | `135.6 MB` vs `2.8 MB` |
| Multi-file `edit`+diff+revert (30f/180h) | total ms | `29.59` (`27.46`..`59.54`) | `4.053` (`3.905`..`11.871`) | 7.3x | `140.1 MB` vs `2.7 MB` |
| Subprocess `bash` exec (20 `/bin/bash`) | total ms | `36.91` (`34.15`..`41.34`) | `28.35` (`25.49`..`30.79`) | 1.30x | `137.7 MB` vs `3.1 MB` |
| Event stream + JSONL append (10k) | total ms | `229.95` (`213.70`..`404.10`) | `23.35` (`22.74`..`25.73`) | 9.9x | `157.0 MB` vs `8.1 MB` |
| Session reload+branch+compact (500 msgs) | total ms | `20.08` (`17.43`..`23.74`) | `2.669` (`2.563`..`2.937`) | 7.5x | `135.9 MB` vs `3.6 MB` |
| Transcript memory scaling (1,000 msgs) | total ms | `1.476` (`1.425`..`1.634`) | `1.069` (`1.027`..`1.150`) | 1.38x | `133.1 MB` vs `3.7 MB` |
| Transcript memory scaling (10,000 msgs) | total ms | `9.713` (`9.230`..`10.349`) | `6.246` (`5.869`..`7.015`) | 1.56x | `152.1 MB` vs `8.2 MB` |
| Transcript memory scaling (100,000 msgs) | total ms | `107.64` (`102.77`..`116.25`) | `58.50` (`55.70`..`59.77`) | 1.84x | `245.0 MB` vs `69.2 MB` |

**Apple M5** (Node v25.8.2 vs `87,736 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| Tool parse+validate+dispatch (1 op) | ns/op | `10,750` (`9,875`..`11,417`) | `166` (`125`..`167`) | 64.8x | `127.6 MB` vs `5.7 MB` |
| Tool parse+validate+dispatch (1k ops) | total ms | `3.860` (`3.753`..`8.262`) | `0.064` (`0.061`..`0.064`) | 60.8x | `132.9 MB` vs `5.7 MB` |
| Tool parse+validate+dispatch (10k ops) | total ms | `32.28` (`30.62`..`35.57`) | `0.652` (`0.622`..`0.693`) | 49.5x | `163.3 MB` vs `5.7 MB` |
| Tool parse+validate+dispatch (100k ops) | total ms | `229.71` (`214.80`..`257.62`) | `6.990` (`6.550`..`7.195`) | 32.9x | `166.3 MB` vs `5.7 MB` |
| File tools (50 reads + grep + 40 edits) | total ms | `37.50` (`30.42`..`250.03`) | `5.782` (`4.137`..`12.694`) | 6.5x | `129.4 MB` vs `5.9 MB` |
| Directory walk `ls`+`find` (50 files) | total ms | `20.97` (`17.58`..`21.81`) | `0.442` (`0.366`..`0.904`) | 47.4x | `128.8 MB` vs `5.7 MB` |
| Directory walk `ls`+`find` (2,000 files) | total ms | `32.63` (`29.00`..`35.14`) | `4.799` (`4.350`..`5.049`) | 6.8x | `128.7 MB` vs `5.9 MB` |
| Multi-file `edit`+diff+revert (30f/180h) | total ms | `34.85` (`30.48`..`44.31`) | `5.277` (`4.353`..`13.434`) | 6.6x | `134.6 MB` vs `5.8 MB` |
| Subprocess `bash` exec (20 `/bin/bash`) | total ms | `52.78` (`44.59`..`56.92`) | `38.84` (`29.22`..`60.32`) | 1.36x | `127.6 MB` vs `5.7 MB` |
| Event stream + JSONL append (10k) | total ms | `219.53` (`214.81`..`292.92`) | `24.34` (`23.69`..`29.04`) | 9.0x | `149.5 MB` vs `12.7 MB` |
| Session reload+branch+compact (500 msgs) | total ms | `18.55` (`17.43`..`37.55`) | `2.634` (`2.418`..`2.867`) | 7.0x | `128.8 MB` vs `6.5 MB` |
| Transcript memory scaling (1,000 msgs) | total ms | `1.371` (`1.289`..`1.485`) | `1.080` (`0.985`..`1.136`) | 1.27x | `127.5 MB` vs `6.4 MB` |
| Transcript memory scaling (10,000 msgs) | total ms | `9.958` (`9.200`..`16.068`) | `6.450` (`6.019`..`6.710`) | 1.54x | `147.1 MB` vs `12.9 MB` |
| Transcript memory scaling (100,000 msgs) | total ms | `111.31` (`98.59`..`114.10`) | `56.96` (`53.07`..`58.11`) | 1.95x | `243.7 MB` vs `59.6 MB` |

**Pure Harness Overhead Micro-Ops (`cntvct_el0`, Pure ASM vs `223000f` C `-Oz`)**:

Measured in-memory with zero syscalls or I/O using ARM64 `isb; mrs x0, cntvct_el0` calibrated by `cntfrq_el0 = 1,000,000,000 Hz` (`1 GHz` architectural timer, `1 ns` tick resolution on both M3 Ultra and M5, 1 warmup + 7 trials, amortized across 200k to 1M ops):

| ARM64 ASM Primitive | Batch Size | M3U v2 (`223000f`) | M3U v3 Pure ASM (min..max) | M3U Amortized | M5 v2 (`223000f`) | M5 v3 Pure ASM (min..max) | M5 Amortized |
|---|---:|---:|---:|---:|---:|---:|---:|
| `pm_arena_alloc` (32 B, 16-byte aligned) | 1,000,000 | `0.986 ns` | `0.986 ns` (`0.986`..`0.996`) | `986 ps` | `0.926 ns` | `1.032 ns` (`1.032`..`1.075`) | `1,032 ps` |
| `pm_spsc_push` + `pm_spsc_pop` (lock-free) | 1,000,000 | `1.989 ns` | `1.959 ns` (`1.950`..`1.967`) | `1,959 ps` | `1.779 ns` | `1.979 ns` (`1.958`..`2.041`) | `1,979 ps` |
| `pm_tool_dispatch_asm` (8-tool lookup) | 1,000,000 | `3.070 ns` | `1.788 ns` (`1.741`..`1.813`) | `1,788 ps` | `2.400 ns` | `1.243 ns` (`1.226`..`1.430`) | `1,243 ps` |
| `pm_json_parse` (tool-call, zero-copy) | 200,000 | `107.77 ns` | `62.18 ns` (`61.55`..`63.20`) | `62,176 ps` | `96.21 ns` | `62.23 ns` (`60.80`..`64.10`) | `62,234 ps` |
| `pm_sse_push` (NEON SSE frame decode) | 200,000 | `72.80 ns` | `81.89 ns` (`80.13`..`83.89`) | `81,890 ps` | `64.59 ns` | `77.99 ns` (`74.18`..`88.41`) | `77,991 ps` |
| `pm_neon_cell_diff` (3,000 cells, 100x30) | 300 frames | `500 ns/f` | `500 ns/f` | `167 ps/cell` | `500 ns/f` | `600 ns/f` (`500`..`600`) | `200 ps/cell` |

</details>

## 3. Agent Loop and Subagents

All agent-loop and subagent benchmarks use scripted answers without a language model, measuring harness scheduling, queue overhead, and memory footprint.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/bench-subagents-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/bench-subagents-light.svg">
    <img alt="Agent loop and subagents (scripted answers, no model) on Apple M3 Ultra: skewed work-stealing 159.60 ms vs 0.867 ms (184.1x), 4,096 subagents 59.95 ms vs 2.400 ms (25.0x), 1,000-turn agent loop 34.40 ms vs 1.515 ms (22.7x), 1,024 subagents 15.79 ms vs 0.664 ms (23.8x), backpressure 1,024 max=32 11.31 ms vs 0.668 ms (16.9x)." src="bench/charts/bench-subagents-light.svg">
  </picture>
</p>

<details>
<summary>Full agent loop and subagent tables (Apple M3 Ultra and Apple M5)</summary>

**Apple M3 Ultra** (Node v25.7.0 vs `87,800 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| Sustained agent loop (100 turns) | total ms | `4.579` (`4.328`..`5.600`) | `0.078` (`0.075`..`0.085`) | 58.7x | `133.9 MB` vs `2.9 MB` |
| Sustained agent loop (1,000 turns) | total ms | `34.40` (`33.15`..`38.87`) | `1.515` (`1.479`..`1.555`) | 22.7x | `172.0 MB` vs `3.4 MB` |
| Concurrent subagents (16) | total ms | `1.344` (`1.308`..`1.411`) | `0.069` (`0.035`..`0.100`) | 19.5x | `130.6 MB` vs `5.2 MB` |
| Concurrent subagents (64) | total ms | `2.039` (`1.947`..`2.108`) | `0.189` (`0.153`..`0.245`) | 10.8x | `130.7 MB` vs `5.7 MB` |
| Concurrent subagents (256) | total ms | `4.659` (`4.476`..`6.731`) | `0.291` (`0.188`..`0.325`) | 16.0x | `134.0 MB` vs `5.9 MB` |
| Concurrent subagents (1,024) | total ms | `15.79` (`14.08`..`21.08`) | `0.664` (`0.639`..`0.770`) | 23.8x | `140.8 MB` vs `6.0 MB` |
| Concurrent subagents (4,096) | total ms | `59.95` (`52.15`..`64.60`) | `2.400` (`2.326`..`2.480`) | 25.0x | `211.2 MB` vs `6.4 MB` |
| Subagents skewed work-stealing (256, 10x) | total ms | `159.60` (`157.69`..`163.36`) | `0.867` (`0.844`..`0.935`) | 184.1x | `168.2 MB` vs `5.9 MB` |
| Subagents cancellation (512 queued, abort@8) | total ms | `1.269` (`1.246`..`1.316`) | `0.400` (`0.331`..`0.497`) | 3.2x | `129.1 MB` vs `5.4 MB` |
| Subagents backpressure (1,024, max=32) | total ms | `11.31` (`8.80`..`11.51`) | `0.668` (`0.629`..`0.713`) | 16.9x | `150.5 MB` vs `5.8 MB` |

**Apple M5** (Node v25.8.2 vs `87,736 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| Sustained agent loop (100 turns) | total ms | `4.328` (`3.926`..`7.574`) | `0.108` (`0.103`..`0.132`) | 40.1x | `128.6 MB` vs `5.9 MB` |
| Sustained agent loop (1,000 turns) | total ms | `32.64` (`32.05`..`39.62`) | `1.057` (`1.045`..`1.146`) | 30.9x | `167.2 MB` vs `6.3 MB` |
| Concurrent subagents (16) | total ms | `1.346` (`1.277`..`1.577`) | `0.067` (`0.040`..`0.096`) | 20.1x | `127.1 MB` vs `7.5 MB` |
| Concurrent subagents (64) | total ms | `1.764` (`1.665`..`2.165`) | `0.164` (`0.125`..`0.202`) | 10.8x | `127.7 MB` vs `7.6 MB` |
| Concurrent subagents (256) | total ms | `3.797` (`3.448`..`8.215`) | `0.356` (`0.308`..`0.394`) | 10.7x | `129.8 MB` vs `7.7 MB` |
| Concurrent subagents (1,024) | total ms | `17.16` (`12.46`..`24.54`) | `1.135` (`1.009`..`1.176`) | 15.1x | `149.1 MB` vs `7.8 MB` |
| Concurrent subagents (4,096) | total ms | `59.65` (`53.91`..`61.56`) | `2.255` (`1.899`..`2.407`) | 26.5x | `199.8 MB` vs `8.3 MB` |
| Subagents skewed work-stealing (256, 10x) | total ms | `146.30` (`144.84`..`151.21`) | `1.294` (`1.248`..`1.323`) | 113.1x | `167.9 MB` vs `7.8 MB` |
| Subagents cancellation (512 queued, abort@8) | total ms | `1.174` (`1.127`..`1.246`) | `0.182` (`0.154`..`0.211`) | 6.5x | `126.5 MB` vs `7.6 MB` |
| Subagents backpressure (1,024, max=32) | total ms | `8.600` (`7.170`..`12.495`) | `1.343` (`1.231`..`1.468`) | 6.4x | `144.6 MB` vs `7.8 MB` |

</details>

## 4. Terminal UI

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/bench-tui-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/bench-tui-light.svg">
    <img alt="Terminal UI frame time on Apple M3 Ultra: 10k-line scroll 0.1983 vs 0.0062 ms/f (32.0x), markdown styling 0.1981 vs 0.0059 ms/f (33.8x), resize sweep 0.1439 vs 0.0443 ms/f (3.3x), 64-subagent dashboard 0.1025 vs 0.0066 ms/f (15.5x), token streaming 0.0645 vs 0.0033 ms/f (19.6x), editor 1-char update 0.0368 vs 0.0006 ms/f (58.1x)." src="bench/charts/bench-tui-light.svg">
  </picture>
</p>

<details>
<summary>Full terminal UI tables (Apple M3 Ultra and Apple M5)</summary>

**Apple M3 Ultra** (Node v25.7.0 vs `87,800 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| TUI 100x30 static diff+emit (300f) | ms/frame | `0.0344` (`0.0314`..`0.0444`) | `0.0005` (`0.0005`..`0.0005`) | 65.1x | `148.9 MB` vs `2.8 MB` |
| TUI 100x30 editor 1-char update (300f) | ms/frame | `0.0368` (`0.0366`..`0.0465`) | `0.0006` (`0.0006`..`0.0006`) | 58.1x | `150.3 MB` vs `2.8 MB` |
| TUI full screen resize sweep (120f) | ms/frame | `0.1439` (`0.1345`..`0.1666`) | `0.0443` (`0.0440`..`0.0470`) | 3.3x | `132.8 MB` vs `3.1 MB` |
| TUI 10k-line scroll (300f, 100x30) | ms/frame | `0.1983` (`0.1765`..`0.2273`) | `0.0062` (`0.0062`..`0.0062`) | 32.0x | `269.9 MB` vs `3.8 MB` |
| TUI rapid token streaming (300f) | ms/frame | `0.0645` (`0.0619`..`0.0713`) | `0.0033` (`0.0033`..`0.0033`) | 19.6x | `151.6 MB` vs `2.9 MB` |
| TUI markdown + code-block styling (200f) | ms/frame | `0.1981` (`0.1918`..`0.2134`) | `0.0059` (`0.0058`..`0.0059`) | 33.8x | `142.5 MB` vs `2.8 MB` |
| TUI 64-subagent live dashboard (200f) | ms/frame | `0.1025` (`0.0907`..`0.1110`) | `0.0066` (`0.0066`..`0.0068`) | 15.5x | `145.4 MB` vs `2.8 MB` |

**Apple M5** (Node v25.8.2 vs `87,736 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| TUI 100x30 static diff+emit (300f) | ms/frame | `0.0303` (`0.0282`..`0.0314`) | `0.0006` (`0.0005`..`0.0006`) | 53.6x | `149.5 MB` vs `5.8 MB` |
| TUI 100x30 editor 1-char update (300f) | ms/frame | `0.0433` (`0.0348`..`0.0451`) | `0.0006` (`0.0006`..`0.0007`) | 68.4x | `149.6 MB` vs `5.8 MB` |
| TUI full screen resize sweep (120f) | ms/frame | `0.1282` (`0.1247`..`0.1644`) | `0.0381` (`0.0359`..`0.0386`) | 3.4x | `131.5 MB` vs `6.0 MB` |
| TUI 10k-line scroll (300f, 100x30) | ms/frame | `0.1831` (`0.1776`..`0.2153`) | `0.0063` (`0.0060`..`0.0063`) | 29.2x | `288.4 MB` vs `6.7 MB` |
| TUI rapid token streaming (300f) | ms/frame | `0.0578` (`0.0552`..`0.0621`) | `0.0034` (`0.0031`..`0.0035`) | 17.2x | `149.7 MB` vs `5.8 MB` |
| TUI markdown + code-block styling (200f) | ms/frame | `0.1843` (`0.1681`..`0.1969`) | `0.0055` (`0.0053`..`0.0056`) | 33.7x | `139.7 MB` vs `5.8 MB` |
| TUI 64-subagent live dashboard (200f) | ms/frame | `0.0972` (`0.0841`..`0.1010`) | `0.0061` (`0.0060`..`0.0063`) | 15.9x | `145.8 MB` vs `5.8 MB` |

</details>

## 5. Local Test Server Streaming

Measured across 20 turns (700 to 780 SSE events, verified `4,480` streamed text chars + `20` chunked tool calls) against a local Python loopback HTTP test server on the same machine, not a remote live model API.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/bench-streaming-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/bench-streaming-light.svg">
    <img alt="Local test server streaming (20 turns, Python loopback HTTP server) on Apple M3 Ultra: OpenAI SSE 47.15 ms vs 9.958 ms (4.73x) and 174.6 MB vs 6.6 MB (26.5x less RAM); Anthropic SSE 44.35 ms vs 9.597 ms (4.62x) and 176.8 MB vs 5.6 MB (31.6x less RAM)." src="bench/charts/bench-streaming-light.svg">
  </picture>
</p>

<details>
<summary>Full local test server streaming tables and local gateway verification</summary>

**Apple M3 Ultra** (Node v25.7.0 vs `87,800 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| Local OpenAI SSE stream + tool_call (20 turns) | total ms | `47.15` (`43.76`..`53.27`) | `9.958` (`9.197`..`12.663`) | 4.73x | `174.6 MB` vs `6.6 MB` |
| Local Anthropic SSE stream + tool_use (20 turns) | total ms | `44.35` (`42.91`..`48.67`) | `9.597` (`8.652`..`10.724`) | 4.62x | `176.8 MB` vs `5.6 MB` |

**Apple M5** (Node v25.8.2 vs `87,736 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| Local OpenAI SSE stream + tool_call (20 turns) | total ms | `53.80` (`45.62`..`80.88`) | `10.31` (`8.54`..`18.71`) | 5.22x | `166.3 MB` vs `7.9 MB` |
| Local Anthropic SSE stream + tool_use (20 turns) | total ms | `59.87` (`45.95`..`105.54`) | `11.85` (`9.00`..`21.17`) | 5.05x | `162.5 MB` vs `8.0 MB` |

**End-to-end local model gateway verification**:

In addition to deterministic HTTP loopback tests for both Anthropic Messages (`/v1/messages`, `x-api-key`, `anthropic-version: 2023-06-01`, `tool_use` -> `tool_result`) and OpenAI Chat Completions (`/v1/chat/completions`, `Authorization: Bearer`, `tool_calls` -> `tool` role) inside `build/pi-metal-test` (tests 19 and 20) and the 20-turn local test server SSE streaming benchmarks above, `build/pi-metal` was verified end-to-end against Mac Studio's local OpenAI-compatible `qwen4-35b-a3b` gateway (`http://127.0.0.1:8081/v1`, zero paid cloud API spend):
- Streamed SSE chunks cleanly (ignoring `reasoning_content` tokens), parsed the model's `read` tool call (`offset`/`limit=2`), executed the pure-ASM `read` tool on `Makefile`, formatted Pi's truncation footer (`[79 more lines. Use offset=3 to continue.]`), sent the `tool` result back on turn 2, and streamed the verbatim answer (`CC := clang`) token-by-token.

</details>

## 6. Metal 3 and Metal 4 GPU vs CPU Crossover Sweeps

These GPU results compare Metal GPU compute kernels against JavaScript running on the CPU (plus Pi-ASM CPU NEON). They are not GPU-vs-GPU comparisons. On small inputs below Metal's ~230 to 500 us submission floor, CPU NEON beats the GPU on both machines.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/bench-gpu-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/bench-gpu-light.svg">
    <img alt="Metal 3 GPU vs JavaScript on CPU and Pi-ASM CPU NEON on Apple M3 Ultra: 8-pattern scan 64 MB 8.60 ms JS vs 9.32 ms CPU NEON vs 0.420 ms Metal 3 (20.5x vs JS); literal grep 256 MB 4.49 ms JS vs 4.72 ms CPU NEON vs 0.541 ms Metal 3 (8.3x vs JS); case-insensitive grep 64 MB 3.44 ms JS vs 2.54 ms CPU NEON vs 0.327 ms Metal 3 (10.5x vs JS); batch FNV-1a hash 65,536 docs 1,191.75 ms JS vs 65.85 ms CPU NEON vs 2.591 ms Metal 3 (460.0x vs JS)." src="bench/charts/bench-gpu-light.svg">
  </picture>
</p>

<details>
<summary>Full Metal 3 (Apple M3 Ultra) and Metal 4 (Apple M5) crossover sweep tables</summary>

Measured on persistent unified-memory `MTLBuffer` allocations (`MTLResourceStorageModeShared`, zero host-to-device copies) with exact hit counts, score counts, and bit-exact 64-bit FNV-1a hash parity verified on 1 warmup + all 7 timed trials.

**Apple M3 Ultra (Metal 3, 60 GPU cores, ~800 GB/s UMA peak)** (comparing Metal 3 GPU against JavaScript on CPU and Pi-ASM CPU NEON):

| Workload | Data Size | Real Pi (Node JS on CPU) | Pi-ASM CPU NEON | Pi-ASM Metal 3 GPU (min..max) | Winner & Limiter |
|---|---|---:|---:|---:|---|
| Literal grep (32 hits) | `4 KB` | `0.0098 ms` (`0.42 GB/s`) | `0.0005 ms` (`8.19 GB/s`) | `0.284 ms` (`0.251`..`0.291`, `0.01 GB/s`) | CPU NEON: Metal ~240 us submission floor |
| Literal grep (32 hits) | `64 KB` | `0.0070 ms` (`9.36 GB/s`) | `0.0016 ms` (`40.96 GB/s`) | `0.249 ms` (`0.238`..`0.257`, `0.26 GB/s`) | CPU NEON: L1/L2 cache speed |
| Literal grep (32 hits) | `1 MB` | `0.0228 ms` (`45.99 GB/s`) | `0.0197 ms` (`53.23 GB/s`) | `0.239 ms` (`0.225`..`0.248`, `4.38 GB/s`) | CPU NEON: still below Metal launch floor |
| Literal grep (32 hits) | `16 MB` | `0.2785 ms` (`60.24 GB/s`) | `0.2932 ms` (`57.22 GB/s`) | `0.261 ms` (`0.247`..`0.266`, `64.31 GB/s`) | Metal 3 crossover: GPU overtakes CPU & Node |
| Literal grep (32 hits) | `64 MB` | `1.0826 ms` (`61.99 GB/s`) | `1.1728 ms` (`57.22 GB/s`) | `0.352 ms` (`0.337`..`0.553`, `190.81 GB/s`) | Metal 3 (3.1x vs Pi, 3.3x vs CPU) |
| Literal grep (32 hits) | `128 MB` | `2.1751 ms` (`61.71 GB/s`) | `2.3593 ms` (`56.89 GB/s`) | `0.410 ms` (`0.380`..`0.717`, `327.68 GB/s`) | Metal 3 (5.3x vs Pi, 5.8x vs CPU) |
| Literal grep (32 hits) | `256 MB` | `4.4918 ms` (`59.76 GB/s`) | `4.7209 ms` (`56.86 GB/s`) | `0.541 ms` (`0.505`..`0.555`, `495.91 GB/s`) | Metal 3 (8.3x vs Pi, 8.7x vs CPU): UMA roofline |
| Case-insensitive grep (32 hits) | `16 MB` | `1.7431 ms` | `0.6397 ms` | `0.285 ms` (`0.262`..`0.918`) | Metal 3 (6.1x vs Pi, 2.2x vs CPU) |
| Case-insensitive grep (32 hits) | `64 MB` | `3.4376 ms` | `2.5410 ms` | `0.327 ms` (`0.318`..`1.024`) | Metal 3 (10.5x vs Pi, 7.8x vs CPU) |
| 8-pattern simultaneous scan (64 hits) | `64 MB` | `8.6003 ms` | `9.3165 ms` | `0.420 ms` (`0.409`..`0.439`) | Metal 3 (20.5x vs Pi, 22.2x vs CPU): 1 GPU pass vs 8 CPU passes |
| Batch FNV-1a hash + score (`parity=true`) | `1,024 docs (1 MB)` | `26.44 ms` | `1.025 ms` | `1.221 ms` (`0.529`..`2.226`) | CPU ASM vs GPU near tie (`21.7x` vs Pi) |
| Batch FNV-1a hash + score (`parity=true`) | `16,384 docs (16 MB)` | `292.68 ms` | `16.46 ms` | `1.206 ms` (`0.738`..`1.315`) | Metal 3 (242.8x vs Pi, 13.7x vs CPU) |
| Batch FNV-1a hash + score (`parity=true`) | `65,536 docs (64 MB)` | `1,191.75 ms` | `65.85 ms` | `2.591 ms` (`1.727`..`2.688`) | Metal 3 (460.0x vs Pi, 25.4x vs CPU) |
| Subagent state reduce | `65,536 slots` | `0.2434 ms` | `0.0320 ms` (`488 ps/slot`) | `0.826 ms` (`0.198`..`0.889`) | CPU (7.6x vs Pi, 25.8x vs GPU): fits in L2 cache |

**Apple M5 (Metal 4 `MTL4CommandQueue`, 10 GPU cores)** (comparing Metal 4 GPU against JavaScript on CPU and Pi-ASM CPU NEON):

| Workload | Data Size | Real Pi (Node JS on CPU) | Pi-ASM CPU NEON | Pi-ASM Metal 4 GPU (min..max) | Winner & Limiter |
|---|---|---:|---:|---:|---|
| Literal grep (32 hits) | `4 KB` | `0.0097 ms` (`0.42 GB/s`) | `0.0008 ms` (`5.12 GB/s`) | `0.571 ms` (`0.490`..`0.715`, `0.01 GB/s`) | CPU NEON: Metal 4 launch floor |
| Literal grep (32 hits) | `64 KB` | `0.0082 ms` (`7.99 GB/s`) | `0.0026 ms` (`25.21 GB/s`) | `0.541 ms` (`0.525`..`0.703`, `0.12 GB/s`) | CPU NEON |
| Literal grep (32 hits) | `1 MB` | `0.0343 ms` (`30.57 GB/s`) | `0.0316 ms` (`33.18 GB/s`) | `0.517 ms` (`0.152`..`0.619`, `2.03 GB/s`) | CPU NEON |
| Literal grep (32 hits) | `16 MB` | `0.4820 ms` (`34.81 GB/s`) | `0.4807 ms` (`34.90 GB/s`) | `0.761 ms` (`0.743`..`0.938`, `22.05 GB/s`) | CPU NEON: below 10-core GPU crossover |
| Literal grep (32 hits) | `64 MB` | `1.7830 ms` (`37.64 GB/s`) | `1.9225 ms` (`34.91 GB/s`) | `1.855 ms` (`0.714`..`4.970`, `36.18 GB/s`) | Near tie (crossover band) |
| Literal grep (32 hits) | `128 MB` | `3.7897 ms` (`35.42 GB/s`) | `4.5680 ms` (`29.38 GB/s`) | `2.417 ms` (`1.209`..`5.472`, `55.53 GB/s`) | Metal 4 (1.6x vs Pi, 1.9x vs CPU) |
| Literal grep (32 hits) | `256 MB` | `7.4738 ms` (`35.92 GB/s`) | `7.8843 ms` (`34.05 GB/s`) | `4.278 ms` (`3.966`..`8.715`, `62.74 GB/s`) | Metal 4 (1.75x vs Pi, 1.84x vs CPU) |
| Case-insensitive grep (32 hits) | `16 MB` | `2.5077 ms` | `1.0544 ms` | `0.740 ms` (`0.415`..`1.204`) | Metal 4 (3.4x vs Pi, 1.4x vs CPU) |
| Case-insensitive grep (32 hits) | `64 MB` | `7.3180 ms` | `4.1448 ms` | `1.101 ms` (`0.585`..`3.112`) | Metal 4 (6.6x vs Pi, 3.8x vs CPU) |
| 8-pattern simultaneous scan (64 hits) | `64 MB` | `15.2294 ms` | `16.1533 ms` | `2.364 ms` (`0.783`..`2.926`) | Metal 4 (6.4x vs Pi, 6.8x vs CPU) |
| Batch FNV-1a hash + score (`parity=true`) | `1,024 docs (1 MB)` | `37.34 ms` | `1.609 ms` | `1.018 ms` (`0.337`..`1.384`) | Metal 4 (36.7x vs Pi, 1.6x vs CPU) |
| Batch FNV-1a hash + score (`parity=true`) | `16,384 docs (16 MB)` | `422.15 ms` | `25.85 ms` | `2.247 ms` (`1.442`..`3.301`) | Metal 4 (187.9x vs Pi, 11.5x vs CPU) |
| Batch FNV-1a hash + score (`parity=true`) | `65,536 docs (64 MB)` | `2,008.65 ms` | `103.92 ms` | `5.210 ms` (`4.503`..`9.046`) | Metal 4 (385.6x vs Pi, 19.9x vs CPU) |
| Subagent state reduce | `65,536 slots` | `0.3641 ms` | `0.0414 ms` (`632 ps/slot`) | `0.484 ms` (`0.255`..`0.530`) | CPU (8.8x vs Pi, 11.7x vs GPU): fits in L2 cache |

</details>

## 7. Honest Roofline and Limiter Analysis

1. **Why pure ARM64 ASM beat Clang `-Oz -flto` by 1.5x to 1.9x on tool dispatch and JSON parsing**:
   - `_pm_tool_dispatch_asm` in [src/asm/pm_dispatch.S](src/asm/pm_dispatch.S) pairs a fast length+prefix check with direct open-addressed probe indexing and zero call-frame spill on hits, driving lookup down to `1.243 ns` on Apple M5 and `1.788 ns` on M3 Ultra.
   - `pm_json.S` keeps parser cursor state (`pos`, `len`, `arena`) in callee-saved registers across token scans and invokes `_pm_neon_json_str_end` directly, dropping zero-copy tool-call parsing from `107.8 ns` to `62.2 ns` on M3 Ultra and `96.2 ns` to `62.2 ns` on M5.
2. **Why local test server HTTP SSE streaming is `4.6x` to `5.2x` faster (not `50x`)**:
   - Both Pi 1.4.0 (`openai`/`@anthropic-ai/sdk` over Node `undici`) and Pi-ASM (`pm_provider.S` over lazy-loaded macOS `libcurl`) traverse real macOS loopback TCP sockets (`connect`, `write`, `read`, `close` per turn across 20 turns) against the same Python loopback HTTP SSE test server. The `4.6x` to `5.2x` speedup and `20x` to `32x` RSS reduction (`5.6..8.0 MB` vs `162.5..176.8 MB`) come directly from eliminating JS SDK object graphs, Promise/async-iterator allocation per SSE chunk, and V8 GC pauses.
3. **Real profiling catch during v3 bring-up**:
   - Profiling `events_10k` with macOS `sample` caught a live-`x9` clobber in `_pm_buf_reserve` (`pm_runtime.S`) before `_pm_pro_20` that passed a return-address register value to `_realloc` (triggering `mach_vm_map`/`mach_vm_deallocate` on every buffer growth). Fixing those 4 lines dropped `events_10k` by `5.6x` on M3 Ultra (`130.6 ms -> 23.35 ms`) and `9.2x` on M5 (`224.7 ms -> 24.34 ms`) with 0 bytes of binary growth.
4. **Why `bash_exec` (`1.30x`..`1.36x`), `dir_walk_large` (`6.8x`..`8.4x`), `multi_edit` (`6.6x`..`7.3x`), and `mem_scale` (`1.27x`..`1.95x`) sit below pure harness speedups**:
   - `bash_exec` calls `posix_spawn("/bin/bash")` directly, hitting the irreducible macOS kernel process-spawn floor.
   - Filesystem benchmarks (`2,000` files `readdir`/`stat`, `180` edit hunks + atomic writes, `100,000` JSONL rows) are gated by APFS VFS syscalls and DRAM write bandwidth; even where raw time is `1.84x` faster (`mem_scale_100000`), Pi-ASM holds peak RSS at `69.2 MB` vs `245.0 MB` in Node (`3.5x` less RAM, and `36x` less RAM at 1k messages).
5. **Why `libcurl` is lazy-loaded via `dlopen`**:
   - Linking `libcurl.4.dylib` directly would add dyld fixup work to every CLI boot (`--version`, `--help`, `--mode rpc`, `--tui`). Lazy `dlopen("/usr/lib/libcurl.4.dylib")` inside `pm_provider.S` keeps `otool -L` at 4 dylibs and cold CLI startup at `4.39 to 4.60 ms` (`2.7 MB` RSS on M3 Ultra), loading TLS only when an actual remote HTTP/HTTPS provider turn executes.
