#!/usr/bin/env bash
# Run in a disposable checkout. Cargo embeds the path of its hexyl binary
# in the integration test harness, so run the compiled harness directly.
set -euo pipefail
candidate=$(realpath "${1:-./bhex}")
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
harness=(target/debug/deps/integration_tests-*)
# Cargo also creates dependency metadata files next to the executable.
for file in "${harness[@]}"; do
    if [[ -x "$file" ]]; then runner=$file; fi
done
install -m755 "$candidate" target/debug/hexyl
cmp "$candidate" target/debug/hexyl
"${runner:?missing integration test executable}"
