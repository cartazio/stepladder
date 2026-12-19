"""After the GHC 9.14.2 native build, run python3 check_cmm.py in native/."""
from pathlib import Path
import re

shapes = [tuple(map(int, line.split())) for line in Path("../shapes.txt").read_text().splitlines()]
cmm = Path("build/Probe.dump-cmm").read_text()
body = cmm.split("Probe.build_entry() {", 1)[1].split('section ""data"', 1)[0]
reserve = 8 * (2 + max(w+h for w,h in shapes))
assert body.count("Hp > HpLim") == 1
assert body.count("Hp = Hp + %d;" % reserve) == 1
assert body.count("_con_info;") == len(shapes)
dispatch = dict(re.findall(r'case (\d+) : goto (\w+);', body))
for i, (w,h) in enumerate(shapes):
    con = "Probe.S%dH%d" % (w,h)
    entry = cmm.split(con + "_con_entry() {", 1)[1].split("}]", 1)[0]
    meta = re.search(r'HeapRep (\d+) ptrs(?: (\d+) nonptrs)? \{\s*Con \{tag: (\d+)', entry)
    assert meta and (int(meta[1]), int(meta[2] or 0), int(meta[3])) == (h+1,w,0), con
    assert "R1 = R1 + 1;" in entry, con
    block = body.split(dispatch[str(i)] + ": // global", 1)[1].split("call (P64[Sp])", 1)[0]
    fields = [("I64",con + "_con_info"), ("P64","R3")] + h*[("P64","R4")] + w*[("I64","R5")]
    stores = re.findall(r'([IP]64)\[Hp(?: - (\d+))?\] = (\S+);', block)
    assert [(kind,int(off or 0),val) for kind,off,val in stores] == [
        (kind,reserve - 8*(j+1),val) for j,(kind,val) in enumerate(fields)
    ], con
    assert "= Hp - %d;" % (reserve-9) in block, con
    refund = re.findall(r'Hp = Hp - (\d+);', block)
    assert sum(map(int,refund)) == reserve - len(fields)*8, con
print("PASS: %d shapes; single %d-byte heap check; exact net sizes, stores, layouts, and tags" % (len(shapes),reserve))
