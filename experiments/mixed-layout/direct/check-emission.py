"""Check that the actual typed event decoder contains all generated stores."""
from collections import Counter
from pathlib import Path
import json
import re
import subprocess
import sys

here = Path(__file__).resolve().parent
[variant] = [v for v in ('native', 'bytes', 'small', 'cmm')
             if (here.parent / v / 'Probe.hs').is_file()]
objects, generated = map(Path, sys.argv[1:])
obj = objects / 'Stepladder/AP214/Events.o'
relocations = subprocess.check_output(['objdump', '-r', obj], text=True)
text = relocations.split('RELOCATION RECORDS FOR [.text]:', 1)[1].split(
    'RELOCATION RECORDS FOR [', 1)[0]
counts = Counter(re.findall(r'\b(sl_\w+)', text))
prefix = {'native': 'sl_ticket', 'bytes': 'sl_shape_',
          'small': 'sl_shape_', 'cmm': 'sl_fresh_'}[variant]
starts = sum(n for symbol, n in counts.items() if symbol.startswith(prefix))
actual = (starts, counts['sl_seal'], counts['sl_store_ref'], counts['sl_store_word'])
assert actual == (915, 915, 1570, 1160), actual
events = (generated / 'incremental/Stepladder/AP214/Events.hs').read_text()
assert not re.search(r'pure \(Domain\.', events[events.index('decodeAbsFunctionFields ='):])
assert events.count('Q.prim (') == 179
assert events.count('Q.small (') == 98
print(json.dumps(dict(variant=variant, starts=starts, seals=counts['sl_seal'],
                      refs=counts['sl_store_ref'], words=counts['sl_store_word'],
                      prim=179, small=98)))
