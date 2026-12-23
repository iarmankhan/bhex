"""Compare complete invocations. Print every timed pair as CSV on stdout."""
import csv
import hashlib
import os
import statistics
import subprocess
import sys
import tempfile
import time
from pathlib import Path


def compare(name, commands, count, writer):
    reference, candidate = [subprocess.run(cmd, capture_output=True, check=True, timeout=30)
                            for cmd in commands]
    if (reference.stdout, reference.stderr) != (candidate.stdout, candidate.stderr):
        raise SystemExit(f"{name}: outputs differ, refusing to time")
    medians = [[], []]
    with open(os.devnull, "wb") as sink:
        for batch in range(5):
            samples = [[], []]
            for i in range(-10, count):
                elapsed = [0, 0]
                first = (batch + i) % 2
                for index in (first, 1 - first):
                    start = time.perf_counter_ns()
                    subprocess.run(commands[index], stdout=sink, check=True)
                    elapsed[index] = time.perf_counter_ns() - start
                if i >= 0:
                    writer.writerow([name, batch + 1, i + 1, *elapsed])
                    for j in range(2):
                        samples[j].append(elapsed[j])
            for j in range(2):
                medians[j].append(statistics.median(samples[j]))
    before, after = [statistics.median(v) / 1e6 for v in medians]
    print(f"{name}: {before:.3f} ms vs {after:.3f} ms ({(after / before - 1):+.1%})",
          file=sys.stderr)


def main():
    os.environ["LC_ALL"] = "C"
    os.environ.pop("NO_COLOR", None)
    if len(sys.argv) != 3:
        raise SystemExit("usage: benchmark.py HEXYL BHEX")
    programs = [Path(p).resolve() for p in sys.argv[1:]]
    for path in programs:
        print(path.name, hashlib.sha256(path.read_bytes()).hexdigest(), file=sys.stderr)
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(["case", "batch", "pair", "hexyl_ns", "bhex_ns"])
    with tempfile.TemporaryDirectory() as work:
        binary = programs[0]
        if binary.stat().st_size < 1048576:
            raise SystemExit("Use an unstripped hexyl release binary of at least 1 MiB")
        zeros = Path(work) / "zeros"
        zeros.write_bytes(bytes(1048576))
        for name, size, flags, source, count in [
            ("header", 64, [], binary, 200),
            ("page", 4096, [], binary, 200),
            ("full", 1048576, [], binary, 20),
            ("color", 4096, ["--color=always"], binary, 100),
            ("little", 65536, ["-g4", "-e"], binary, 40),
            ("zeros", 1048576, [], zeros, 40),
        ]:
            if "--color=always" not in flags:
                flags.append("--color=never")
            compare(name, [[exe, *flags, "-n", str(size), source] for exe in programs],
                    count, writer)


if __name__ == "__main__":
    main()
