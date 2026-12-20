"""Full Voron controls: explicit executable manifest, randomized blocked order, IBS."""
from pathlib import Path
import argparse
import hashlib
import json
import os
import random
import secrets
import statistics
import subprocess
import sys

here = Path(__file__).resolve().parent
INPUT = "ac7c5547b6d7c3a2a5a1171c1513768360d21d7899cb100c1949b0050cefedf3"
CANONICAL = "ce8b87af6574a09de208a9fa7765ccb5a3ca6fdb60b8178837609e5fd5eca031"


def sha(p):
    with p.open("rb") as f:
        return hashlib.file_digest(f, "sha3_256").hexdigest()


def stats(p):
    pairs = dict(l.split("=", 1) for l in p.read_text().splitlines() if "=" in l)
    assert pairs["entities"] == "3645173"
    return {k: float(v) if k.endswith("_seconds") else int(v)
            for k, v in pairs.items() if k.startswith("load_")}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("new_directory", type=Path)
    parser.add_argument("--arm", action="append", required=True, help="name=executable")
    parser.add_argument("--seed", type=int, help="replay a previously recorded seed")
    args = parser.parse_args()
    source = args.input.resolve(strict=True)
    assert sha(source) == INPUT and not os.getenv("GHCRTS")
    arms = dict(a.split("=", 1) for a in args.arm)
    assert len(arms) == len(args.arm) and {"original", "shared"} <= arms.keys()
    bins = {a: Path(p).resolve(strict=True) for a, p in arms.items()}
    out = args.new_directory.resolve()
    out.mkdir()
    seed = secrets.randbits(128) if args.seed is None else args.seed
    rng = random.Random(seed)
    base = list(arms)
    rng.shuffle(base)
    orders = []
    for sequence in [base, list(reversed(base))]:
        shifts = list(range(len(base)))
        rng.shuffle(shifts)
        orders.extend(sequence[i:] + sequence[:i] for i in shifts)
    manifest = dict(author="Carter Schonwald", input_sha3_256=INPUT,
                    canonical_sha3_256=CANONICAL, cpu=2, seed=seed,
                    generator="Python random.Random (MT19937); seed from secrets.randbits(128)",
                    order=orders, binaries={a: dict(path=str(p), sha3_256=sha(p)) for a, p in bins.items()})
    (out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print("seed", seed, flush=True)
    for arm, binary in bins.items():
        target = out / (arm + ".step")
        with (out / (arm + ".verify")).open("x") as log:
            subprocess.run(["taskset", "-c", "2", binary, source, target, "+RTS", "-T"],
                           check=True, stdout=log)
        stats(out / (arm + ".verify"))
        assert "verification=canonical-reread-write-equal" in (out / (arm + ".verify")).read_text()
        assert sha(target) == CANONICAL
        print("verified", arm, flush=True)
    rows = []
    for block, order in enumerate(orders):
        for arm in order:
            prefix = arm + "-" + str(block)
            subprocess.run([here / "perf-phase.sh", "stat", prefix, bins[arm], "--load-only", source,
                            "+RTS", "-T", "-s"], cwd=out, check=True)
            row = stats(out / (prefix + ".out"))
            raw = [l.split(";") for l in (out / (prefix + ".stat")).read_text().splitlines() if ";" in l]
            assert len(raw) == 9 and all(float(r[4]) == 100 for r in raw), raw
            assert len({r[3] for r in raw[:4]}) == 1
            row.update({r[2]: float(r[0]) for r in raw})
            row["counter_running_ns"] = int(raw[0][3])
            rows.append(dict(block=block, arm=arm, **row))
            (out / "runs.json").write_text(json.dumps(rows, indent=2) + "\n")
            print(block, arm, row["load_seconds"], row["load_allocated_bytes"], flush=True)
    keys = set.intersection(*(set(r) for r in rows)) - {"block", "arm"}
    medians = {a: {k: statistics.median(r[k] for r in rows if r["arm"] == a) for k in sorted(keys)} for a in arms}
    paired = {a: [next(r["load_seconds"] for r in rows if r["block"] == b and r["arm"] == a)
                  - next(r["load_seconds"] for r in rows if r["block"] == b and r["arm"] == "original")
                  for b in range(len(orders))] for a in arms if a != "original"}
    result = dict(manifest=manifest, medians=medians, paired_seconds_vs_original=paired, runs=rows)
    (out / "comparison.json").write_text(json.dumps(result, indent=2) + "\n")
    for a in arms:
        print("median", a, medians[a]["load_seconds"], flush=True)
    for arm, binary in bins.items():
        for mode in ("ibs-op", "ibs-fetch"):
            prefix = arm + "-" + mode
            subprocess.run([here / "perf-phase.sh", mode, prefix, binary, "--load-only", source,
                            "+RTS", "-T"], cwd=out, check=True)
            subprocess.run([sys.executable, here / "check-ibs.py", out / (prefix + ".data"),
                            out / (prefix + ".audit.json")], check=True)
            print("profiled", arm, mode, flush=True)


if __name__ == "__main__":
    main()
