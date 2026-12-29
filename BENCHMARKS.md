# Benchmarks: pi-metal vs Real Pi 1.4.0

## Verdict

**Faster** across every end-to-end harness, tool, subagent, TUI, and GPU-accelerated workload on both Apple Silicon machines tested, with one honest exception where CPU/ASM beats Metal GPU below the command-buffer submission crossover (<= 1 MB scans and small 65k-slot reductions).

Every comparison below ran strictly alternating trials (`A, B, A, B, ...`, `N = 7` trials per side) on the same machine, comparing real `@earendil-works/pi-coding-agent` v1.4.0 (running on Homebrew Node.js v25) against `pi-metal` compiled with `clang -O3 -std=c11 -mcpu=native` + ARM64 assembly (`-march=armv8.2-a+lse+crc+simd`) + Metal. Output checksums and match counts were verified for exact parity on every trial.

## Test Hardware & Conditions

| Machine | Chip | CPU / GPU Cores | Unified RAM | OS | Metal Path | Node | Load Avg During Run |
|---|---|---|---|---|---|---|---|
| Mac Studio (`hcserver`) | Apple M3 Ultra | 28 CPU / 60 GPU | 96 GB | macOS 15.6 | Metal 3 | v25.7.0 | `1.34, 3.23, 3.75` |
| MacBook Air (on AC, 100%) | Apple M5 | 10 CPU / 10 GPU | 32 GB | macOS 26.6.2 | Metal 4 (`MTL4CommandQueue`) | v25.8.2 | `5.02, 3.35, 2.93` |

Binary / install footprint:
- `pi-metal` native Mach-O binary: **211 KB** (`216,216` bytes on M3 Ultra; `217,864` bytes on M5)
- Real Pi (`@earendil-works/pi-coding-agent` v1.4.0 npm install): **156 MB**

## Reproducing Commands

```bash
make -j8
./build/pi-metal --test
PM_TRIALS=7 python3 bench/run_interleaved.py build/pi-metal /path/to/@earendil-works/pi-coding-agent bench/pi_real_workload.mjs
```

## 1. Side-by-Side Results: Apple M3 Ultra (macOS 15.6, Metal 3)

Median (min to max) across 7 strictly interleaved trials:

| Workload | Metric | Real Pi 1.4.0 (Node v25.7.0) | pi-metal (ARM64 ASM + Metal 3) | Speedup | Peak RSS (Pi vs pi-metal) |
|---|---|---|---|---|---|
| Cold startup (`--version`) | wall ms | `165.07` (`163.38`..`169.65`) | **`4.50`** (`4.45`..`4.68`) | **36.6x** | `109.2 MB` vs **`2.78 MB`** |
| Cold startup (`--help`) | wall ms | `190.77` (`190.01`..`192.51`) | **`4.53`** (`4.45`..`4.58`) | **42.1x** | `119.6 MB` vs **`2.78 MB`** |
| Tool parse+validate+dispatch (1 op) | ns/op | `12,708` (`12,292`..`15,458`) | **`2,875`** (`2,726`..`3,125`) | **4.4x** | `135.9 MB` vs **`2.88 MB`** |
| Tool parse+validate+dispatch (1k ops) | total ms | `5.727` (`4.252`..`5.821`) | **`0.128`** (`0.125`..`0.129`) | **44.7x** | `136.9 MB` vs **`2.88 MB`** |
| Tool parse+validate+dispatch (10k ops) | total ms | `38.181` (`37.051`..`40.122`) | **`1.245`** (`1.203`..`1.445`) | **30.7x** | `170.7 MB` vs **`2.88 MB`** |
| Tool parse+validate+dispatch (100k ops) | total ms | `259.281` (`258.556`..`262.928`) | **`12.431`** (`12.249`..`12.621`) | **20.9x** | `171.9 MB` vs **`2.88 MB`** |
| File tools (50 reads + grep + 40 edits) | total ms | `35.072` (`34.534`..`36.754`) | **`4.119`** (`4.084`..`4.128`) | **8.5x** | `136.2 MB` vs **`2.96 MB`** |
| Event stream + JSONL append (10k) | total ms | `205.446` (`204.872`..`209.147`) | **`20.227`** (`19.809`..`23.804`) | **10.2x** | `145.5 MB` vs **`8.42 MB`** |
| Concurrent subagents (16) | total ms | `1.254` (`1.250`..`1.272`) | **`0.079`** (`0.042`..`0.133`) | **15.9x** | `135.8 MB` vs **`5.44 MB`** |
| Concurrent subagents (64) | total ms | `3.045` (`1.893`..`3.246`) | **`0.190`** (`0.143`..`0.197`) | **16.0x** | `135.8 MB` vs **`5.98 MB`** |
| Concurrent subagents (256) | total ms | `5.239` (`5.143`..`5.365`) | **`0.252`** (`0.191`..`0.340`) | **20.8x** | `136.3 MB` vs **`6.32 MB`** |
| Concurrent subagents (1,024) | total ms | `15.041` (`14.749`..`15.210`) | **`0.728`** (`0.634`..`0.769`) | **20.7x** | `147.6 MB` vs **`6.45 MB`** |
| TUI 100x30 static diff+emit (300f) | ms/frame | `0.0300` (`0.0298`..`0.0309`) | **`0.0005`** (`0.0005`..`0.0005`) | **55.4x** | `151.9 MB` vs **`2.98 MB`** |
| TUI 100x30 editor 1-char update (300f) | ms/frame | `0.0371` (`0.0370`..`0.0375`) | **`0.0007`** (`0.0006`..`0.0007`) | **57.0x** | `152.9 MB` vs **`2.98 MB`** |

