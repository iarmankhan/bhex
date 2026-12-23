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

## Release benchmarks

On Linux x86-64, a 4 KiB preview took **0.671 ms with bhex and 1.133 ms with hexyl**. For 1 MiB the difference narrowed to 4.6%. All six cases produced identical output and diagnostics before timing.

| Input | hexyl 0.17.0 | bhex | Less wall time |
| --- | ---: | ---: | ---: |
| 64-byte header | 1.173 ms | 0.625 ms | 46.7% |
| 4 KiB | 1.133 ms | 0.671 ms | 40.8% |
| 1 MiB | 25.005 ms | 23.843 ms | 4.6% |
| 4 KiB with ANSI colors | 0.906 ms | 0.591 ms | 34.7% |
| 64 KiB in little-endian groups of four | 2.392 ms | 2.067 ms | 13.6% |
| 1 MiB of zeros, repeat suppression on | 1.327 ms | 0.899 ms | 32.2% |

[3,000 paired measurements](benchmarks/linux.csv) · [Executable checksums](benchmarks/linux.txt) · [Benchmark code](scripts/benchmark.py)

Run `scripts/upstream.sh ./bhex results.csv` with Python 3 and the tools below. CI runs the same command and archives the samples. Hexyl has no dedicated upstream performance suite at this revision. These are local comparisons of [bhex a557378](https://github.com/iarmankhan/bhex/commit/a557378) and the pinned Rust release build, using the hexyl executable itself as input except for zeros. Color is off unless indicated.

Median of five batch medians on an Intel Core i9-9900K, Ubuntu 24.04, Blood 0.0.19 and Rust 1.99.1. Each batch alternates launch order and discards ten warmups. Wall time includes startup with warm files and output redirected to /dev/null. The Linux bhex release links statically. CPU load, compiler and input content affect timings. CI fails on a correctness difference and reports timings without enforcing a speed threshold.

## Compatibility

Run `scripts/upstream.sh ./bhex` with Git, jq and Rust 1.88 or newer. The runner fetches a [pinned hexyl 0.17.0 revision](https://github.com/sharkdp/hexyl/tree/6ecc29b9c8c84d08a7e860f7f69c22b113b480ea) into a temporary directory, runs the Rust baseline and replaces its executable with bhex. It reruns the same compiled integration harness without modifying the tests. Both runs unset `NO_COLOR` so ANSI checks can run.

All 41 CLI integration cases pass locally on Linux x86-64. The 15 Rust unit tests exercise the original implementation only. This first port covers the viewer, with limitations:

- Automatic sizing assumes 80 columns. Use `--terminal-width` or `--panels` to override it.
- Arguments must be UTF-8. File contents may contain arbitrary bytes.
- C include generation, shell completions, gradient color schemes and the color-table command are outside this version. Some option combinations and diagnostics differ.
