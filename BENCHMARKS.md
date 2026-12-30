# Benchmarks and Binary Size Audit

Pi-ASM (100% pure ARM64 assembly and Metal 3/4, zero `.c` or `.m` files in `src/`) compared against real `@earendil-works/pi-coding-agent` v1.4.0 on Homebrew Node.js v25 across Apple M3 Ultra and Apple M5.

## Summary

Pi-ASM is faster across every end-to-end CLI, tool, directory traversal, multi-edit, subprocess, RPC pipe, local test server HTTP SSE streaming (OpenAI and Anthropic), JSONL event append, session tree, transcript scaling, sustained agent loop, concurrent subagent, TUI, and large-buffer GPU workload on both machines tested.

Compared against our previous C `-Oz -flto -moutline` + ASM build (`223000f`, mock-only, 7 tools), rewriting the entire production engine in 100% pure ARM64 assembly while adding HTTPS/TLS Anthropic + OpenAI streaming (`pm_provider.S`) and the 8th model-callable `subagent` tool also sped up the core hot paths on both Macs:
- `pm_tool_dispatch_asm` lookup: `3.070 ns -> 1.773 ns` (`1.73x` faster) on M3 Ultra, and `2.400 ns -> 1.243 ns` (`1.93x` faster) on Apple M5
- `pm_json_parse` tool-call parse: `107.77 ns -> 62.10 ns` (`1.74x` faster) on M3 Ultra, and `96.21 ns -> 62.23 ns` (`1.55x` faster) on Apple M5
- End-to-end `tool_dispatch_100k`: `10.52 ms -> 7.97 ms` (`79.7 ns/op`, `32.1x` vs Pi) on M3 Ultra, and `8.81 ms -> 6.99 ms` (`69.9 ns/op`, `32.9x` vs Pi) on Apple M5; single-op `tool_dispatch_1` reached `125 ns` (`125.7x` vs Pi) on M3 Ultra and `166 ns` (`64.8x` vs Pi) on M5
- Local test server HTTP SSE streaming (20 turns, 700 to 780 SSE events, verified `4,480` streamed text chars + `20` chunked tool calls): `4.91x` OpenAI / `4.06x` Anthropic on M3 Ultra and `5.22x` OpenAI / `5.05x` Anthropic on M5 at 20x to 32x less RAM

Honest crossover exceptions are measured explicitly below: CPU ARM64 NEON beats Metal GPU whenever payload size sits below Metal's ~230 to 500 us command-submission floor (single-pattern grep <= 1 MB on M3 Ultra, <= 64 MB on 10-core M5, and L2-resident 65,536-slot state reduction on both machines).

## Method and Conditions

Every benchmark below ran **1 uncounted alternating warmup + 7 strictly interleaved alternating timed trials** (`A, B, A, B, ...`) on the same machine, comparing real `@earendil-works/pi-coding-agent` v1.4.0 on Node.js v25 against Pi-ASM (`build/pi-metal` and `build/pi-metal-bench`). Output checksums, streamed character counts, tool-call counts, match counts, branch projections, and XOR hashes were asserted for exact parity on every warmup and timed trial.

