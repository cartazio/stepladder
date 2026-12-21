"""Measure the reusable structural-index pass on the actual full Voron input."""
from pathlib import Path
import argparse
import hashlib
import json
import os
import random
import secrets
import statistics
import subprocess

HERE = Path(__file__).resolve().parent
INPUT_HASH = "ac7c5547b6d7c3a2a5a1171c1513768360d21d7899cb100c1949b0050cefedf3"


def digest(path):
    with path.open("rb") as handle:
        return hashlib.file_digest(handle, "sha3_256").hexdigest()


def read_result(path):
    values = dict(line.split("=", 1) for line in path.read_text().splitlines() if "=" in line)
    return {key: float(value) if key.endswith("_seconds") else int(value)
            for key, value in values.items() if key != "measurement"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("new_directory", type=Path)
    parser.add_argument("--arm", action="append", required=True)
    parser.add_argument("--seed", type=int)
    parser.add_argument("--cache", action="store_true")
    args = parser.parse_args()
    assert not os.getenv("GHCRTS"), "unexpected ambient RTS options"
    source = args.input.resolve(strict=True)
    assert digest(source) == INPUT_HASH
    arms = {key: Path(value).resolve(strict=True) for key, value in (a.split("=", 1) for a in args.arm)}
    assert set(arms) <= {"count", "cons", "intmap", "tree"}
    assert 2 <= len(arms) == len(args.arm)
    output = args.new_directory.resolve()
    output.mkdir()
    seed = secrets.randbits(128) if args.seed is None else args.seed
    rng = random.Random(seed)
    base = list(arms)
    rng.shuffle(base)
    orders = []
    for sequence in [base, list(reversed(base))]:
        shifts = list(range(len(sequence)))
        rng.shuffle(shifts)
        orders.extend(sequence[i:] + sequence[:i] for i in shifts)
    binaries = {}
    for name, binary in arms.items():
        info = subprocess.check_output([binary, "+RTS", "--info"], text=True)
        sections = subprocess.check_output(["readelf", "-SW", binary], text=True)
        assert '("RTS way", "rts_v")' in info and ".debug_info" in sections and ".debug_line" in sections
        binaries[name] = {"path": str(binary), "sha3_256": digest(binary), "rts_info": info}
    manifest = {"author": "Carter Schonwald", "input": str(source), "input_sha3_256": INPUT_HASH,
                "input_bytes": source.stat().st_size, "cpu": 2, "seed": seed,
                "randomization": "Python random.Random (MT19937), secrets.randbits(128) seed; randomized balanced rotations and reversed rotations",
                "orders": orders, "binaries": binaries, "compiler_options": "-O2 -g2; no -prof",
                "measurement": "mmap + structural scan/count, strict flat index, IntMap conversion, or directly nested tree; no scalar/schema decoding",
                "cache_state": "page-cache warm from input hashing and full-file preflight; fresh read-only mapping per process; no prefaulting",
                "rts_options": ["-T", "-s"], "cache_counters_separate": args.cache}
    (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print("seed", seed, flush=True)
    reference = None
    identity_keys = ("input_bytes", "groups", "separators", "maximum_depth", "position_checksum")
    for name, binary in arms.items():
        with (output / (name + ".preflight")).open("x") as log:
            subprocess.run(["taskset", "-c", "2", binary, "--load-only", source, "+RTS", "-T"], check=True, stdout=log)
        values = read_result(output / (name + ".preflight"))
        actual = tuple(values[k] for k in identity_keys)
        if reference is None:
            reference = actual
        assert actual == reference
        print("preflight", name, values["load_seconds"], values["load_allocated_bytes"], actual, flush=True)
    results = []
    for mode in (["stat", "cache-stat"] if args.cache else ["stat"]):
        for block, order in enumerate(orders):
            for name in order:
                prefix = f"{mode}-{block}-{name}"
                subprocess.run([HERE / "perf-phase.sh", mode, prefix, arms[name], "--load-only", source,
                                "+RTS", "-T", "-s"], check=True, cwd=output)
                values = read_result(output / (prefix + ".out"))
                assert tuple(values[k] for k in identity_keys) == reference
                counters = [line.split(";") for line in (output / (prefix + ".stat")).read_text().splitlines() if ";" in line]
                assert len(counters) == (9 if mode == "stat" else 4), counters
                assert all(float(row[4]) == 100 for row in counters), counters
                assert len({row[3] for row in counters[:4]}) == 1
                row = {"mode": mode, "block": block, "arm": name, **values,
                       **{item[2]: float(item[0]) for item in counters}, "counter_running_ns": int(counters[0][3])}
                results.append(row)
                (output / "runs.json").write_text(json.dumps(results, indent=2) + "\n")
                print(mode, block, name, values["load_seconds"], values["load_allocated_bytes"], flush=True)
        selected = [row for row in results if row["mode"] == mode]
        keys = set(selected[0]) - {"mode", "arm", "block"}
        medians = {name: {key: statistics.median(row[key] for row in selected if row["arm"] == name)
                          for key in sorted(keys)} for name in arms}
        (output / (mode + "-medians.json")).write_text(json.dumps(medians, indent=2) + "\n")
        print("MEDIANS", mode, json.dumps({name: row["load_seconds"] for name, row in medians.items()}), flush=True)


if __name__ == "__main__":
    main()
