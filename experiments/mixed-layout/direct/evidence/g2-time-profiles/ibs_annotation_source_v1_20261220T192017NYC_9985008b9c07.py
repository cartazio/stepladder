"""Annotate actual instruction starts with accepted precise IBS sample counts."""
from pathlib import Path
import argparse
import hashlib
import json
import re
import subprocess


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("comparison_directory", type=Path)
    p.add_argument("symbolized_directory", type=Path)
    p.add_argument("arm")
    p.add_argument("new_prefix", type=Path)
    args = p.parse_args()
    for ext in (".json", ".txt"):
        assert not args.new_prefix.with_suffix(ext).exists()
    manifest = json.loads((args.comparison_directory/"manifest.json").read_text())
    binary = manifest["binaries"][args.arm]
    exe = Path(binary["path"])
    with exe.open("rb") as f:
        assert hashlib.file_digest(f,"sha3_256").hexdigest() == binary["sha3_256"]
    counts, totals, info = {}, {}, {}
    for mode in ("ibs-op", "ibs-fetch"):
        stem = args.arm + "-" + mode
        audit = json.loads((args.comparison_directory/(stem+".audit.json")).read_text())
        totals[mode] = audit["accepted_samples"]
        counts[mode] = {int(a,16):n for a,n in audit["accepted_ip_counts"].items()}
        profile = json.loads((args.symbolized_directory/(stem+".json")).read_text())
        info.update({int(r["ip"],16):r for r in profile["addresses"] if r["resolution"] != "perf DSO/kernel"})
    asm = {}
    with subprocess.Popen(["objdump","-d","--no-show-raw-insn",exe],stdout=subprocess.PIPE,text=True) as proc:
        for line in proc.stdout:
            match = re.fullmatch(r"\s*([0-9a-f]+):\s+(.+)\n",line)
            if match and int(match[1],16) in info:
                asm[int(match[1],16)] = match[2]
        assert proc.wait() == 0
    # GHC embeds info tables among code. Linear objdump can decode through one
    # and lose instruction alignment. A validated precise Op IP supplies an
    # independent instruction-start anchor; Fetch addresses do not.
    anchored = []
    for ip in sorted((set(info) & counts["ibs-op"].keys()) - asm.keys()):
        text = subprocess.check_output(["objdump", "-d", "--no-show-raw-insn",
            "--start-address="+hex(ip), "--stop-address="+hex(ip+16), exe], text=True)
        matches = [m for line in text.splitlines() if
                   (m := re.fullmatch(r"\s*([0-9a-f]+):\s+(.+)",line)) and int(m[1],16)==ip]
        assert len(matches)==1 and "(bad)" not in matches[0][2], hex(ip)
        asm[ip] = matches[0][2]
        anchored.append(hex(ip))
    assert set(info) & counts["ibs-op"].keys() <= asm.keys()
    rows = [dict(address=hex(ip), instruction=asm.get(ip), source=r["source"], function=r["function"],
                 dwarf_function=r["dwarf_function"],
                 op_samples=counts["ibs-op"].get(ip,0),fetch_samples=counts["ibs-fetch"].get(ip,0))
            for ip,r in sorted(info.items())]
    result = dict(author="Carter Schonwald",binary=binary,totals=totals,
                  units="IBS counts, not time shares; Fetch-only positions need not be instruction starts",
                  precise_op_anchored_disassembly=anchored,instructions=rows)
    args.new_prefix.with_suffix(".json").write_text(json.dumps(result,indent=2)+"\n")
    with args.new_prefix.with_suffix(".txt").open("x") as f:
        f.write("Author: Carter Schonwald\nPrecise IBS instruction samples; not elapsed-time shares.\n\n")
        for r in rows:
            f.write("{op_samples:6d} Op  {fetch_samples:6d} Fetch  {address:>12}  {instruction}\n    {function}\n    {source}\n".format(**r))
    for r in sorted(rows,key=lambda r:-r["op_samples"])[:15]:
        print("{op_samples:5d} Op {fetch_samples:5d} Fetch {address} {instruction}\n  {source}".format(**r))


if __name__ == "__main__":
    main()
