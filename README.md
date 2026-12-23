# bhex

[![Compatibility](https://github.com/iarmankhan/bhex/actions/workflows/check.yml/badge.svg)](https://github.com/iarmankhan/bhex/actions/workflows/check.yml)

A streaming hex viewer written in [Blood](https://blood-lang.org/). Inspect file headers, compare byte ordering, and preview binary data from a pipe. This is an independent port of the [hexyl](https://github.com/sharkdp/hexyl) command line.

## Try it

On Linux x86-64, install [Blood 0.0.19](https://github.com/anomalyco/blood/releases/tag/v0.0.19), Clang 18, glibc development files and binutils.

```sh
git clone https://github.com/iarmankhan/bhex.git
cd bhex
scripts/build-release.sh
./bhex -n 64 ./bhex
printf 'hello\n' | ./bhex --color=never --panels=1
./bhex --skip=-32 -g4 -e ./bhex
```

```text
┌────────┬─────────────────────────┬────────┐
│00000000│ 68 65 6c 6c 6f 0a       │hello_  │
└────────┴─────────────────────────┴────────┘
```

By default consecutive full rows filled with the same byte collapse to a marker. Use `-v` to print every row, `-p` for plain output, or `--base binary` for bits. Negative skips require seekable input.

## Compatibility

Run `scripts/upstream.sh ./bhex` with Git, jq and Rust 1.88 or newer. The runner fetches a [pinned hexyl 0.17.0 revision](https://github.com/sharkdp/hexyl/tree/6ecc29b9c8c84d08a7e860f7f69c22b113b480ea) into a temporary directory, runs the Rust baseline and replaces its executable with bhex. It reruns the same compiled integration harness without modifying the tests. Both runs unset `NO_COLOR` so ANSI checks can run.

All 41 CLI integration cases pass locally on Linux x86-64. The 15 Rust unit tests exercise the original implementation only. This first port covers the viewer, with limitations:

- Automatic sizing assumes 80 columns. Use `--terminal-width` or `--panels` to override it.
- Arguments must be UTF-8. File contents may contain arbitrary bytes.
- C include generation, shell completions, gradient color schemes and the color-table command are outside this version. Some option combinations and diagnostics differ.
