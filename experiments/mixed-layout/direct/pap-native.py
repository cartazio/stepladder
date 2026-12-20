"""Separate diagnostic processes: count PAP entries, sample their targets, run ticky."""
from collections import Counter
from pathlib import Path
import argparse
import json
import os
import re
import subprocess

here = Path(__file__).resolve().parent
root = here.parents[2]
perf = os.environ.get("PERF", "perf")


def binary(arm):
    return Path((root / ("dist-" + arm) / "loader.path").read_text().strip()).resolve(strict=True)


def addresses(exe):
    # EXEC, not PIE. Stop *after* loading the target's info pointer, before
    # adjusting it to read the function extra. Never assume a fixed IP.
    header = subprocess.check_output(["readelf", "-h", exe], text=True)
    assert re.search(r"Type:\s+EXEC\b", header)
    asm = subprocess.check_output(["objdump", "--no-show-raw-insn",
                                   "--disassemble=stg_PAP_apply", exe], text=True)
    entry = re.search(r"([0-9a-f]+) <stg_PAP_apply>:", asm)
    target = re.search(r"mov\s+0x10\(%rcx\),%rbx\s+\w+:\s+mov\s+%rbx,%rax\s+"
                       r"\w+:\s+and\s+\$0xfffffffffffffff8,%rax\s+"
                       r"\w+:\s+mov\s+\(%rax\),%rax\s+([0-9a-f]+):\s+add\s+\$[^,]+,%rax", asm)
    assert entry and target, "inspect the RTS disassembly for this compiler"
    return int(entry[1], 16), int(target[1], 16)


def targets(exe, data, ip):
    text = subprocess.check_output([perf, "script", "-i", data, "-F", "ip,uregs"], text=True)
    hits = Counter()
    for line in text.splitlines():
        m = re.fullmatch(r"\s*([0-9a-f]+) ABI:2\s+AX:(0x[0-9a-f]+)\s*", line)
        assert m and int(m[1], 16) == ip, line
        hits[m[2]] += 1
    assert hits
    locations = subprocess.check_output(["addr2line", "-e", exe, *hits], text=True).splitlines()
    counts = Counter()
    for addr, source in zip(hits, locations, strict=True):
        source = source.removeprefix(str(root) + "/").lstrip("/")
        counts[source] += hits[addr]
    return dict(samples=hits.total(), period=4001, locations=dict(counts.most_common()))


def sample(arm, source, out):
    exe = binary(arm)
    start, target = addresses(exe)
    stats = {}
    for mode, ip in [("pap-count", start), ("pap-targets", target)]:
        name = arm + "-" + mode
        subprocess.run([here / "perf-phase.sh", mode, name, exe,
                        "--load-only", source, "+RTS", "-T"], cwd=out, check=True,
                       env=dict(os.environ, PAP_IP=hex(ip)))
        assert "entities=3645173" in (out / (name + ".out")).read_text().splitlines()
        if mode == "pap-count":
            [row] = [line.split(";") for line in (out / (name + ".stat")).read_text().splitlines()
                     if ";" in line]
            assert float(row[4]) == 100
            stats["load_PAP_apply_entries"] = int(row[0])
        else:
            stats["sampled_targets"] = targets(exe, out / (name + ".data"), target)
        print(arm, mode, flush=True)
    return stats


def ticky_counts(arm, source, out):
    ticky = out / (arm + ".ticky")
    with (out / (arm + ".ticky.out")).open("xb") as log:
        subprocess.run(["taskset", "-c", os.environ.get("CPU", "2"), binary("ticky-" + arm),
                        "--load-only", source, "+RTS", "-T", "-r" + str(ticky)], check=True, stdout=log)
    assert "entities=3645173" in (out / (arm + ".ticky.out")).read_text().splitlines()
    text = ticky.read_text()
    stats = {k: int(v) for v,k in re.findall(
        r"(?m)^ *(\d+) +(ALLOC_PAP_ctr|ALLOC_PAP_gds|ENT_PAP_ctr|UNKNOWN_CALL_ctr|ALLOC_FUN_ctr|ALLOC_FUN_gds|ALLOC_CON_ctr|ALLOC_CON_gds|ALLOC_THK_gds)\s*$", text)}
    assert "ALLOC_PAP_ctr" in stats
    return stats


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["ticky", "sample"])
    parser.add_argument("input", type=Path)
    parser.add_argument("new_directory", type=Path)
    parser.add_argument("--arms", nargs="+", choices=["incremental","immutable","saturated"],
                        default=["incremental","immutable","saturated"])
    args = parser.parse_args()
    out = args.new_directory.resolve()
    out.mkdir()
    for arm in args.arms:
        measure = ticky_counts if args.mode == "ticky" else sample
        result = measure(arm, args.input.resolve(strict=True), out)
        print(arm, str(result)[:180], flush=True)
        (out / (arm + ".json")).write_text(json.dumps(result, indent=2) + "\n")
