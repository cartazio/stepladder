"""Join audited IBS instruction addresses to DWARF and preserve GHC ticky layers."""
from collections import Counter
from bisect import bisect_right
from pathlib import Path
import argparse
import hashlib
import json
import os
import re
import struct
import subprocess


def executable_ranges(exe):
    with exe.open("rb") as f:
        h = struct.unpack("<16sHHIQQQIHHHHHH", f.read(64))
        assert h[0][:6] == b"\x7fELF\x02\x01" and h[1:3] == (2, 62) and h[9] == 56
        f.seek(h[5])
        segments = [struct.unpack("<IIQQQQQQ", f.read(56)) for _ in range(h[10])]
    return [(va, va + size) for kind, flags, _, va, _, size, _, _ in segments if kind == 1 and flags & 1]


def symbolize(exe, capture, audit):
    # perf supplies external-DSO/kernel names; use the actual sampled VA for
    # addr2line in the non-PIE loader, avoiding perf's unresolved DSO-relative rows.
    external = {}
    text = subprocess.check_output([os.environ.get("PERF", "perf"), "script", "-i", capture,
                                    "-F", "ip,sym,dso"], text=True)
    for line in text.splitlines():
        m = re.fullmatch(r"\s*([0-9a-f]+)\s+(.*?)\s+\((.*)\)", line)
        assert m, line
        external[int(m[1], 16)] = (m[2], m[3])
    ranges = executable_ranges(exe)
    counts = {int(a, 16): n for a, n in audit["accepted_ip_counts"].items()}
    local = [ip for ip in counts if any(lo <= ip < hi for lo, hi in ranges)]
    resolved = subprocess.check_output(["addr2line", "-f", "-e", exe],
        input="\n".join(map(hex, local)) + "\n", text=True).splitlines()
    assert len(resolved) == 2 * len(local)
    dwarf = dict(zip(local, zip(resolved[::2], resolved[1::2]), strict=True))
    table = []
    for line in subprocess.check_output(["nm", "-S", "-n", "--defined-only", exe], text=True).splitlines():
        m = re.fullmatch(r"([0-9a-f]+) ([0-9a-f]+) [TtWw] (.+)", line)
        if m and int(m[2], 16):
            table.append((int(m[1], 16), int(m[2], 16), m[3]))
    table.sort()
    starts = [a for a, _, _ in table]
    functions, sources = Counter(), Counter()
    rows = []
    for ip, n in counts.items():
        sym, dso = external[ip]
        function, source = dwarf.get(ip, (sym, ""))
        dwarf_function = function if ip in dwarf else None
        resolution = "DWARF enclosing region" if ip in dwarf else "perf DSO/kernel"
        if ip in dwarf:
            index = bisect_right(starts, ip) - 1
            if index >= 0:
                start, size, name = table[index]
                if ip < start + size:
                    function, resolution = name, "bounded ELF symbol + DWARF source"
        functions[(function, dso)] += n
        if source and not source.startswith("??"):
            sources[source] += n
        rows.append(dict(ip=hex(ip), samples=n, function=function, source=source, dso=dso,
                         dwarf_function=dwarf_function, resolution=resolution))
    assert sum(functions.values()) == audit["accepted_samples"]
    top = [dict(function=f, dso=d, samples=n, percent=100*n/audit["accepted_samples"])
           for (f, d), n in functions.most_common(50)]
    return dict(samples=audit["accepted_samples"], functions=top,
                sources=sources.most_common(50), addresses=sorted(rows, key=lambda x: -x["samples"]))


def ticky(path):
    text = path.read_text()
    counters = {k: int(v) for v, k in re.findall(r"(?m)^ *(\d+) +([A-Z][A-Za-z0-9_]+)\s*$", text)}
    rows = []
    for line in text.splitlines():
        m = re.fullmatch(r"\s*(\d+)\s+(\d+)\s+(\d+)\s+(\d+)\s+(\S+)\s+(.+)", line)
        if m:
            rows.append(dict(entries=int(m[1]),allocated_bytes=int(m[2]),name=m[6]))
    return dict(counters=counters, allocators=sorted(rows,key=lambda r:-r["allocated_bytes"]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("comparison_directory", type=Path)
    parser.add_argument("ticky_directory", type=Path)
    parser.add_argument("new_directory", type=Path)
    args = parser.parse_args()
    args.new_directory.mkdir()
    manifest = json.loads((args.comparison_directory / "manifest.json").read_text())
    result = dict(author="Carter Schonwald", units="IBS sample shares, not elapsed-time shares", profiles={}, ticky={})
    for arm in ("original", "saturated", "shared"):
        exe = Path(manifest["binaries"][arm]["path"])
        with exe.open("rb") as f:
            assert hashlib.file_digest(f,"sha3_256").hexdigest() == manifest["binaries"][arm]["sha3_256"]
        for mode in ("ibs-op", "ibs-fetch"):
            stem = arm + "-" + mode
            audit = json.loads((args.comparison_directory / (stem + ".audit.json")).read_text())
            profile = symbolize(exe, args.comparison_directory / (stem + ".data"), audit)
            (args.new_directory / (stem + ".json")).write_text(json.dumps(profile,indent=2)+"\n")
            result["profiles"][stem] = {k:v for k,v in profile.items() if k != "addresses"}
        if arm != "original":
            result["ticky"][arm] = ticky(args.ticky_directory / (arm + ".ticky"))
    (args.new_directory / "layers.json").write_text(json.dumps(result,indent=2)+"\n")


if __name__ == "__main__":
    main()
