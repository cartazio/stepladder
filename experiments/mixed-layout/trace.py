"""Extract an ordered layout trace for simple #id=NAME( records in the Voron AP214 file.
This is not a Part 21 parser. Report complex records and unknown names, never guess their shape.
"""
from pathlib import Path
import collections, hashlib, json, re, sys
path, dst = map(Path,sys.argv[1:])
table = {entity.encode():int(i) for schema,entity,i in
         (s.split() for s in Path("entities.txt").read_text().splitlines()) if schema=="ap214e3"}
record = re.compile(rb'^[ \t]*#[0-9]+\s*=\s*([A-Za-z_][A-Za-z_0-9]*)?\s*\(')
trace=bytearray()
other=collections.Counter()
digest=hashlib.sha3_256()
with path.open('rb') as src:
    for line in src:
        digest.update(line)
        m=record.match(line)
        if not m: continue
        name=(m[1] or b'<complex>').upper()
        if name in table: trace.append(table[name])
        else: other[name.decode()]+=1
assert trace and max(trace)<79
with dst.open('xb') as f: f.write(trace)
print(json.dumps(dict(source=path.name,source_sha3=digest.hexdigest(),mapped=len(trace),
  trace_sha3=hashlib.sha3_256(trace).hexdigest(),counts=dict(collections.Counter(trace)),skipped=other)))