**Important caveats:**
- **Current binary size vs benchmarked build**: The current Apple M3 Ultra build with `/login`, OAuth account sign-in, and all 9 chat protocols is `155,128 B` (`151.5 KB`, `87,119 B` gzip-9, 8 `__TEXT` pages, about `1,050x` smaller than Pi 1.4.0's `156 MB` npm install; reduced from `204,664 B` / `199.9 KB` while keeping all 63/63 tests and Guard Malloc passing). All Apple M3 Ultra timing and memory figures below come from the earlier `104,312 B` (`101.9 KB`) v3 baseline build before account sign-in and the extra protocols were added (64 B more than the `104,248 B` build behind the `101.8 KB` headline). The Apple M5 was not measured again: its timings and memory figures come from an older `87,736 B` build, made before runtime catalog discovery (`pm_catalog.S`) and the interactive TUI (`pm_tui_app.S`) were added, while its v3 audit size (`104,200 B`) is from a later pre-login build.
- **Local test server streaming**: The OpenAI and Anthropic SSE streaming benchmarks run against a local Python loopback HTTP test server on the same machine, not a remote live model API.
- **Scripted agent loop and subagents**: The agent loop and concurrent subagent tests run with scripted answers and no language model.
- **GPU vs CPU comparison**: The Metal 3 and Metal 4 benchmarks compare GPU compute kernels against JavaScript running on the CPU (alongside Pi-ASM CPU NEON).

| Machine | Chip | CPU / GPU Cores | Unified RAM | OS | Metal Path | Node | Load Avg During Run |
|---|---|---|---|---|---|---|---|
| Mac Studio (`hcserver`) | Apple M3 Ultra | 28 CPU / 60 GPU | 96 GB | macOS 15.6 | Metal 3 | v25.7.0 | `2.74, 3.31, 3.38` |
| MacBook Air (on AC, 100%) | Apple M5 | 10 CPU / 10 GPU | 32 GB | macOS 26.6.2 | Metal 4 (`MTL4CommandQueue`) | v25.8.2 | `1.99, 5.69, 8.37` |

```bash
make -j8
make check-pure-asm
make test
PM_WARMUP=1 PM_TRIALS=7 python3 bench/run_interleaved.py build/pi-metal build/pi-metal-bench /path/to/@earendil-works/pi-coding-agent bench/pi_real_workload.mjs
```

<details>
<summary>Binary size audit (v1 216,216 B -> v2 71,080 B -> v3 104,312 B -> current 9-protocol + OAuth 155,128 B) and per-object .o breakdown</summary>

On Apple Silicon macOS, Mach-O segments are 16 KB (`16,384 B`) page-aligned, and macOS 26 `dyld` requires `LC_UUID`. An empty `puts("ok")` C program occupies `33,352 B` (2 pages + `__LINKEDIT`).

Moving from v2 (`223000f`, C `-Oz -flto -moutline`, mock-only, 7 tools, no HTTP/TLS client) to v3 (100% pure ARM64 assembly, 0 `.c`/`.m` files in `src/`) added live HTTPS/TLS Anthropic + OpenAI streaming (`pm_provider.S`, `8,356 B`), pure ARM64 Grok Build / OpenCode / Pi model catalog + runtime auth discovery (`pm_catalog.S`, `10,242 B`), the 8th model-callable `subagent` tool (`~1.1 KB`), and the faithful Pi 1.4.0 borderless interactive TUI + `/model` picker (`pm_tui_app.S`, `12,015 B`). All of it fits inside 5 `__TEXT` pages (`81,920 B`, `73,928 B` live payload on M3 Ultra) with `0 B` on-disk `__DATA` and `10 B` of `__cstring`:

| Segment / Metric | v1 C+ObjC+ASM (Mock, 7 tools) | v2 `223000f` C `-Oz`+ASM (Mock, 7 tools) | v3 Pure ASM M3 Ultra (Live HTTPS + Catalog + Pi TUI) | Current Pure ASM M3 Ultra (9 Protocols + OAuth + `/login`) |
|---|---:|---:|---:|---:|
| C / ObjC files in `src/` | `12` | `11` | `0` | `0` |
| Total Mach-O on disk | `216,216 B` (`211.1 KB`) | `71,080 B` (`69.4 KB`) | `104,312 B` (`101.9 KB`) | `155,128 B` (`151.5 KB`) |
| gzip-9 compressed | n/a | `33,950 B` (`33.2 KB`) | `48,549 B` (`47.4 KB`) | `87,119 B` (`85.1 KB`) |
| `__TEXT` segment (file) | `163,840 B` (10 pages) | `49,152 B` (3 pages) | `81,920 B` (5 pages) | `131,072 B` (8 pages) |
| `  __TEXT.__text` | `104,148 B` | `40,788 B` | `65,832 B` | `117,112 B` |
| `  __TEXT.__stubs` | `1,308 B` | `1,020 B` | `1,080 B` | `1,416 B` |
| `  __TEXT.__const` | `12,188 B` | `3,088 B` | `7,006 B` | `10,902 B` |
| `  __TEXT.__cstring` | `38,412 B` | `2,679 B` | `10 B` | `10 B` |
| `  __TEXT` live payload total | `156,056 B` | `47,575 B` | `73,928 B` | `129,440 B` |
| `__DATA_CONST` segment (file) | `16,384 B` (1 page) | `16,384 B` (1 page) | `16,384 B` (1 page) | `16,384 B` (1 page) |
| `  __DATA_CONST.__got` | `824 B` | `696 B` | `728 B` | `952 B` |
| `__DATA` segment (file) | `16,384 B` (1 page) | `0 B` (0 pages) | `0 B` (0 pages) | `0 B` (0 pages) |
| `  __DATA.__bss` (zerofill) | `~800 B` | `800 B` | `7,132 B` | `72,828 B` |
| `__LINKEDIT` segment (file) | `19,608 B` | `5,544 B` | `6,008 B` | `7,672 B` |
| Linked dylibs (`otool -L`) | `6` | `4` | `4` (lazy `dlopen` libcurl) | `4` (lazy `dlopen` libcurl) |
| Reference: real Pi 1.4.0 npm | `156 MB` | `156 MB` | `156 MB` (about 1,500x larger) | `156 MB` (about 1,050x larger) |

Per-object pure ARM64 ASM breakdown (`size build/asm_*.o` on M3 Ultra, before `ld64 -dead_strip`):

| Object (`src/asm/*.S`) | `__TEXT` (B) | `__DATA` / `__bss` (B) | Role |
|---|---:|---:|---|
| `asm_pm_tools.o` | `15,172` | `2,312` | Core 7 Pi tools (`read`, `write`, `edit`, `bash`, `grep`, `find`, `ls`) + zlib-9 string blob |
| `asm_pm_tui_app.o` | `12,015` | `4` | Faithful Pi 1.4.0 interactive TUI + inline filtered `/model` picker, markdown/tool bands, rule editor, live streaming, dynamic footer |
| `asm_pm_catalog.o` | `10,242` | `28` | Built-in provider presets + Grok Build TOML, OpenCode JSONC/cache NEON slice, and Pi `models.json` discovery + env-first runtime key resolver |
| `asm_pm_provider.o` | `8,356` | `2,448` | Live HTTPS Anthropic + OpenAI (`/v1` & `/v4`) streaming client + schemas + lazy `libcurl` loader |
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

Note: the entire pure ARM64 ASM engine including live HTTPS providers, Grok Build/OpenCode/Pi catalog discovery (`269` models parsed in `15.6 ms` on M5), and the faithful Pi 1.4.0 interactive TUI + `/model` picker stays inside 5 `__TEXT` pages (`73,928 B` live payload inside `81,920 B` on M3 Ultra) while keeping lazy catalog loading off the `--version`/`--help` path (`3.52 ms` warm `--version` on M5).

</details>

## 1. Startup and RPC Boot

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/bench-startup-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/bench-startup-light.svg">
    <img alt="Startup and RPC boot on Apple M3 Ultra: RPC JSONL boot 189.08 ms vs 3.18 ms (59.4x), cold --help 189.48 ms vs 4.51 ms (42.0x), cold --version 164.68 ms vs 4.49 ms (36.6x)." src="bench/charts/bench-startup-light.svg">
  </picture>
</p>

<details>
<summary>Full startup and RPC tables (Apple M3 Ultra and Apple M5)</summary>

**Apple M3 Ultra** (macOS 15.6, Node v25.7.0 vs `104,312 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| Cold startup (`--version`) | wall ms | `164.68` (`163.51`..`166.07`) | `4.49` (`4.29`..`4.66`) | 36.6x | `109.3 MB` vs `2.7 MB` |
| Cold startup (`--help`) | wall ms | `189.48` (`188.84`..`191.41`) | `4.51` (`4.46`..`4.63`) | 42.0x | `119.5 MB` vs `2.7 MB` |
| RPC JSONL boot (ready) | wall ms | `189.08` (`188.24`..`190.75`) | `3.18` (`3.13`..`3.25`) | 59.4x | (pipe process) |
| RPC JSONL pipe round-trip (50 msgs) | total ms | `3.151` (`3.12`..`3.22`) | `0.435` (`0.42`..`0.51`) | 7.2x | (pipe process) |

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
    <img alt="Tools, files, and sessions on Apple M3 Ultra: tool dispatch 100k 255.88 ms vs 7.968 ms (32.1x), event stream 10k 211.55 ms vs 22.58 ms (9.4x), transcript 100k 101.44 ms vs 54.10 ms (1.88x), file tools 34.59 ms vs 4.099 ms (8.4x), bash 20 execs 31.75 ms vs 22.74 ms (1.40x), multi-file edit 28.27 ms vs 5.167 ms (5.47x)." src="bench/charts/bench-tools-light.svg">
  </picture>
</p>

<details>
<summary>Full tool, file, session, and cntvct_el0 micro-op tables (Apple M3 Ultra and Apple M5)</summary>

**Apple M3 Ultra** (Node v25.7.0 vs `104,312 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| Tool parse+validate+dispatch (1 op) | ns/op | `15,708` (`13,375`..`20,250`) | `125` (`125`..`125`) | 125.7x | `136.2 MB` vs `2.8 MB` |
| Tool parse+validate+dispatch (1k ops) | total ms | `4.152` (`4.120`..`4.206`) | `0.080` (`0.079`..`0.081`) | 52.0x | `136.1 MB` vs `2.8 MB` |
| Tool parse+validate+dispatch (10k ops) | total ms | `37.74` (`37.44`..`38.09`) | `0.808` (`0.779`..`0.834`) | 46.7x | `171.2 MB` vs `2.8 MB` |
| Tool parse+validate+dispatch (100k ops) | total ms | `255.88` (`255.44`..`258.87`) | `7.968` (`7.803`..`8.103`) | 32.1x | `171.5 MB` vs `2.8 MB` |
| File tools (50 reads + grep + 40 edits) | total ms | `34.59` (`32.77`..`35.96`) | `4.099` (`4.074`..`4.152`) | 8.4x | `136.8 MB` vs `2.9 MB` |
| Directory walk `ls`+`find` (50 files) | total ms | `24.15` (`22.71`..`25.99`) | `0.336` (`0.328`..`0.346`) | 71.9x | `137.1 MB` vs `2.8 MB` |
| Directory walk `ls`+`find` (2,000 files) | total ms | `31.77` (`30.47`..`33.88`) | `3.945` (`3.903`..`4.025`) | 8.1x | `137.8 MB` vs `2.8 MB` |
| Multi-file `edit`+diff+revert (30f/180h) | total ms | `28.27` (`28.06`..`28.96`) | `5.167` (`4.979`..`6.064`) | 5.47x | `142.0 MB` vs `2.8 MB` |
| Subprocess `bash` exec (20 `/bin/bash`) | total ms | `31.75` (`31.40`..`32.90`) | `22.74` (`22.16`..`23.78`) | 1.40x | `136.2 MB` vs `3.0 MB` |
| Event stream + JSONL append (10k) | total ms | `211.55` (`191.82`..`219.36`) | `22.58` (`22.21`..`23.65`) | 9.4x | `146.4 MB` vs `8.2 MB` |
| Session reload+branch+compact (500 msgs) | total ms | `18.19` (`17.22`..`19.11`) | `2.473` (`2.431`..`2.980`) | 7.4x | `136.4 MB` vs `3.7 MB` |
| Transcript memory scaling (1,000 msgs) | total ms | `2.676` (`2.515`..`2.736`) | `1.010` (`0.984`..`1.034`) | 2.65x | `136.9 MB` vs `3.7 MB` |
| Transcript memory scaling (10,000 msgs) | total ms | `10.08` (`9.43`..`11.02`) | `5.827` (`5.739`..`6.196`) | 1.73x | `142.0 MB` vs `8.4 MB` |
| Transcript memory scaling (100,000 msgs) | total ms | `101.44` (`96.34`..`105.66`) | `54.10` (`53.07`..`54.81`) | 1.88x | `225.1 MB` vs `70.7 MB` |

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
| `pm_spsc_push` + `pm_spsc_pop` (lock-free) | 1,000,000 | `1.989 ns` | `1.962 ns` (`1.960`..`1.988`) | `1,962 ps` | `1.779 ns` | `1.979 ns` (`1.958`..`2.041`) | `1,979 ps` |
| `pm_tool_dispatch_asm` (8-tool lookup) | 1,000,000 | `3.070 ns` | `1.773 ns` (`1.748`..`1.809`) | `1,773 ps` | `2.400 ns` | `1.243 ns` (`1.226`..`1.430`) | `1,243 ps` |
| `pm_json_parse` (tool-call, zero-copy) | 200,000 | `107.77 ns` | `62.10 ns` (`61.70`..`62.91`) | `62,102 ps` | `96.21 ns` | `62.23 ns` (`60.80`..`64.10`) | `62,234 ps` |
| `pm_sse_push` (NEON SSE frame decode) | 200,000 | `72.80 ns` | `82.44 ns` (`79.94`..`83.66`) | `82,441 ps` | `64.59 ns` | `77.99 ns` (`74.18`..`88.41`) | `77,991 ps` |
| `pm_neon_cell_diff` (3,000 cells, 100x30) | 300 frames | `500 ns/f` | `500 ns/f` | `167 ps/cell` | `500 ns/f` | `600 ns/f` (`500`..`600`) | `200 ps/cell` |

</details>

## 3. Agent Loop and Subagents

All agent-loop and subagent benchmarks use scripted answers without a language model, measuring harness scheduling, queue overhead, and memory footprint.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/bench-subagents-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/bench-subagents-light.svg">
    <img alt="Agent loop and subagents (scripted answers, no model) on Apple M3 Ultra: skewed work-stealing 157.63 ms vs 0.894 ms (176.3x), 4,096 subagents 51.89 ms vs 2.457 ms (21.1x), 1,000-turn agent loop 32.13 ms vs 0.978 ms (32.9x), 1,024 subagents 14.79 ms vs 0.640 ms (23.1x), backpressure 1,024 max=32 8.961 ms vs 0.625 ms (14.3x)." src="bench/charts/bench-subagents-light.svg">
  </picture>
</p>

<details>
<summary>Full agent loop and subagent tables (Apple M3 Ultra and Apple M5)</summary>

**Apple M3 Ultra** (Node v25.7.0 vs `104,312 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| Sustained agent loop (100 turns) | total ms | `5.118` (`4.949`..`5.213`) | `0.077` (`0.076`..`0.078`) | 66.5x | `136.2 MB` vs `2.9 MB` |
| Sustained agent loop (1,000 turns) | total ms | `32.13` (`31.79`..`32.32`) | `0.978` (`0.960`..`1.493`) | 32.9x | `172.5 MB` vs `3.5 MB` |
| Concurrent subagents (16) | total ms | `1.280` (`1.255`..`1.334`) | `0.075` (`0.037`..`0.123`) | 17.1x | `136.0 MB` vs `5.2 MB` |
| Concurrent subagents (64) | total ms | `2.960` (`2.880`..`3.142`) | `0.166` (`0.124`..`0.220`) | 17.8x | `135.4 MB` vs `5.8 MB` |
| Concurrent subagents (256) | total ms | `5.169` (`5.050`..`5.203`) | `0.246` (`0.174`..`0.324`) | 21.0x | `136.1 MB` vs `6.0 MB` |
| Concurrent subagents (1,024) | total ms | `14.79` (`14.24`..`15.10`) | `0.640` (`0.599`..`0.709`) | 23.1x | `148.3 MB` vs `6.1 MB` |
| Concurrent subagents (4,096) | total ms | `51.89` (`51.13`..`54.32`) | `2.457` (`2.375`..`2.490`) | 21.1x | `219.0 MB` vs `6.5 MB` |
| Subagents skewed work-stealing (256, 10x) | total ms | `157.63` (`157.01`..`157.79`) | `0.894` (`0.890`..`0.928`) | 176.3x | `173.1 MB` vs `6.0 MB` |
| Subagents cancellation (512 queued, abort@8) | total ms | `1.266` (`1.248`..`1.294`) | `0.386` (`0.186`..`0.471`) | 3.3x | `135.7 MB` vs `5.4 MB` |
| Subagents backpressure (1,024, max=32) | total ms | `8.961` (`8.815`..`9.086`) | `0.625` (`0.529`..`0.774`) | 14.3x | `148.0 MB` vs `5.9 MB` |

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
    <img alt="Terminal UI frame time on Apple M3 Ultra: 10k-line scroll 0.1748 vs 0.0060 ms/f (29.0x), markdown styling 0.1916 vs 0.0058 ms/f (32.8x), resize sweep 0.1742 vs 0.0435 ms/f (4.0x), 64-subagent dashboard 0.0974 vs 0.0067 ms/f (14.5x), token streaming 0.0636 vs 0.0033 ms/f (19.3x), editor 1-char update 0.0365 vs 0.0006 ms/f (57.7x)." src="bench/charts/bench-tui-light.svg">
  </picture>
</p>

<details>
<summary>Full terminal UI tables (Apple M3 Ultra and Apple M5)</summary>

**Apple M3 Ultra** (Node v25.7.0 vs `104,312 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| TUI 100x30 static diff+emit (300f) | ms/frame | `0.0299` (`0.0298`..`0.0302`) | `0.0005` (`0.0005`..`0.0005`) | 56.8x | `153.8 MB` vs `2.9 MB` |
| TUI 100x30 editor 1-char update (300f) | ms/frame | `0.0365` (`0.0364`..`0.0368`) | `0.0006` (`0.0006`..`0.0006`) | 57.7x | `153.7 MB` vs `2.9 MB` |
| TUI full screen resize sweep (120f) | ms/frame | `0.1742` (`0.1619`..`0.1752`) | `0.0435` (`0.0433`..`0.0465`) | 4.0x | `136.6 MB` vs `3.2 MB` |
| TUI 10k-line scroll (300f, 100x30) | ms/frame | `0.1748` (`0.1741`..`0.2005`) | `0.0060` (`0.0060`..`0.0060`) | 29.0x | `176.3 MB` vs `3.8 MB` |
| TUI rapid token streaming (300f) | ms/frame | `0.0636` (`0.0632`..`0.0641`) | `0.0033` (`0.0033`..`0.0033`) | 19.3x | `155.2 MB` vs `2.9 MB` |
| TUI markdown + code-block styling (200f) | ms/frame | `0.1916` (`0.1905`..`0.1926`) | `0.0058` (`0.0058`..`0.0059`) | 32.8x | `148.0 MB` vs `2.9 MB` |
| TUI 64-subagent live dashboard (200f) | ms/frame | `0.0974` (`0.0956`..`0.0977`) | `0.0067` (`0.0067`..`0.0068`) | 14.5x | `153.1 MB` vs `2.9 MB` |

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
    <img alt="Local test server streaming (20 turns, Python loopback HTTP server) on Apple M3 Ultra: OpenAI SSE 40.57 ms vs 8.265 ms (4.91x) and 171.1 MB vs 5.4 MB (31.8x less RAM); Anthropic SSE 37.41 ms vs 9.214 ms (4.06x) and 170.9 MB vs 5.4 MB (31.4x less RAM)." src="bench/charts/bench-streaming-light.svg">
  </picture>
</p>

<details>
<summary>Full local test server streaming tables and local gateway verification</summary>

**Apple M3 Ultra** (Node v25.7.0 vs `104,312 B` pure ARM64 ASM, median and min..max of 7 trials):

| Workload | Metric | Real Pi 1.4.0 | Pi-ASM | Speedup | Peak RSS (Pi vs Pi-ASM) |
|---|---|---:|---:|---:|---:|
| Local OpenAI SSE stream + tool_call (20 turns) | total ms | `40.57` (`39.95`..`43.20`) | `8.265` (`8.153`..`10.076`) | 4.91x | `171.1 MB` vs `5.4 MB` |
| Local Anthropic SSE stream + tool_use (20 turns) | total ms | `37.41` (`36.79`..`38.43`) | `9.214` (`8.177`..`9.888`) | 4.06x | `170.9 MB` vs `5.4 MB` |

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
    <img alt="Metal 3 GPU vs JavaScript on CPU and Pi-ASM CPU NEON on Apple M3 Ultra: 8-pattern scan 64 MB 8.59 ms JS vs 9.31 ms CPU NEON vs 0.411 ms Metal 3 (20.9x vs JS); literal grep 256 MB 4.63 ms JS vs 4.72 ms CPU NEON vs 0.545 ms Metal 3 (8.5x vs JS); case-insensitive grep 64 MB 3.44 ms JS vs 2.53 ms CPU NEON vs 0.328 ms Metal 3 (10.5x vs JS); batch FNV-1a hash 65,536 docs 1,179.12 ms JS vs 65.82 ms CPU NEON vs 2.586 ms Metal 3 (456.0x vs JS)." src="bench/charts/bench-gpu-light.svg">
  </picture>
</p>

<details>
<summary>Full Metal 3 (Apple M3 Ultra) and Metal 4 (Apple M5) crossover sweep tables</summary>

Measured on persistent unified-memory `MTLBuffer` allocations (`MTLResourceStorageModeShared`, zero host-to-device copies) with exact hit counts, score counts, and bit-exact 64-bit FNV-1a hash parity verified on 1 warmup + all 7 timed trials.

**Apple M3 Ultra (Metal 3, 60 GPU cores, ~800 GB/s UMA peak)** (comparing Metal 3 GPU against JavaScript on CPU and Pi-ASM CPU NEON):

| Workload | Data Size | Real Pi (Node JS on CPU) | Pi-ASM CPU NEON | Pi-ASM Metal 3 GPU (min..max) | Winner & Limiter |
|---|---|---:|---:|---:|---|
| Literal grep (32 hits) | `4 KB` | `0.0100 ms` (`0.41 GB/s`) | `0.0004 ms` (`9.82 GB/s`) | `0.280 ms` (`0.259`..`0.295`, `0.01 GB/s`) | CPU NEON: Metal ~240 us submission floor |
| Literal grep (32 hits) | `64 KB` | `0.0073 ms` (`8.99 GB/s`) | `0.0015 ms` (`42.50 GB/s`) | `0.252 ms` (`0.228`..`0.455`, `0.26 GB/s`) | CPU NEON: L1/L2 cache speed |
| Literal grep (32 hits) | `1 MB` | `0.0231 ms` (`45.43 GB/s`) | `0.0197 ms` (`53.27 GB/s`) | `0.237 ms` (`0.224`..`0.248`, `4.43 GB/s`) | CPU NEON: still below Metal launch floor |
| Literal grep (32 hits) | `16 MB` | `0.2782 ms` (`60.31 GB/s`) | `0.2933 ms` (`57.21 GB/s`) | `0.258 ms` (`0.249`..`0.266`, `64.96 GB/s`) | Metal 3 crossover: GPU overtakes CPU & Node |
| Literal grep (32 hits) | `64 MB` | `1.0819 ms` (`62.03 GB/s`) | `1.1702 ms` (`57.35 GB/s`) | `0.333 ms` (`0.299`..`0.363`, `201.81 GB/s`) | Metal 3 (3.3x vs Pi, 3.5x vs CPU) |
| Literal grep (32 hits) | `128 MB` | `2.1700 ms` (`61.85 GB/s`) | `2.3528 ms` (`57.05 GB/s`) | `0.399 ms` (`0.384`..`0.435`, `336.76 GB/s`) | Metal 3 (5.4x vs Pi, 5.9x vs CPU) |
| Literal grep (32 hits) | `256 MB` | `4.6345 ms` (`57.92 GB/s`) | `4.7166 ms` (`56.91 GB/s`) | `0.545 ms` (`0.526`..`0.571`, `492.23 GB/s`) | Metal 3 (8.5x vs Pi, 8.6x vs CPU): UMA roofline |
| Case-insensitive grep (32 hits) | `16 MB` | `1.8126 ms` | `0.6382 ms` | `0.254 ms` (`0.247`..`0.287`) | Metal 3 (7.1x vs Pi, 2.5x vs CPU) |
| Case-insensitive grep (32 hits) | `64 MB` | `3.4390 ms` | `2.5315 ms` | `0.328 ms` (`0.311`..`0.360`) | Metal 3 (10.5x vs Pi, 7.7x vs CPU) |
| 8-pattern simultaneous scan (64 hits) | `64 MB` | `8.5917 ms` | `9.3145 ms` | `0.411 ms` (`0.402`..`0.424`) | Metal 3 (20.9x vs Pi, 22.6x vs CPU): 1 GPU pass vs 8 CPU passes |
| Batch FNV-1a hash + score (`parity=true`) | `1,024 docs (1 MB)` | `26.65 ms` | `1.024 ms` | `0.578 ms` (`0.529`..`2.014`) | Metal 3 at the median (46.2x vs Pi, 1.8x vs CPU), but the CPU won 2 of 7 trials |
| Batch FNV-1a hash + score (`parity=true`) | `16,384 docs (16 MB)` | `290.76 ms` | `16.46 ms` | `1.244 ms` (`1.121`..`1.298`) | Metal 3 (233.7x vs Pi, 13.2x vs CPU) |
| Batch FNV-1a hash + score (`parity=true`) | `65,536 docs (64 MB)` | `1,179.12 ms` | `65.82 ms` | `2.586 ms` (`2.241`..`2.660`) | Metal 3 (456.0x vs Pi, 25.5x vs CPU) |
| Subagent state reduce | `65,536 slots` | `0.2446 ms` | `0.0320 ms` (`488 ps/slot`) | `0.857 ms` (`0.407`..`0.921`) | CPU (7.6x vs Pi, 26.8x vs GPU): fits in L2 cache |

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
   - `_pm_tool_dispatch_asm` in [src/asm/pm_dispatch.S](src/asm/pm_dispatch.S) pairs a fast length+prefix check with direct open-addressed probe indexing and zero call-frame spill on hits, driving lookup down to `1.243 ns` on Apple M5 and `1.773 ns` on M3 Ultra.
   - `pm_json.S` keeps parser cursor state (`pos`, `len`, `arena`) in callee-saved registers across token scans and invokes `_pm_neon_json_str_end` directly, dropping zero-copy tool-call parsing from `107.8 ns` to `62.1 ns` on M3 Ultra and `96.2 ns` to `62.2 ns` on M5.
2. **Why local test server HTTP SSE streaming is `4.1x` to `5.2x` faster (not `50x`)**:
   - Both Pi 1.4.0 (`openai`/`@anthropic-ai/sdk` over Node `undici`) and Pi-ASM (`pm_provider.S` over lazy-loaded macOS `libcurl`) traverse real macOS loopback TCP sockets (`connect`, `write`, `read`, `close` per turn across 20 turns) against the same Python loopback HTTP SSE test server. The `4.1x` to `5.2x` speedup and `20x` to `32x` RSS reduction (`5.4..8.0 MB` vs `162.5..171.1 MB`) come directly from eliminating JS SDK object graphs, Promise/async-iterator allocation per SSE chunk, and V8 GC pauses.
3. **Real profiling catch during v3 bring-up**:
   - Profiling `events_10k` with macOS `sample` caught a live-`x9` clobber in `_pm_buf_reserve` (`pm_runtime.S`) before `_pm_pro_20` that passed a return-address register value to `_realloc` (triggering `mach_vm_map`/`mach_vm_deallocate` on every buffer growth). On the builds of that time, fixing those 4 lines dropped `events_10k` by `5.6x` on M3 Ultra (`130.6 ms -> 23.35 ms`) and `9.2x` on M5 (`224.7 ms -> 24.34 ms`) with 0 bytes of binary growth.
4. **Why `bash_exec` (`1.36x`..`1.40x`), `dir_walk_large` (`6.8x`..`8.1x`), `multi_edit` (`5.47x`..`6.6x`), and `mem_scale` (`1.27x`..`2.65x`) sit below pure harness speedups**:
   - `bash_exec` calls `posix_spawn("/bin/bash")` directly, hitting the irreducible macOS kernel process-spawn floor.
   - Filesystem benchmarks (`2,000` files `readdir`/`stat`, `180` edit hunks + atomic writes, `100,000` JSONL rows) are gated by APFS VFS syscalls and DRAM write bandwidth; even where raw time is `1.88x` faster (`mem_scale_100000` on M3 Ultra), Pi-ASM holds peak RSS at `70.7 MB` vs `225.1 MB` in Node (`3.2x` less RAM, and `37x` less RAM at 1k messages).
5. **Why `libcurl` is lazy-loaded via `dlopen`**:
   - Linking `libcurl.4.dylib` directly would add dyld fixup work to every CLI boot (`--version`, `--help`, `--mode rpc`, `--tui`). Lazy `dlopen("/usr/lib/libcurl.4.dylib")` inside `pm_provider.S` keeps `otool -L` at 4 dylibs and cold CLI startup at `4.49 to 4.51 ms` (`2.7 MB` RSS on M3 Ultra), loading TLS only when an actual remote HTTP/HTTPS provider turn executes.