## 2. Side-by-Side Results: Apple M5 (macOS 26.6.2, Metal 4)

Median (min to max) across 7 strictly interleaved trials (note: laptop had active background load average `5.02` on 10 cores, producing wider min-max spread on both sides):

| Workload | Metric | Real Pi 1.4.0 (Node v25.8.2) | pi-metal (ARM64 ASM + Metal 4) | Speedup | Peak RSS (Pi vs pi-metal) |
|---|---|---|---|---|---|
| Cold startup (`--version`) | wall ms | `494.82` (`308.60`..`1851.78`) | **`19.34`** (`13.48`..`643.20`) | **25.6x** | `110.4 MB` vs **`5.79 MB`** |
| Cold startup (`--help`) | wall ms | `394.20` (`305.85`..`692.32`) | **`11.26`** (`8.37`..`13.79`) | **35.0x** | `122.9 MB` vs **`5.79 MB`** |
| Tool parse+validate+dispatch (1 op) | ns/op | `22,500` (`13,541`..`36,459`) | **`4,291`** (`3,433`..`7,142`) | **5.2x** | `135.2 MB` vs **`5.86 MB`** |
| Tool parse+validate+dispatch (1k ops) | total ms | `10.540` (`9.142`..`17.423`) | **`0.250`** (`0.169`..`0.381`) | **42.1x** | `134.8 MB` vs **`5.86 MB`** |
| Tool parse+validate+dispatch (10k ops) | total ms | `50.084` (`34.960`..`225.333`) | **`1.462`** (`1.134`..`1.655`) | **34.3x** | `165.0 MB` vs **`5.86 MB`** |
| Tool parse+validate+dispatch (100k ops) | total ms | `359.163` (`252.211`..`456.965`) | **`18.054`** (`12.578`..`22.779`) | **19.9x** | `167.6 MB` vs **`5.86 MB`** |
| File tools (50 reads + grep + 40 edits) | total ms | `66.588` (`53.892`..`101.781`) | **`10.108`** (`8.043`..`14.368`) | **6.6x** | `136.9 MB` vs **`6.22 MB`** |
| Event stream + JSONL append (10k) | total ms | `247.954` (`219.029`..`1277.229`) | **`25.347`** (`22.975`..`32.269`) | **9.8x** | `142.5 MB` vs **`13.12 MB`** |
| Concurrent subagents (16) | total ms | `1.781` (`1.618`..`2.294`) | **`0.094`** (`0.075`..`1.181`) | **18.9x** | `134.5 MB` vs **`7.84 MB`** |
| Concurrent subagents (64) | total ms | `4.209` (`2.640`..`6.693`) | **`0.299`** (`0.201`..`0.362`) | **14.1x** | `134.6 MB` vs **`7.92 MB`** |
| Concurrent subagents (256) | total ms | `13.737` (`13.126`..`22.962`) | **`0.673`** (`0.283`..`0.762`) | **20.4x** | `134.8 MB` vs **`7.94 MB`** |
| Concurrent subagents (1,024) | total ms | `37.706` (`27.388`..`40.826`) | **`2.083`** (`1.797`..`2.231`) | **18.1x** | `145.7 MB` vs **`8.08 MB`** |
| TUI 100x30 static diff+emit (300f) | ms/frame | `0.0531` (`0.0423`..`0.7970`) | **`0.0011`** (`0.0009`..`0.0017`) | **47.5x** | `151.7 MB` vs **`5.98 MB`** |
| TUI 100x30 editor 1-char update (300f) | ms/frame | `0.0652` (`0.0511`..`0.0960`) | **`0.0013`** (`0.0010`..`0.0019`) | **49.5x** | `151.7 MB` vs **`5.98 MB`** |

