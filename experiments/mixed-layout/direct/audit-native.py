"""Compare Native parser output from GHC 9.14.2; static sites, not executions."""
from collections import Counter
from pathlib import Path
import hashlib
import json
import re
import subprocess

here = Path(__file__).resolve().parent
root = here.parents[2]


def exactly_one(paths):
    [result] = paths
    return result


def audit(arm, out):
    build = root / ("dist-" + arm)
    src = "input" if arm == "immutable" else "generated/" + arm
    stem = build / "dumps" / here.relative_to(root) / src / "Stepladder/AP214/Events"
    final = stem.with_suffix(".dump-stg-final").read_text()
    cmm = stem.with_suffix(".dump-cmm").read_text()
    obj = exactly_one((build / "build").rglob("Stepladder/AP214/Events.o"))
    reloc = subprocess.check_output(["objdump", "-r", obj], text=True)
    code = reloc.split("RELOCATION RECORDS FOR [.text]:", 1)[1].split("RELOCATION RECORDS FOR [", 1)[0]
    calls = Counter(re.findall(r"\b(sl_\w+|stg_ap_\w+|stg_PAP_\w+)", code))
    expected = Counter() if arm != "incremental" else Counter(
        sl_ticket=915, sl_store_ref=1570, sl_store_word=1160, sl_seal=915)
    assert Counter(re.findall(r"\b(sl_\w+)", code)) == expected
    assert Counter(re.findall(r"\b(sl_\w+)", final)) == expected
    # No inlining assumption: case splitting can duplicate a constructor
    # site and floated constants can remove one. Compare actual codegen.
    stores = Counter(re.findall(r"I64\[Hp[^\]]*\] = (\S+_info);", cmm))
    records = sum(n for k,n in stores.items() if re.fullmatch(r"Layout\.S\d+_con_info", k))
    assert records > 0
    point = exactly_one(s for s in final.split("\n\n")
                        if s.startswith("Stepladder.AP214.Events.decodeCartesianPoint2\n"))
    assert "Layout.S2!" in point and "PrimArray.PrimArray" in point
    terminal=re.findall(r"next_\w+\s+\w+\s+\w+(?:\s+GHC.Internal.Prim.void#)?;", point)
    assert len(terminal)==1, terminal
    assert ("GHC.Internal.Prim.void#" in terminal[0]) == (arm != "immutable")
    assert (point.index("Layout.S2!") < point.index("PrimArray.PrimArray")) == (arm == "incremental")
    # Dispatch inlines arguments1. Recover the actual caller, not merely
    # the generic definition or the first source line in its DWARF span.
    dispatch = (build / "dumps" / here.relative_to(root) / "generated/Stepladder/AP214"
                / "Dispatch.dump-stg-final").read_text()
    branch = exactly_one(s for s in re.findall(
        r"(?ms)^ +Stepladder\.AP214\.IsCartesianPoint ->.*?(?=^ +Stepladder\.AP214\.IsCartesianTransformationOperator ->)",
        dispatch) if "Events.decodeCartesianPoint2" in s)
    assert "AwaitEndArguments!" in branch
    assert re.search(r"\\r \[value_\w+\s+remaining_\w+\s+void_\w+\]", branch)
    (out / (arm + ".point.stg")).write_text(branch + "\n" + point + "\n")
    blocks = re.findall(r"(?ms)^ \S*decodeCartesianPoint2\S*_entry\(\).*?^ \}", cmm)
    assert len(blocks) == 3
    (out / (arm + ".point.cmm")).write_text("\n\n".join(blocks) + "\n")
    apply = "stg_ap_pp_fast" if arm == "immutable" else "stg_ap_ppv_fast"
    assert any("call " + apply + "(" in block for block in blocks)
    sizes = subprocess.check_output(["size", "-A", obj], text=True)
    # Compare unlinked .text, not the paths or DWARF embedded in the .o.
    shared = {}
    for rel in ("Layout", "Slots", "Stepladder/AP214", "Stepladder/AP214/Encode",
                "Stepladder/Internal/EventDecoder", "Stepladder/Model/Stream"):
        file = obj.parents[2] / (rel + ".o")
        data = subprocess.check_output(["objcopy", "-O", "binary", "--only-section=.text",
                                        file, "/dev/stdout"])
        assert data
        shared[rel] = hashlib.sha3_256(data).hexdigest()
    return dict(shared_text_sha3_256=shared,
                point_terminal_handoff=terminal[0],
                text_bytes=int(re.search(r"(?m)^\.text\s+(\d+)", sizes)[1]),
                stg_layout_sites=len(re.findall(r"\bLayout\.S\d+!", final)),
                cmm_layout_header_stores=records,
                cmm_await_atom_stores=stores["Stepladder.Internal.EventDecoder.AwaitAtom_con_info"],
                cmm_hp_bumps=len(re.findall(r"Hp = Hp \+ \d+;", cmm)),
                cmm_local_heap_reps=Counter(re.findall(r"rep: HeapRep (?!static).*?\{ (\w+)", cmm)),
                point_hp_bumps_bytes=[int(n) for n in re.findall(r"Hp = Hp \+ (\d+);", "\n".join(blocks))],
                text_relocations=calls)


if __name__ == "__main__":
    import sys
    out = Path(sys.argv[1])
    out.mkdir()
    result = {a: audit(a, out) for a in ["incremental", "immutable", "saturated"]}
    assert result["incremental"]["shared_text_sha3_256"] == result["immutable"]["shared_text_sha3_256"] == result["saturated"]["shared_text_sha3_256"]
    (out / "static.json").write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))
