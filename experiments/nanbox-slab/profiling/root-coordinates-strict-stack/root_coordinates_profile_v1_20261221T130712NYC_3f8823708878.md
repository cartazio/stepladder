# Root coordinates + strict parsing stack: full Voron profile

Author: Carter Schonwald

## Implemented scope

- One growable unpinned arena; only its completed prefix is copied on growth.
- Ordinary strict `Slots` and `Frames` lists replace packed rear scratch.
- Distinguished strict `Roots` list of completed object word coordinates.
- Completed assignment references leave the parsing stack immediately.
- No kind-9 exchange or kind-10 DATA objects are allocated.
- Existing assignment representation, numeric conversion, bitset classifier,
  mmap input, public load/render function signatures and writer entry points remain.
- Minimal section-envelope metadata (parameters + entity counts) lets the existing
  writer traverse the shared roots. It does not contain another entity-ref list.

`rootSlot` for a loaded file now denotes its HEADER aggregate; roots and section
counts replace the former exchange tree. The `Slab` record gains `rootCoordinates`
and `fileSections`. This is the storage change, not a new serialization API.
Root coordinates are newest-first. Pending arguments are filled into descending
positional slots directly, without reversing a list.

## Build and execution

GHC 9.14.2, Cabal 3.16.1.0. The actual build command is in
[provenance.json](provenance.json); `-O2 -g2`, no `-prof`, `--disable-tests`.
[build.log](build.log) records the successful build. Core/STG lint diagnostic
compilation also passed ([dumps.log](dumps.log)). Warnings are unused private
record selectors, retained to name the strict fields.

Input: **241,522,213 bytes; 3,645,173 entities**, full Voron.
Four timing/stat runs plus CPU-clock, IBS Op, IBS Fetch and cache-stat captures:
**all eight exited 0**. No tests. The writer compiled but was not exercised.
The frozen executable was copied before the diagnostic compile.

No old control was rerun. Comparisons below reuse
[existing-measurements.json](existing-measurements.json), with source hashes.
They are cross-session comparisons, not freshly interleaved paired timings.

## Measured result

| Metric | Existing pre-bitset arena | Existing immediate bitset | This cleanup |
|---|---:|---:|---:|
| Load seconds | 2.677910 | 2.877798 | 3.351771 |
| Allocated GB | 10.554 | 10.927 | 13.097 |
| GC copied MB | 0.764 | 0.788 | 312.490 |
| Load GC milliseconds | 4.988 | 5.225 | 153.659 |
| Arena MB | 639.858 | 639.858 | 610.697 |
| Instructions, billions | 38.088 | 43.775 | 46.428 |
| Branches, billions | 9.322 | 8.525 | 8.444 |
| Branch misses, millions | 12.715 | 20.557 | 12.615 |

New timing range: **3.294490–3.389488 seconds**; median **3.351771 seconds**.
That is **+16.47%** versus the immediate bitset measurement and **+25.16%**
versus the existing pre-bitset arena measurement. The earlier four-array streaming
measurement was 3.070652 s: this cleanup is +9.16% relative to that measurement.
That historical streaming result is not mislabeled as the project's original
parser baseline.

This is a measured regression, not a performance win. The bitset classifier was
left unchanged to keep this run about storage. No extra optimization was folded in.

The arena shrank by **29,161,424 bytes**, exactly `8 × (3,645,173 + 5)`:
the removed per-entity DATA references plus the DATA/exchange wrapper words.
Post-GC live bytes are **698,222,640**, including the arena and retained roots;
this is not an arena-only memory claim. Major faults and CPU migrations were zero.

## What the allocation/GC evidence establishes

[Cmm closure layouts](closure-layouts.txt) show:

| Closure | Bytes |
|---|---:|
| `RootCons` | 24 |
| `SlotCons` | 24 |
| `FrameCons` | 48 |
| `BuildState` | 80 |

The previous six-field `BuildState` was 56 bytes. The root list is live GHC heap
rather than offsets packed into the removed DATA object; the entity roots alone
require 87,484,152 bytes at this layout. The temporary slot/frame nodes also
allocate. Load-phase copying is 312.490 MB and GC time is 153.659 ms, versus
0.788 MB and 5.225 ms before. There is no fresh ticky census apportioning the
entire allocation delta among these constructors; static sites are not dynamic
allocation counts.

## Hot functions and instructions

These are **sampled self times** from the separate CPU-clock capture
(3.529589 sampled CPU seconds), grouped by DWARF source lines. They are not
inclusive call durations or timings scaled to the median wall-clock run.

| Source operation | Sampled self milliseconds |
|---|---:|
| `Slab.byteMember` | 472.417 |
| `Slab.tokenEnd` | 322.969 |
| `Slab.walk.scalar` | 234.704 |
| `Decimal.decodeReal` | 211.635 |
| `Slab.skip` | 168.506 |
| `Slab.following` | 164.493 |
| `libc.so.6:__memmove_avx_unaligned_erms` | 154.463 |
| `step-slab:evacuate1` | 101.304 |
| `[kernel.kallsyms]:do_user_addr_fault` | 96.289 |
| `Slab.atom` | 95.286 |
| `Slab.close` | 84.253 |
| `Label.decimalLabel#` | 82.247 |

`Slab.hs` totals 2.179 sampled seconds, `Decimal.hs` 0.265, `Label.hs` 0.082,
`StructuralIndex.hs` 0.079; kernel samples total 0.309 seconds.
Full tables: [functions.csv](functions.csv), [modules.csv](modules.csv).
Some GHC symbol ranges misleadingly name loader PCs `renderRecord`; source-line
attribution avoids claiming the unexecuted writer is hot. These are native DWARF
captures, not a claim of complete Haskell/STG call stacks.

IBS Op samples place `0x41c186` at the token-loop heap-limit comparison (88 samples)
and `0x41c1ae` at the input-byte load (87 samples). The loop's 16-byte heap-pointer
advance is rewound at `0x41c1d2` on its ordinary byte path; do not count it as
16 bytes allocated per byte. Other hot PCs are bitset shifts/table operations.
These sample counts are not exact instruction execution counts.
See [hot-instructions.json](hot-instructions.json),
[hot-token-loop.asm](hot-token-loop.asm), [hot-bitset-loop.asm](hot-bitset-loop.asm).

## Reproduction and artifacts

- [run.py](run.py): four new-implementation timings and four profile modes.
  Run from this branch after building; its output directory must be new.
- [analyze.py](analyze.py): comparison and source-attribution tables.
- [perf-phase.sh](perf-phase.sh): exact wrapper snapshot. Loader-only CPU 2;
  phase gate excludes final accounting GC. CPU clock 997 Hz, DWARF 32768 bytes;
  IBS Op `cnt_ctl=1`, period 4194304; IBS Fetch `rand_en=1`, period 262144.
  The existing IBS sampling configuration is reused, not replaced by prime periods.
- [plan.json](plan.json), [commands.jsonl](commands.jsonl),
  [provenance.json](provenance.json): identities, flags, commands, raw-file hashes.
- `Slab.dump-stg-final.gz`, `Slab.dump-cmm.gz`: compiler evidence.
- Raw `.data` captures and the frozen executable remain in
  `dist-root-stack-profile-work/` and are included in the external ZIP deliverable,
  not committed as large Git binaries.

No unrelated source changes, test work, writer redesign, or baseline reruns.
