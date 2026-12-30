# Contributing to Pi-ASM

Bug reports, fixes, tests, speedups and new features are all welcome. You do not need to be an assembly expert: tests, benchmarks on other Macs and clear bug reports help just as much.

## Good places to start

- **Run it on your Mac.** The timings so far come from an Apple M3 Ultra and an Apple M5. Reports from other Apple Silicon chips are useful.
- **Find a difference from Pi.** Pi-ASM ports the behaviour of [Pi](https://github.com/earendil-works/pi) 1.4.0. If the same input gives a different result, open an issue.
- **Add a missing test.** Edge cases in the tools, the JSON parser and the terminal UI are the easiest to pick up.
- **Make something smaller or faster.** Bring numbers from before and after.

For anything large, such as a new provider, a new tool or a new module, please open an issue first so we can agree on the approach before you write a lot of assembly.

## Set up

You need a Mac with Apple Silicon, the Xcode Command Line Tools (`xcode-select --install`) and Python 3, which the build uses to pack text and GPU kernels.

Fork the repository on GitHub, then:

```bash
git clone https://github.com/YOUR-USERNAME/Pi-ASM
cd Pi-ASM
make -j8
make check-pure-asm
make test
```

The last line should end with `0 failed`. The tests need no API key and cost nothing: provider tests talk to a small server on your own machine.

To try the program without a model:

```bash
./build/pi-metal --mock -p "hello"
./build/pi-metal --mock --tui
```

## Where things are

| Path | What is in it |
|---|---|
| `src/asm/` | The program itself, in ARM64 assembly |
| `src/metal/` | The GPU kernels and the script that packs them |
| `include/pi_metal.h` | Structs and functions as the C tests and benchmarks see them |
| `include/pm_asm_abi.inc` | The same struct sizes and offsets for the assembly |
| `tests/` | Test binaries: `test_pi_ported.c` (core, tools, TUI, auth), `test_responses.c`, `test_clouds.c`, `test_oauth.c` |
| `bench/` | Benchmarks, results and charts |

The [README](README.md#architecture-and-tests) lists what each module does.

## Rules for the code

- **No C or Objective-C in `src/`.** C is only for tests and benchmarks. `make check-pure-asm` checks this.
- **No new dependencies.** The program links only `libSystem`, `libobjc`, `libz` and `Metal`, and loads the system `libcurl` when it needs the network.
- **Follow the Apple ARM64 calling convention** in every function that other modules or C code call. Restore `x19` to `x28`, `x29`, `x30` and the low halves of `v8` to `v15` if you use them, keep `sp` aligned to 16 bytes, and never touch `x18`.
- **Keep both struct definitions the same.** A change to a struct in `pi_metal.h` needs the matching offsets and sizes in `pm_asm_abi.inc`. Nothing checks this for you, and a mismatch shows up as strange crashes.
- **Put text where the module keeps it.** Packed string tables live in `pack_tools.py`, `pack_prov.py`, `pack_auth.py`, `pack_oauth.py`, `pack_responses.py`, and `pack_clouds.py` (all compressed at build time, with BSS buffers sized from their unpacked length). The text in `pm_cli.S`, including `--help`, is a compressed block inside the file, so mention it in your pull request if you change it.
- **Match the style around you.** Four spaces, one instruction per line, `.equ` names instead of bare offsets, and names that explain themselves. The assembly has no comments, so put the reasoning in the commit message.
- **Never commit keys, tokens or private transcripts,** also not in tests, logs or issues.

## Tests

A bug fix should come with a test that fails without it. A new feature needs a test of its own.

1. Write a `static int test_...(void)` function in `tests/test_pi_ported.c` (or in `tests/test_responses.c`, `tests/test_clouds.c`, or `tests/test_oauth.c` for protocol/OAuth changes). Check with `PM_ASSERT` / `OA_ASSERT` and return `0` at the end.
2. Add it to the suite's runner function.
3. Run `make test` (runs all four test binaries).

Tests must not need the internet, a real API key or files from your home folder.

## Speed and size

If your change claims to be faster, show it:

- Compare before and after on the same machine, with nothing else running.
- Alternate the two builds and repeat, instead of running one after the other once.
- Give the chip, the macOS version and the exact command. `make bench` runs the built-in set.
- Say so when something got slower or made no difference.

For size, compare `ls -l build/pi-metal` before and after. Please leave the published numbers and charts alone unless the pull request is about them. [BENCHMARKS.md](BENCHMARKS.md#method-and-conditions) explains how they were measured.

## Report a bug

[Open an issue](https://github.com/lintware/Pi-ASM/issues/new/choose). The form asks for:

- your chip and macOS version
- the commit you built (`git rev-parse --short HEAD`)
- the exact command, what you expected and what happened
- for a crash, the top of the crash report from Console

Check that no API key is in it. If it also happens with `--mock`, say so, since that makes it much easier to find.

## Send a pull request

1. Make a branch and keep it to one change.
2. Run `make -j8 && make check-pure-asm && make test`.
3. Say what changed, why, and which Mac you tested on.

GitHub then builds and tests your pull request on an Apple Silicon Mac. If you are new here, a maintainer has to start that run first. Not finished yet? Open it as a draft and ask.

By contributing you agree that your work is released under the [MIT License](LICENSE) of this project.
