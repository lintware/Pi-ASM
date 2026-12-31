<h1 align="center">Pi-ASM</h1>

<p align="center">
  <strong>A native multi-architecture port of Pi in pure assembly: macOS ARM64 (Metal), Linux x86-64 (SSE4.2), Linux RISC-V 64 (RV64GC), and bare-metal ESP32-C6 (RV32IMAC).</strong>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="bench/charts/hero-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="bench/charts/hero-light.svg">
    <img alt="Pi-ASM disk footprint: Pi 1.4.0 npm install 156 MB vs Pi-ASM single binary 151.5 KB, about 1,050x smaller." src="bench/charts/hero-light.svg">
  </picture>
</p>

<p align="center">
  <a href="#quickstart">Quickstart</a> &middot;
  <a href="#benchmarks">Benchmarks</a> &middot;
  <a href="#providers-and-configuration">Providers</a> &middot;
  <a href="#architecture-and-tests">Architecture</a> &middot;
  <a href="BENCHMARKS.md">Full benchmarks</a>
</p>

Pi-ASM is a pure-assembly port of the [Pi](https://github.com/earendil-works/pi) coding agent harness (v1.4.0) across four architectures, with zero C or Objective-C files in `src/`. It streams across 9 chat protocols for Pi's providers, edits files, runs shell commands, runs parallel subagents, and includes an interactive terminal UI with `/login`, `/logout`, and `/model` pickers. On macOS Apple Silicon (37,237 lines of ARM64 assembly plus Metal GPU kernels), it compiles to a single 151.5 KB (155,128 bytes) binary, about 1,050x smaller than Pi 1.4.0's 156 MB npm install (the first public version without account sign-in was 101.9 KB). Full Linux ports run natively on x86-64 (182.0 KB) and RISC-V 64 (126.1 KB), and a standalone bare-metal RV32IMAC firmware targets ESP32-C6 (16.3 KB raw binary).

## Quickstart

| Target | Source | Binary Size | Tests | Build |
|---|---|---:|---|---|
| macOS Apple Silicon (`arm64` + Metal 3/4) | `src/asm/*.S` (29 files, 37,237 lines) | `151.5 KB` (`155,128 B`) | 63/63 (+ GuardMalloc) | `make -j8 && make test` |
| Linux x86-64 (`x86_64` + SSE4.2) | `src/asm_x86_64/*.S` (29 files, 45,883 lines) | `182.0 KB` (`186,416 B`) | 63/63 | `make -j8 && make test` |
| Linux RISC-V 64 (`riscv64` RV64GC) | `src/asm_riscv64/*.S` (29 files, 37,788 lines) | `126.1 KB` (`129,112 B`) | 63/63 (QEMU) | `make TARGET_ARCH=riscv64 -j8` |
| Bare-metal ESP32-C6 (`rv32imac`) | `src/asm_esp32c6/*.S` (6 files, 4,541 lines) | `16.3 KB` (`16,676 B` raw) | freestanding firmware | `make -f src/asm_esp32c6/Makefile.esp32c6 all` |

### macOS Apple Silicon (M1 through M5, Xcode Command Line Tools)

```bash
make -j8
make check-pure-asm
make test
./build/pi-metal --tui
```

### Linux x86-64 (GCC or Clang, `zlib1g-dev`, `libcurl4`)

```bash
make -j8
make check-pure-asm
make test
./build/pi-metal --tui
```

### Linux RISC-V 64 (native or cross-compiled with `gcc-riscv64-linux-gnu` + `qemu-user`)

```bash
make TARGET_ARCH=riscv64 -j8
make check-pure-asm
make TARGET_ARCH=riscv64 TEST_RUNNER="qemu-riscv64" test
qemu-riscv64 ./build/pi-metal --mock -p "hello"
```

### Bare-metal ESP32-C6 (RV32IMAC, `riscv64-linux-gnu-gcc`)

```bash
make -f src/asm_esp32c6/Makefile.esp32c6 all
```

## Benchmarks

Measured on Apple M3 Ultra against real Pi 1.4.0 on Node 25.7 ([method and hardware](BENCHMARKS.md#method-and-conditions)). All timing and memory numbers below come from the 101.9 KB (104,312 bytes) baseline build before account sign-in and the extra protocols were added; the install size row reflects the current 151.5 KB (155,128 bytes) build. The Apple M5 was not measured again, so its figures still come from an older build.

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
| Install size | 156 MB | 151.5 KB | about 1,050x smaller |
| Cold start (--help) | 189.48 ms | 4.51 ms | 42.0x faster |
| Tool dispatch (100k ops) | 255.88 ms | 7.968 ms | 32.1x faster |
| Local OpenAI SSE (20 turns) | 40.57 ms | 8.265 ms | 4.91x faster |
| 4,096 subagents (scripted) | 51.89 ms | 2.457 ms | 21.1x faster |
| TUI 10k-line scroll | 0.1748 ms/f | 0.0060 ms/f | 29.0x faster |

See [BENCHMARKS.md](BENCHMARKS.md) for all 37 workloads on Apple M3 Ultra and Apple M5, hardware counter micro-ops, Metal 3/4 CPU-vs-GPU crossover sweeps, binary size audit, and roofline analysis.

## Providers and Configuration

`build/pi-metal` streams directly over HTTPS/TLS via lazy `dlopen` (`/usr/lib/libcurl.4.dylib` on macOS, `libcurl.so.4` / `libcurl-gnutls.so.4` on Linux) across 9 chat protocols covering Pi 1.4.0's providers (42 chat-capable providers plus `llama.cpp`; `typesafe` is classifier-only and refused plainly):

- **Anthropic Messages** (`/v1/messages`): Anthropic, MiniMax, MiniMax CN, Fireworks, Vercel AI Gateway, Cloudflare AI Gateway, OpenCode, OpenRouter
- **OpenAI Chat Completions** (`/v1/chat/completions`, `/v4/chat/completions`, `/compat/chat/completions`): DeepSeek, Groq, Cerebras, Together, Hugging Face, Baseten, NVIDIA, Moonshot AI, Qwen Token Plan, Xiaomi, Z.AI, Cloudflare Workers AI, Ant Ling, OpenCode, OpenRouter, Kimi For Coding, `llama.cpp`, and GitHub Copilot (pasted / `COPILOT_GITHUB_TOKEN` with honest `pi-asm` headers, untested against live Copilot)
- **OpenAI Responses & Codex Responses** (`/v1/responses`, `/codex/responses`): OpenAI, OpenAI Codex, xAI, Meta
- **Azure OpenAI Responses**: Azure (with `AZURE_OPENAI_BASE_URL` / `AZURE_OPENAI_RESOURCE_NAME`, `AZURE_OPENAI_API_VERSION`, and `AZURE_OPENAI_DEPLOYMENT_NAME_MAP`)
- **Google Generative AI** (`:streamGenerateContent?alt=sse`): Google Gemini
- **Google Vertex AI**: API key (`GOOGLE_CLOUD_API_KEY`) and gcloud Application Default Credentials (`authorized_user` OAuth2 refresh)
- **Mistral Conversations**: Mistral
- **Amazon Bedrock Converse Stream**: Bearer token (`AWS_BEARER_TOKEN_BEDROCK`) or AWS SigV4 (profile, IAM/env credentials) with binary AWS EventStream decoding
- **Radius `pi-messages`**: Radius (`/v1/messages`)

Inside `--tui`, run `/login` (or `/login PROVIDER`) to sign in via masked API key entry, cloud credential setup, or OAuth account sign-in, `/logout` to remove stored credentials, and `/model` to filter and switch provider, endpoint, wire model, and footer context window on the fly.

**Account sign-ins (OAuth, untested with real accounts):** Pi-ASM implements PKCE loopback, manual redirect URL paste, device code, and token refresh before expiry for OpenAI Codex (browser and device code), OpenAI ChatGPT subscription, xAI, Kimi Code, Meta, OpenRouter, and Radius (browser and device code). All flows send honest `pi-asm` identity/User-Agent headers and have only been tested against local loopback servers (not yet tried with real provider accounts). Claude account sign-in and GitHub Copilot device sign-in are not implemented because they require posing as Claude Code or VS Code; Anthropic uses an API key and GitHub Copilot accepts `COPILOT_GITHUB_TOKEN` or a pasted token (also untested live).

<details>
<summary>Provider presets, auth.json storage, catalog discovery, and usage examples</summary>

Credentials are stored in Pi's own `~/.pi/agent/auth.json` (honouring `PI_CODING_AGENT_DIR`, mode `0600` file, `0700` directory, atomic replace, Pi-compatible lock, unknown entries preserved, malformed JSON never overwritten), supporting `type: "api_key"` (including `env` objects, `$VAR` templates, and `!command` values) and `type: "oauth"`. Credential precedence matches Pi 1.4.0: explicit `--api-key-env` CLI flag > stored `auth.json` entry > ambient environment variables > legacy local harness fallbacks (disable file lookups with `PM_ENV_ONLY=1`).

Pure ARM64 `pm_catalog.S` ships built-in presets for Pi 1.4.0's providers and automatically discovers runtime catalogs from:

- **Pi**: `~/.pi/agent/auth.json` and `~/.pi/agent/models.json`
- **Grok Build**: `~/.grok/config.toml` (`[model_providers.*]`, `[model.*]`, `[auth_provider.*]`, `[models] default`)
- **OpenCode**: `~/.config/opencode/opencode.jsonc`, `opencode.json`, and targeted NEON scans of `~/.cache/opencode/models.json`, with automatic per-session `x-opencode-session` headers for direct `opencode.ai` / `opencode-go` access

API keys and tokens are masked during `/login` entry, never written to binaries, catalogs, screen cells, logs, or transcripts, and zeroed in memory after use.

```bash
# Discover all configured providers and models
./build/pi-metal --list-models

# Interactive TUI with /login, /logout, and /model
./build/pi-metal --tui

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

Inside `--tui`, type `/login` to open the live-filtered provider picker, `/logout` to remove a stored login, or `/model` to swap provider, endpoint, wire model, and footer context window instantaneously.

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
- **TUI commands**: `/help`, `/login [provider]`, `/logout`, `/model`, `/provider`, `/compact`, `/clear`, `/settings`, `/subagents`, `/trust-extension FILE`, `/quit`, `!cmd`
- **Env vars**: `PI_CODING_AGENT_DIR`, `PI_MODEL`, `PI_IMAGE_PATH`, `PM_ENV_ONLY`, `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN`, `ANTHROPIC_BASE_URL`, `OPENAI_API_KEY`, `OPENAI_BASE_URL`, `AZURE_OPENAI_API_KEY`, `AZURE_OPENAI_BASE_URL`, `AZURE_OPENAI_RESOURCE_NAME`, `AZURE_OPENAI_API_VERSION`, `AZURE_OPENAI_DEPLOYMENT_NAME_MAP`, `GEMINI_API_KEY`, `GOOGLE_CLOUD_API_KEY`, `GOOGLE_CLOUD_PROJECT`, `GOOGLE_CLOUD_LOCATION`, `GOOGLE_APPLICATION_CREDENTIALS`, `AWS_BEARER_TOKEN_BEDROCK`, `AWS_PROFILE`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, `AWS_REGION`, `MISTRAL_API_KEY`, `RADIUS_API_KEY`, `OPENCODE_API_KEY`, `XAI_API_KEY`, `DEEPSEEK_API_KEY`, `OPENROUTER_API_KEY`, `CLOUDFLARE_API_KEY`, `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_GATEWAY_ID`, `COPILOT_GITHUB_TOKEN`, `KIMI_API_KEY`, `META_API_KEY`, `ZAI_API_KEY`, `LLAMA_BASE_URL`, `LLAMA_API_KEY`, plus provider-specific keys listed in `/login`

</details>

<details>
<summary>Skills, images and native extensions</summary>

```bash
./build/pi-metal --skill ./SKILL.md -p "review this"
PI_IMAGE_PATH=./screenshot.png ./build/pi-metal -p "what is wrong here?"
```

- **Skills**: `--skill` puts the text of a skill file (up to 64 KiB, without its front matter) before a one-shot prompt.
- **Images**: `PI_IMAGE_PATH` attaches a PNG or JPEG (up to 3 MiB) to the latest user message, for Anthropic and OpenAI. It applies to every request while it is set.
- **Extensions**: `/trust-extension /absolute/path.dylib` (macOS) or `/trust-extension /absolute/path.so` (Linux) in the TUI adds slash commands from a native library. It runs inside the program with all your rights and without a sandbox, so load only libraries you have checked.

An extension exports `pm_extension_init_v1`, declared in `include/pi_metal.h`. During that call it registers up to 32 commands, with permanent names of 1 to 63 letters, digits, `_` or `-`. Zero means success, anything else undoes the registrations. Handlers run one at a time on the TUI thread. Their arguments are valid only during the call, and the text they return must stay valid. `tests/probe.S` is a complete example.

</details>

## Architecture and Tests

Each host architecture implements all 29 `.S` modules with zero `.c` or `.m` files in `src/` (enforced by `make check-pure-asm`):

- **macOS ARM64 (`src/asm/*.S`, 37,237 lines + `src/metal/*`)**: `151.5 KB` (`155,128 B`) Mach-O binary linking 4 system dylibs (`libSystem`, `libobjc`, `libz`, `Metal`), NEON SIMD, 5 Metal 3/4 compute kernels, lazy `/usr/lib/libcurl.4.dylib`.
- **Linux x86-64 (`src/asm_x86_64/*.S`, 45,883 lines)**: `182.0 KB` (`186,416 B`) PIE ELF binary (`GNU_STACK RW`), SSE4.2 SIMD + hardware `crc32c`, SSE4.2 CPU fallback for `pm_metal_*`, lazy `libcurl.so.4`, linking `-lz -lpthread -ldl -lutil`.
- **Linux RISC-V 64 (`src/asm_riscv64/*.S`, 37,788 lines)**: `126.1 KB` (`129,112 B`) PIE ELF binary (`GNU_STACK RW`), RV64GC compressed instructions, pure assembly SHA-256/HMAC-SHA256 and `pm_metal_*` CPU fallback, lazy `libcurl.so.4`.
- **ESP32-C6 bare-metal (`src/asm_esp32c6/*.S`, 4,541 lines)**: `16.3 KB` (`16,676 B`) freestanding RV32IMAC raw firmware with USB-Serial-JTAG REPL, JSON/SSE parser, and agent state machine.

All three host ports share the exact same C ABI (`include/pi_metal.h`), the shared zlib-packed string and table blob (`src/asm/pack_common.py`, `--elf` on Linux), and all 63 test suites across 4 test binaries (`make test`).

<details>
<summary>Build outputs, module layout, and subagent tool architecture</summary>

| Binary | Role |
|---|---|
| `build/pi-metal` | `151.5 KB` (`155,128 B`) 100% pure-ASM production CLI, interactive TUI, live HTTPS streaming client, OAuth/auth manager, and Metal 3/4 host (4 linked dylibs) |
| `build/pi-metal-test` | 33 ported Pi, auth/TUI, and pure-ASM test suites linking the exact same `build/asm_*.o` objects |
| `build/test-responses` | 10 loopback test suites for OpenAI Responses, Codex Responses, Azure Responses, and Radius `pi-messages` |
| `build/pi-metal-test-clouds` | 7 loopback test suites for Google Generative AI, Vertex AI (API key + ADC), Mistral Conversations, and Amazon Bedrock (SigV4 + EventStream) |
| `build/pi-metal-test-oauth` | 13 loopback test suites for PKCE, manual paste, device code, state check, cancel/timeout, and token refresh across all 7 OAuth flows |
| `build/pi-metal-bench` | Micro-ops, end-to-end workloads, local test server SSE streaming API, and Metal 3/4 crossover sweeps |

| Layer | Modules (`src/asm/*.S`, `src/metal/*`) | Responsibility |
|---|---|---|
| Hot-Path Primitives | `pm_clock_arena.S`, `pm_hash_str.S`, `pm_ring.S`, `pm_json_sse.S`, `pm_dispatch.S`, `pm_tui_diff.S` | `cntvct_el0` timing, bump arena, LSE `casal` ABA slab, SPSC/MPMC/Chase-Lev queues, 64-byte NEON string/JSON/SSE scanners, minimal-hash tool lookup, 16-byte cell NEON TUI diff |
| Shared Runtime & Packed Data | `pm_common.S`, `pm_runtime.S`, `pack_common.py` | Shared AAPCS64 prologues/epilogues, buffers, JSON/form bytecode emitter, JWT account extractor, image/tool-schema helpers, and one zlib-compressed string/table blob shared across all modules |
| Auth, OAuth & Catalog | `pm_auth.S`, `pm_oauth.S`, `pm_catalog.S` | Pi-compatible `~/.pi/agent/auth.json` (`0600`, atomic replace, lock, `$VAR` and `!command` resolution), PKCE + device-code OAuth sign-ins & refresh, 43-provider registry, Pi / Grok Build / OpenCode catalog discovery |
| Providers & Protocols | `pm_provider.S`, `pm_responses.S`, `pm_google.S`, `pm_mistral.S`, `pm_bedrock.S` | Lazy `libcurl` `pm_http_stream`, Anthropic Messages, OpenAI Chat Completions, OpenAI & Codex Responses, Azure OpenAI Responses, Google Generative AI & Vertex AI (ADC), Mistral Conversations, Amazon Bedrock Converse Stream (SigV4 + binary EventStream), Radius `pi-messages`, `PI_IMAGE_PATH` image attachment |
| Agent, Tools & Extensions | `pm_agent.S`, `pm_tools.S`, `pm_subagent.S`, `pm_session.S`, `pm_skill.S`, `pm_extension.S`, `pm_json.S`, `pm_stream.S` | Pi agent loop, parallel tool execution, hooks, steering/follow-up queues, 7 core tools + 8th `subagent` tool, v3 JSONL sessions + compaction, `--skill` loader, `/trust-extension` native command loader |
| Metal 3 & Metal 4 GPU | `pm_metal.S`, `pm_kernels.metal`, `pack_metal.py` | Direct `objc_msgSend` Metal host (zero ObjC metadata, zero CoreFoundation), 5 shared-UMA compute kernels across Metal 3 and native Metal 4 (`MTL4CommandQueue`, `MTLResidencySet`, `MTLSharedEvent`) |
| Native TUI & CLI | `pm_tui.S`, `pm_tui_app.S`, `pm_cli.S`, `pm_main.S`, `include/pm_asm_abi.inc` | Double-buffered synchronized-output TUI (`Pi-ASM` emblem, borderless transcript, markdown/code bands, inline `/login`, `/logout`, and `/model` pickers, masked secret entry, worker-thread OAuth UI, rule editor, 2-line footer), CLI flags, LF-only JSONL RPC, 4-byte `_main` |

`subagent` is registered as a first-class 8th tool wired directly to the Chase-Lev work-stealing `pm_subagent_pool_t`, supporting single `task` or parallel `tasks` fan-out, `max_concurrency`/`model`/`system` overrides, and cooperative parent abort propagation. See [BENCHMARKS.md](BENCHMARKS.md) for the historical per-object `.o` byte table and Mach-O segment audit.

</details>

<details>
<summary>63/63 test suites across 4 test binaries (make test)</summary>

All 63 suites (`make test`: 33 in `tests/test_pi_ported.c`, 10 in `tests/test_responses.c`, 7 in `tests/test_clouds.c`, 13 in `tests/test_oauth.c`) link `build/asm_*.o` and pass with zero warnings (`-Wall -Wextra -Wpedantic -Werror`) and under macOS Guard Malloc on Apple M3 Ultra (Metal 3), alongside `make check-pure-asm`:

- **Core, tools, agent, Metal, TUI, skills, images, extensions (`build/pi-metal-test`, 33 suites)**:
  1. ARM64 ASM bump arena and ABA-tagged lock-free slab allocator
  2. ARM64 ASM SPSC, multi-threaded Vyukov MPMC, and Chase-Lev work-stealing queues
  3. ARM64 NEON `fnv1a64`, `wyhash64`, hardware `crc32c`, `memchr`, `count_byte`, `memeq`, `find_substr`, `to_lower`, `u32_to_ascii`
  4. Strict JSON parse/stringify, streaming partial JSON salvage, and incremental SSE decoder
  5. LF-only JSONL framing preserving U+2028/U+2029 inside strings
  6. Pi `truncateHead`, `truncateTail`, and `truncateLine` boundary rules
  7. Core `read`, `write`, and `edit` tools
  8. Edit edge cases (600-line gap collapse, non-incremental matching, atomic failure, EACCES, legacy `oldText`/`newText`)
  9. Core `bash`, `ls`, `find`, and `grep` tools
  10. Agent loop core (truncated `length` guard, parallel tool ordering, `beforeToolCall`, `durationMs`, `continue`, `reset`)
  11. Agent loop advanced (`transformContext`, `missingToolError`, `afterToolCall`, batch termination, tool loadout diffing)
  12. Session v3 JSONL persistence, reload, `context_edit`, and compaction projection
  13. Session branching projection and TUI markdown + subagent grid rendering
  14. Subagent pool fan-out/fan-in (256 concurrent subagents and pre-aborted batch handling)
  15. Subagent bounded concurrency enforcement and mid-flight abort
  16. TUI synchronized output framing, zero-byte static diff, and single-cell dirty tracking
  17. Real macOS PTY interactive TUI test (`Pi-ASM` emblem, editing, `/help`, `/quit`)
  18. Catalog discovery (Pi, Grok Build, OpenCode), `PM_ENV_ONLY`, `/v4` gateway routing, and `/model` picker
  19. Bit-exact Metal 3 (M3 Ultra) and Metal 4 (M5) GPU vs CPU ASM parity across all 5 compute kernels
  20. Model-callable 8th `subagent` tool
  21. Anthropic Messages API loopback test (SSE deltas, headers, multi-turn tool calls)
  22. OpenAI Chat Completions API loopback test (SSE chunked `tool_calls`, multi-turn tool results)
  23. OpenCode Go / `opencode.ai` `x-opencode-session` header test
  24. Fast ARM64 `_pm_tool_dispatch_asm` lookup parity
  25. Skill files (`--skill` front matter, size limits, binary and missing files)
  26. Image attachments (`PI_IMAGE_PATH` PNG/JPEG validation)
  27. Native extensions (`/trust-extension`, reserved commands, path checks)
  28. `auth.json` storage, `0600`/`0700` permissions, lock & stale-lock recovery, `$VAR` & `!command` resolution, broken-JSON protection, and priority order
  29. Real PTY `/login` and `/logout` test (masked key entry never in PTY output, Escape cancel, Cloudflare extra fields, OpenAI method picker, TypeSafe refusal, loopback key use)
  30. End-to-end loopback tests for OpenAI Responses, Azure Responses, Mistral Conversations, and Radius `pi-messages` via `pm_provider_stream`
  31. End-to-end loopback tests for Google Generative AI, Vertex AI (ADC), and Amazon Bedrock (SigV4 + EventStream) via `pm_provider_stream`
  32. `pm_http_stream` (POST/GET, honest `pi-asm` User-Agent, no redirect following) and 2,600-byte JWT credential round-trip / overflow rejection
  33. Protocol security and cross-model regression suite (custom `models.json` key isolation from `OPENAI_API_KEY`, CR/LF header/key rejection before network connect, oversized-key overflow rejection, Anthropic tool call ID normalization)
- **Responses & Radius (`build/test-responses`, 10 suites)**: OpenAI Responses, Codex Responses (JWT `accountId`, `originator: pi-asm`), Azure Responses (deployment map, `api-version`, resource validation), Radius `pi-messages`, images, aborts, CR/LF and overflow guards, and cross-model tool ID normalization
- **Cloud protocols (`build/pi-metal-test-clouds`, 7 suites)**: Google Generative AI, Google Vertex AI (API key + ADC + service-account error), Mistral Conversations (9-char tool IDs, array content), Amazon Bedrock Converse Stream (Bearer + SigV4 + binary EventStream CRC32), plus regression suites for JSON/Google/Vertex, Mistral, and Bedrock review fixes
- **Account sign-ins (`build/pi-metal-test-oauth`, 13 suites)**: Codex browser PKCE + manual paste + device code + oversized-token guard, ChatGPT dynamic client + strict guards + `auth.json` round-trip, cancel/timeout/unsupported, xAI device + refresh, Kimi device + retry refresh, Meta device + key mint + refresh, OpenRouter PKCE + no-op refresh, Radius browser + device + refresh, plus sign-in and auth storage review regression suites

</details>

## Contributing

Bug reports, tests and pull requests are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) explains the setup, the rules for the code and how to test a change.

## License

MIT, see [LICENSE](LICENSE). Pi-ASM is a port of [Pi](https://github.com/earendil-works/pi) by Earendil Inc., which is also MIT licensed.