## 3. Pure Harness Overhead Micro-Ops (Hardware Counter `cntvct_el0`)

Measured in-memory with zero syscalls or I/O, using ARM64 `isb; mrs x0, cntvct_el0` calibrated by `cntfrq_el0` (`24 MHz` architectural timer, `41.67 ns` tick resolution amortized over 200k to 1M ops). Estimated CPU cycles assume M3 Ultra P-core boost (~4.05 GHz):

| ARM64 ASM Primitive | Batch Size | M3 Ultra Median (ns/op) | M3 Ultra Amortized (ps/op) | Est. Cycles/op (@4.05 GHz) | M5 Median (ns/op) |
|---|---|---|---|---|---|
| `pm_arena_alloc` (32 B, 16-byte aligned) | 1,000,000 | **`0.986 ns`** (`0.986`..`0.990`) | **`986.3 ps`** | ~4.0 cycles | `2.849 ns` (`1.614`..`18.694`) |
| `pm_spsc_push` + `pm_spsc_pop` (lock-free) | 1,000,000 | **`1.987 ns`** (`1.964`..`2.012`) | **`1,987.2 ps`** | ~8.0 cycles | `4.015 ns` (`3.076`..`8.858`) |
| `pm_tool_dispatch_asm` (hash table lookup) | 1,000,000 | **`3.115 ns`** (`3.051`..`3.222`) | **`3,115.4 ps`** | ~12.6 cycles | `5.416 ns` (`3.886`..`27.813`) |
| `pm_sse_push` (NEON SSE frame decode) | 200,000 | **`75.18 ns`** (`74.29`..`76.46`) | `75,180 ps` | ~304 cycles | `147.18 ns` (`113.97`..`731.94`) |
| `pm_json_parse` (tool-call object, zero-copy) | 200,000 | **`118.55 ns`** (`115.16`..`120.95`) | `118,548 ps` | ~480 cycles | `270.09 ns` (`171.53`..`941.83`) |
| `pm_neon_cell_diff` (3,000 cells, 100x30 static) | 300 frames | **`500 ns/frame`** | **`167 ps/cell`** | ~0.68 cyc/cell | `1,100 ns/frame` |

## 4. Metal GPU vs CPU ARM64 NEON vs Real Pi JS (Honest Crossover & Roofline)

Measured on persistent unified-memory `MTLBuffer` allocations (`MTLResourceStorageModeShared`, zero host-to-device copies) with exact hit/hash parity verified on every trial:

### Apple M3 Ultra (Metal 3, 60 GPU cores, ~800 GB/s UMA peak)

| Workload | Data Size | Real Pi (Node JS) | pi-metal CPU ARM64 NEON | pi-metal Metal 3 GPU | Winner & Limiter |
|---|---|---|---|---|---|
| Grep scan (32 hits) | `64 KB` | `0.012 ms` (`5.55 GB/s`) | **`0.002 ms`** (`38.55 GB/s`) | `0.308 ms` (`0.21 GB/s`) | **CPU NEON (154x vs GPU)**: Metal ~250 us command submission floor |
| Grep scan (32 hits) | `1 MB` | `0.023 ms` (`45.99 GB/s`) | **`0.020 ms`** (`53.50 GB/s`) | `0.244 ms` (`4.30 GB/s`) | **CPU NEON (12.2x vs GPU)**: Metal launch floor still dominates |
| Grep scan (32 hits) | `16 MB` | `0.279 ms` (`60.05 GB/s`) | `0.293 ms` (`57.28 GB/s`) | **`0.267 ms`** (`62.74 GB/s`) | **Metal 3 crossover point**: GPU overtakes both CPU NEON and Node |
| Grep scan (32 hits) | `64 MB` | `1.083 ms` (`61.95 GB/s`) | `1.170 ms` (`57.35 GB/s`) | **`0.346 ms`** (`193.73 GB/s`) | **Metal 3 (3.1x vs Pi, 3.4x vs CPU)**: multi-core UMA bandwidth |
| Grep scan (32 hits) | `128 MB` | `2.176 ms` (`61.68 GB/s`) | `2.351 ms` (`57.10 GB/s`) | **`0.413 ms`** (`324.83 GB/s`) | **Metal 3 (5.3x vs Pi, 5.7x vs CPU)**: approaches UMA roofline minus dispatch floor |
| Batch FNV-1a hash + score | `16,384 docs (16 MB)` | `300.764 ms` | `16.469 ms` (`18.3x`) | **`0.763 ms`** (**394.2x vs Pi**, **21.6x vs ASM**) | **Metal 3**: FNV-1a has a 3-cycle/byte serial chain on CPU (~1.3 GB/s/core), trivial parallelism on 60 GPU cores |
| Subagent state reduce | `65,536 slots` | `0.2224 ms` | **`0.0322 ms`** (`491 ps/slot`) | `0.2709 ms` | **CPU (8.4x vs GPU, 6.9x vs Pi)**: work fits in L2 cache, far below Metal dispatch floor |

