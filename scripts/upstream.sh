#!/usr/bin/env bash
# Run in a disposable checkout. Cargo embeds the path of its hexyl binary
# in the integration test harness, so run the compiled harness directly.
set -euo pipefail
candidate=$(realpath "${1:-./bhex}")
benchmark=$(realpath "$(dirname "$0")/benchmark.py")
report=$(realpath -m "${2:-benchmark.csv}")
test -x "$candidate"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cd "$work"
git init -q
git fetch -q --depth=1 https://github.com/sharkdp/hexyl.git 6ecc29b9c8c84d08a7e860f7f69c22b113b480ea
git checkout -q FETCH_HEAD
unset NO_COLOR
export CARGO_TARGET_DIR="$work/target"
cargo test --locked
# Ask Cargo for the paths. The artifact layout differs across toolchains.
cargo test --locked --no-run --test integration_tests --message-format=json > artifacts.jsonl
runner=$(jq -ser '.[] | select(.target.name=="integration_tests" and .executable!=null) | .executable' artifacts.jsonl)
binary=$(jq -ser '.[] | select(.target.name=="hexyl" and .target.kind==["bin"] and .executable!=null) | .executable' artifacts.jsonl)
test -x "$runner"
test -x "$binary"
# An executable may contain consecutive copies of a multi-byte pattern.
# Only single-byte runs should collapse, even when whole rows are equal.
printf "%s" "abcdabcdabcdabcdabcdabcdabcdabcd" > repeated.bin
"$binary" --color=never repeated.bin > expected
"$candidate" --color=never repeated.bin | cmp expected -
install -m755 "$candidate" "$binary"
cmp "$candidate" "$binary"
"$runner"

# Benchmark release binaries after the unmodified integration suite passes.
if [[ -n ${2:-} ]]; then
    cargo build --release --locked
    python3 "$benchmark" target/release/hexyl "$candidate" > "$work/results.csv"
    cp "$work/results.csv" "$report"
fi
