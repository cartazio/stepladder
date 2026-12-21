# DATA path versus root coordinates

Author: Carter Schonwald

Actual source: [DATA-Slab.hs](DATA-Slab.hs), [ROOTS-Slab.hs](ROOTS-Slab.hs).
[Side-by-side commit diff](DATA-VS-ROOTS.html). The old side is `ade88da^`, not
the pre-bitset baseline: comparison holds the classifier unchanged.

| Event | DATA + packed scratch | Root coordinates + strict lists |
|---|---|---|
| Read DATA | Open Section grammar frame | Same grammar transition |
| Push argument | Write 8-byte slot into spare arena tail | Allocate 24-byte SlotCons |
| Open production | Write two frame words into arena tail | Allocate 48-byte FrameCons |
| Close assignment | Push completed assignment coordinate into Section's pending arguments | Same close, then publish: pop temporary slot and cons a 24-byte RootCons |
| ENDSEC | Reserve kind-10 object and copy all pending entity refs into it | Retain only parameters/entity count in SectionInfo; no DATA heap object |
| Bookkeeping | 56-byte BuildState when materialized | 80-byte BuildState when materialized |

The new root list is live GHC heap. Its 3,645,173 entity cells alone occupy
87,484,152 bytes. The old retained entity references were 29,161,384 bytes of
untraced packed payload. Temporary SlotCons and FrameCons nodes add allocation
throughout parsing; they are not limited to the root list. Materialized state
records also grew by 24 bytes.

Not every source record update allocates. The compiled publish path at Cmm
lines 28393–28419 allocates only the RootCons and hands fields to the next worker;
its source-level state update is eliminated. Other helpers still materialize
state/result structures. The parent/current non-prof allocation totals are
10,927,186,960 and 13,097,222,560 bytes: **2,170,035,600 additional bytes**.
This is not a claim of a complete old/new per-constructor dynamic census.

The arena itself became 29,161,424 bytes smaller, exactly eight bytes times
(entity count + five wrapper words). More allocation therefore did not come
from enlarging the packed entity payload.

[Late GHC allocation ledger](ghc-late/TABLES.md) identifies the retained helper
construction costs in the current arithmetic descendant: box, atom and close
attribute almost exactly 104 bytes per entry, matching 80-byte BuildState plus
24-byte SlotCons. `ensure`'s 2,147,477,184 bytes exactly match 18 doubling
allocations plus their headers/state records. `tokenEnd` still attributes
16 bytes per call. These are producers of allocation, not just GC consumers.

The late profile is on the arithmetic descendant, not an instrumented re-run of
both sides of ade88da. Native closure-layout witnesses are retained in
`../root-coordinates-strict-stack/closure-layouts.txt` and its full Cmm dump.