### Apple M5 (Metal 4 `MTL4CommandQueue`, 10 GPU cores)

| Workload | Data Size | Real Pi (Node JS) | pi-metal CPU ARM64 NEON | pi-metal Metal 4 GPU | Winner & Limiter |
|---|---|---|---|---|---|
| Grep scan (32 hits) | `64 KB` | `0.015 ms` (`4.40 GB/s`) | **`0.003 ms`** (`21.14 GB/s`) | `0.236 ms` (`0.28 GB/s`) | **CPU NEON (79x vs GPU)**: Metal 4 launch floor (~230 us) |
| Grep scan (32 hits) | `1 MB` | `0.044 ms` (`23.78 GB/s`) | **`0.041 ms`** (`25.64 GB/s`) | `0.276 ms` (`3.80 GB/s`) | **CPU NEON (6.7x vs GPU)** |
| Grep scan (32 hits) | `16 MB` | `0.630 ms` (`26.63 GB/s`) | `0.685 ms` (`24.49 GB/s`) | **`0.429 ms`** (`39.06 GB/s`) | **Metal 4 (1.5x vs Pi, 1.6x vs CPU)** |
| Grep scan (32 hits) | `64 MB` | `2.576 ms` (`26.05 GB/s`) | `2.715 ms` (`24.72 GB/s`) | **`1.782 ms`** (`37.67 GB/s`) | **Metal 4 (1.45x vs Pi, 1.52x vs CPU)** |
| Grep scan (32 hits) | `128 MB` | `4.862 ms` (`27.61 GB/s`) | `6.094 ms` (`22.02 GB/s`) | **`2.189 ms`** (`61.30 GB/s`) | **Metal 4 (2.2x vs Pi, 2.8x vs CPU)** |
| Batch FNV-1a hash + score | `16,384 docs (16 MB)` | `707.165 ms` | `33.505 ms` (`21.1x`) | **`1.894 ms`** (**373.4x vs Pi**, **17.7x vs ASM**) | **Metal 4**: 10 GPU cores compute 16,384 independent FNV-1a streams in parallel |
| Subagent state reduce | `65,536 slots` | `0.4508 ms` | **`0.0380 ms`** (`580 ps/slot`) | `0.2502 ms` | **CPU (6.6x vs GPU, 11.9x vs Pi)** |

## 5. Honest Roofline & Boundary Notes

1. **Harness overhead vs OS / I/O / LLM floors:**
   - Pure harness operations (arena allocation `0.99 ns`, SPSC handoff `1.99 ns`, tool dispatch `3.12 ns`, JSON parse `119 ns`, 100x30 TUI diff `500 ns`, 1,024-subagent orchestration `0.73 ms`) live entirely in L1/L2 cache and run 15x to 57x faster than Node.js/V8.
   - Real filesystem workloads (`file_tools`: `4.12 ms` vs `35.07 ms`, `8.5x`; `events_10k`: `20.23 ms` vs `205.45 ms`, `10.2x`) hit macOS VFS/APFS syscall floors (`open`/`read`/`write`/`stat`). Keeping a persistent append `fd` in `pm_session.c` removed 20,000 redundant `open`/`close` calls and cut `events_10k` from `184.8 ms` to `20.2 ms`.
   - Subprocess `bash` commands remain bounded by macOS `fork`/`exec` + shell startup (~1 to 3 ms), and live LLM calls remain bounded by network/inference latency.
2. **One-shot cold pointer vs resident UMA buffer on Metal:**
   - Mapping a fresh 128 MB malloc pointer into Metal via `newBufferWithBytesNoCopy:` incurs ~1.8 ms of macOS `IOGPU` page-table wiring (capping one-shot cold scans at ~62 GB/s, tied with single-core CPU NEON).
   - Keeping workspace corpora in resident shared `MTLBuffer` pages eliminates page-table wiring completely and unlocks **324.8 GB/s** on M3 Ultra (`0.413 ms` for 128 MB).
   - Below 4 to 16 MB, Metal's ~230 to 270 us command submission + completion wait floor makes ARM64 NEON strictly faster, so `pi-metal`'s adaptive router keeps small operations on ARM64 ASM/CPU and dispatches large corpora and parallel batch hashing to Metal.
