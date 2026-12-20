"""Measure the three Cabal builds on the same AP214 Voron assembly (Linux x86-64)."""
from pathlib import Path
from itertools import permutations
import argparse
import hashlib
import json
import os
import statistics
import subprocess

here = Path(__file__).resolve().parent
root = here.parents[2]
arms = ("incremental", "immutable", "saturated")
source_sha = "ac7c5547b6d7c3a2a5a1171c1513768360d21d7899cb100c1949b0050cefedf3"
saved_sha = "ce8b87af6574a09de208a9fa7765ccb5a3ca6fdb60b8178837609e5fd5eca031"


def sha(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha3_256").hexdigest()


def loader(arm):
    return Path((root / ("dist-" + arm) / "loader.path").read_text().strip()).resolve(strict=True)


def read_stats(path):
    stats = dict(line.split("=", 1) for line in path.read_text().splitlines() if "=" in line)
    assert stats["entities"] == "3645173" and "evented-typed-AP214" in stats["strategy"]
    return {key: float(value) if key.endswith("_seconds") else int(value)
            for key, value in stats.items() if key.startswith("load_") or key == "entities"}


def measure(source, out):
    assert sha(source) == source_sha, "different input; this comparison pins the full Voron 2.4r2 assembly"
    assert not os.getenv("GHCRTS"), "start without RTS overrides"
    out.mkdir()
    cpu = os.getenv("CPU", "2")
    binaries = {arm: loader(arm) for arm in arms}
    # Warm all binaries and the file cache. Verification includes the separate
    # writer, reread and comparison, never a trial in the timed distribution.
    for arm, binary in binaries.items():
        dest = out / (arm + ".step")
        with (out / (arm + ".verify")).open("xb") as log:
            subprocess.run(["taskset", "-c", cpu, binary, source, dest, "+RTS", "-T"],
                           check=True, stdout=log)
        check = out / (arm + ".verify")
        read_stats(check)
        assert "verification=canonical-reread-write-equal" in check.read_text()
        assert sha(dest) == saved_sha
    for arm in arms[1:]:
        subprocess.run(["cmp", out / "incremental.step", out / (arm + ".step")], check=True)
    # Counterbalance adjacency and time trend without random scheduling noise.
    rows = []
    for pair, order in enumerate(list(permutations(arms)) * 2):
        for arm in order:
            name = arm + "-" + str(pair)
            subprocess.run([here / "perf-phase.sh", "stat", name, binaries[arm],
                            "--load-only", source, "+RTS", "-T", "-s"], cwd=out, check=True)
            stats = read_stats(out / (name + ".out"))
            stats["non_gc_seconds"] = stats["load_seconds"] - stats["load_gc_elapsed_ns"] / 1e9
            data = [line.split(";") for line in (out / (name + ".stat")).read_text().splitlines()
                    if ";" in line]
            assert len(data) == 9 and all(float(row[4]) == 100 for row in data), data
            # perf time_running is scheduled event time, not elapsed wall time.
            # All grouped hardware counters must run together, without multiplexing.
            assert len({row[3] for row in data[:4]}) == 1
            stats["event_cpu_seconds"] = int(data[0][3]) / 1e9
            stats["wall_minus_event_cpu_seconds"] = stats["load_seconds"] - stats["event_cpu_seconds"]
            stats.update({row[2]: float(row[0]) if row[2] == "task-clock" else int(row[0])
                          for row in data})
            print(pair, arm, stats["load_seconds"], stats["load_allocated_bytes"], flush=True)
            rows.append(dict(pair=pair, arm=arm, **stats))
    med = {arm: {k: statistics.median(r[k] for r in rows if r["arm"] == arm) for k in stats}
           for arm in arms}
    by_pair = [{r["arm"]: r["load_seconds"] for r in rows if r["pair"] == i} for i in range(12)]
    delta = {a + "_minus_" + b: [r[a]-r[b] for r in by_pair]
             for a,b in (("immutable","incremental"),("saturated","incremental"),("saturated","immutable"))}
    result = dict(author="Carter Schonwald", cpu=int(cpu), input_sha3_256=source_sha,
                  canonical_sha3_256=saved_sha, executable_sha3_256={a: sha(b) for a,b in binaries.items()},
                  median=med, paired_seconds=delta, runs=rows)
    (out / "comparison.json").write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(med, indent=2))
    for arm, binary in binaries.items():
        subprocess.run([here / "perf-phase.sh", "record", arm + "-cycles", binary,
                        "--load-only", source, "+RTS", "-T", "-s"], cwd=out, check=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("new_directory", type=Path)
    args = parser.parse_args()
    measure(args.input.resolve(strict=True), args.new_directory.resolve())
