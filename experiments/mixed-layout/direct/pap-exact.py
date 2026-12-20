"""Exact child-only PAP census; uprobes update maps, never sampled records."""
from pathlib import Path
import argparse
import hashlib
import importlib.util
import json
import re
import struct
import subprocess

here = Path(__file__).resolve().parent
root = here.parents[2]


def symbols(exe):
    text = subprocess.check_output(["nm", "-n", exe], text=True)
    return {m[2]: int(m[1], 16) for line in text.splitlines()
            if (m := re.fullmatch(r"([0-9a-fA-F]+) \w (.+)", line))}


def file_offset(exe, addr):
    with exe.open("rb") as f:
        h = struct.unpack("<16sHHIQQQIHHHHHH", f.read(64))
        assert h[0][:6] == b"\x7fELF\x02\x01" and h[1:3] == (2, 62)
        assert h[9] == 56
        f.seek(h[5])
        for _ in range(h[10]):
            kind, flags, offset, va, _, size, _, _ = struct.unpack("<IIQQQQQQ", f.read(56))
            if kind == 1 and flags & 1 and va <= addr < va + size:
                return offset + addr - va
    raise ValueError("address not in executable file-backed segment")


def run(exe, args, test=False):
    syms = symbols(exe)
    if test:
        ips = (syms["pap_entry"], syms["pap_target"], syms["gate"])
    else:
        spec = importlib.util.spec_from_file_location("pap_native", here / "pap-native.py")
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        ips = (*module.addresses(exe), syms["gate"])
    offsets = [file_offset(exe, ip) for ip in ips]
    command = [str(root / "dist-pap-exact/pap-exact"),
               str(root / "dist-pap-exact/pap-exact.bpf.o"), str(exe),
               *map(str, offsets), "2", "--", *args]
    p = subprocess.run(command, text=True, stdout=subprocess.PIPE, check=True)
    counts = {int(a, 16): dict(all=int(n), load=int(k)) for a, n, k in re.findall(
        r"(?m)^pap_target (0x[0-9a-f]+) all=(\d+) load=(\d+)$", p.stdout)}
    entries = re.search(r"(?m)^pap_entries all=(\d+) load=(\d+)$", p.stdout)
    assert entries and "pap_map_failures all=0 load=0" in p.stdout
    sums = {field: sum(x[field] for x in counts.values()) for field in ("all", "load")}
    assert sums == dict(zip(("all", "load"), map(int, entries.groups()))), (sums, entries.groups())
    names = subprocess.check_output(["addr2line", "-f", "-e", exe, *map(hex, counts)], text=True).splitlines()
    assert len(names) == 2 * len(counts)
    with exe.open("rb") as f:
        digest = hashlib.file_digest(f, "sha3_256").hexdigest()
    result = dict(executable=str(exe), executable_sha3_256=digest, command=command,
                  entry_target_gate_addresses=list(map(hex, ips)), file_offsets=offsets,
                  totals=sums, map_failures=0,
                  targets=[dict(address=hex(a), function=fun, location=loc, **counts[a])
                           for a, fun, loc in zip(counts, names[::2], names[1::2], strict=True)], stdout=p.stdout)
    if test:
        assert counts == {0x1111: dict(all=10010, load=10007), 0x2222: dict(all=514, load=509)}
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("executable", type=Path)
    parser.add_argument("new_output", type=Path)
    parser.add_argument("--self-test", action="store_true")
    options, tail = parser.parse_known_args()
    assert not options.new_output.exists()
    result = run(options.executable.resolve(strict=True), tail or ["--self-test"], options.self_test)
    with options.new_output.open("x") as f:
        json.dump(result, f, indent=2)
        f.write("\n")
    print(result["totals"])
