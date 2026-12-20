"""Separate diagnostics: exact entry totals and ticky. Use pap-exact.py for target census."""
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


def count(arm, source, out):
    exe = binary(arm)
    start, _ = addresses(exe)
    name = arm + "-pap-count"
    subprocess.run([here / "perf-phase.sh", "pap-count", name, exe,
                    "--load-only", source, "+RTS", "-T"], cwd=out, check=True,
                   env=dict(os.environ, PAP_IP=hex(start)))
    assert "entities=3645173" in (out / (name + ".out")).read_text().splitlines()
    [row] = [line.split(";") for line in (out / (name + ".stat")).read_text().splitlines()
             if ";" in line]
    assert float(row[4]) == 100
    return {"load_PAP_apply_entries": int(row[0])}


def ticky_counts(arm, source, out):
    ticky = out / (arm + ".ticky")
    with (out / (arm + ".ticky.out")).open("xb") as log:
        subprocess.run(["taskset", "-c", os.environ.get("SL_CPU", "2"), binary("ticky-" + arm),
                        "--load-only", source, "+RTS", "-T", "-r" + str(ticky)], check=True, stdout=log)
    assert "entities=3645173" in (out / (arm + ".ticky.out")).read_text().splitlines()
    text = ticky.read_text()
    stats = {k: int(v) for v,k in re.findall(
        r"(?m)^ *(\d+) +(ALLOC_PAP_ctr|ALLOC_PAP_gds|ENT_PAP_ctr|UNKNOWN_CALL_ctr|ALLOC_FUN_ctr|ALLOC_FUN_gds|ALLOC_CON_ctr|ALLOC_CON_gds|ALLOC_THK_gds)\s*$", text)}
    assert "ALLOC_PAP_ctr" in stats
    return stats


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["ticky", "count"])
    parser.add_argument("input", type=Path)
    parser.add_argument("new_directory", type=Path)
    parser.add_argument("--arms", nargs="+", choices=["stock","incremental","immutable","saturated","shared"],
                        default=["incremental","immutable","saturated"])
    args = parser.parse_args()
    out = args.new_directory.resolve()
    out.mkdir()
    for arm in args.arms:
        measure = ticky_counts if args.mode == "ticky" else count
        result = measure(arm, args.input.resolve(strict=True), out)
        print(arm, str(result)[:180], flush=True)
        (out / (arm + ".json")).write_text(json.dumps(result, indent=2) + "\n")
