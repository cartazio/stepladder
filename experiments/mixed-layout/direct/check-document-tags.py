"""Check Document constructor order against x86-64 GHC info tables and entries.

This reads the measured non-PIE ELF, not a prediction from declaration order.
The representation-specific checks deliberately fail on an unsupported layout.
"""
from pathlib import Path
import argparse
import hashlib
import json
import re
import struct
import subprocess


def declarations(path):
    text = path.read_text()
    match = re.search(r"^data Document\s*\n\s*= (.*?)\n\ndata Error", text, re.M | re.S)
    assert match, path
    fields = [" ".join(part.split()) for part in match[1].split("|")]
    result = [dict(name=part.split()[0], fields=part.partition(" ")[2]) for part in fields]
    assert len(result) == len({x["name"] for x in result}) == 21
    return result


def inspect(exe, source):
    ctors = declarations(source)
    symbols = {}
    for line in subprocess.check_output(["nm", "-n", "--defined-only", exe], text=True).splitlines():
        match = re.fullmatch(r"([0-9a-f]+) \S (.+)", line)
        if match:
            symbols[match[2]] = int(match[1], 16)
    with exe.open("rb") as f:
        header = struct.unpack("<16sHHIQQQIHHHHHH", f.read(64))
        assert header[0][:6] == b"\x7fELF\x02\x01" and header[1:3] == (2, 62)
        assert header[9] == 56
        f.seek(header[5])
        segments = [struct.unpack("<IIQQQQQQ", f.read(56)) for _ in range(header[10])]

        def readva(address, size):
            for kind, _, offset, base, _, file_size, _, _ in segments:
                if kind == 1 and base <= address and address + size <= base + file_size:
                    f.seek(offset + address - base)
                    return f.read(size)
            raise ValueError(hex(address))

        result = []
        for ordinal, ctor in enumerate(ctors):
            matches = [(name, addr) for name, addr in symbols.items()
                       if name.endswith("DocumentStream_" + ctor["name"] + "_con_info")]
            assert len(matches) == 1, (ctor, matches)
            name, addr = matches[0]
            tag = struct.unpack("<I", readva(addr - 4, 4))[0]
            assert tag == ordinal, (ctor, tag, ordinal)
            assembly = subprocess.check_output(["objdump", "-D", "--no-show-raw-insn",
                "--start-address=" + hex(addr), "--stop-address=" + hex(addr + 9), exe], text=True)
            # Constructor entry tags Node, then returns through the STG stack.
            entry = readva(addr, 7)
            if entry[:3] == b"\x48\xff\xc3":  # inc %rbx
                pointer_tag = 1
                assert entry[3:6] == b"\xff\x65\x00", assembly
            else:  # add $tag,%rbx
                assert entry[:3] == b"\x48\x83\xc3", assembly
                pointer_tag = entry[3]
                assert entry[4:7] == b"\xff\x65\x00", assembly
            assert pointer_tag == min(ordinal + 1, 7), (ctor, assembly)
            result.append(dict(**ctor, ordinal=ordinal, info_address=hex(addr),
                info_table_tag=tag, returned_pointer_tag=pointer_tag,
                direct_tag=pointer_tag < 7, entry_disassembly=assembly))
    with exe.open("rb") as f:
        digest = hashlib.file_digest(f, "sha3_256").hexdigest()
    return dict(binary=str(exe), binary_sha3_256=digest, constructors=result)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("before_binary", type=Path)
    p.add_argument("before_source", type=Path)
    p.add_argument("after_binary", type=Path)
    p.add_argument("after_source", type=Path)
    p.add_argument("new_output", type=Path)
    a = p.parse_args()
    before = inspect(a.before_binary, a.before_source)
    after = inspect(a.after_binary, a.after_source)
    shape = lambda rows: {r["name"]: r["fields"] for r in rows}
    assert shape(before["constructors"]) == shape(after["constructors"])
    expected = ["SimpleParameters", "ComplexParameters", "RecordOpen", "Entities", "EntityEquals", "EntityBody"]
    assert [r["name"] for r in after["constructors"] if r["direct_tag"]] == expected
    with a.new_output.open("x") as f:
        json.dump(dict(author="Carter Schonwald", before=before, after=after,
            constructor_shapes_unchanged=True, expected_direct_tags=expected), f, indent=2)
        f.write("\n")
    previous = {r["name"]: r for r in before["constructors"]}
    for row in after["constructors"]:
        old = previous[row["name"]]
        print(row["name"], "ordinal", old["ordinal"], "->", row["ordinal"],
              "pointer tag", old["returned_pointer_tag"], "->", row["returned_pointer_tag"])


if __name__ == "__main__":
    main()
