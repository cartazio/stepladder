# Direct STE and one-arena slab: full Voron evidence

Author: Carter Schonwald

## Versioned changes

- `597bcad`: streaming/doubling four-array control and its earlier profiling.
- `ef3463b`: direct STE lexer/integer helpers; representation unchanged.
- `6a6a3ad`: one arena, inline atoms, interleaved rear stack; six bookkeeping fields.

This loads the complete 241,522,213-byte Voron file into packed syntax, not a
schema-validated/resolved CAD model. Six balanced randomized blocks contain
all three variants, with all six order permutations used once. OS seed
`10710759864526968982`, Python `random.Random(seed).shuffle`; exact input/binary
hashes, order, flags and commands are in [plan](comparison/plan.json) and
[commands](comparison/commands.jsonl). No tests, reduced-input probes or save
runs. All 30 workload invocations exited zero: 18 stat runs plus four capture
modes for each arm. Every run reported 3,645,173 entities. Equal counts do not
establish semantic roundtrip correctness.

## Measured comparison

| Metric | Before | Direct STE | STE + one arena |
|---|---:|---:|---:|
| Median load (s) | 3.070652 | 2.929019 | 2.687561 |
| Allocated (GB) | 15.652885 | 15.147951 | 10.554426 |
| GC copied (MB) | 1.136512 | 1.090464 | 0.763608 |
| GC phase elapsed (ms) | 7.481111 | 7.055906 | 4.972118 |
| Instructions (billions) | 40.852868 | 40.526233 | 38.087588 |
| Branches (billions) | 9.084729 | 9.034795 | 9.321789 |
| Branch misses (millions) | 14.798297 | 13.230517 | 13.298360 |
| Minor faults | 299763.000000 | 298167.500000 | 135115.000000 |

Combined elapsed reduction: **12.48%** (ratio of medians **1.14254x**).
Allocation reduction: **32.57%**. Direct STE alone reduces median elapsed by
4.61%; the one-arena change reduces it another 8.24% relative to direct STE.
The single-arena representation is 639,858,192 bytes including inline atoms;
the earlier representations total 738,056,506 bytes across words and byte pool.
The measured allocation improvement is not merely this retained-size change.

Raw per-run values and min/median/max: [JSON](comparison/results.json),
[CSV](comparison/results.csv). Branches increased in the one-arena arm even
though instructions and elapsed time fell. No claim that it is branchless.
Zero major faults and zero loader CPU migrations in every stat run.

## What the compiler actually does

Before and direct-STE helper workers accept a boxed `BuildState` but return
its ten components unboxed. The scalar worker already has those ten fields;
it reconstructs an 88-byte record before `following`, unpacks the returned
fields, then reconstructs another record for `push`/`box`. This is a surviving
helper input ABI, not a boxed StateT return pair.

With one arena the state has six fields, stored in 56 bytes: one mutable-array
reference and five machine integers. `following` now takes raw fields.
`ensure` still takes AND returns a boxed record, including the no-growth path.
The no-growth branch returns its existing input, but callers had to allocate
that input first. Thus this change reduces, not eliminates, state allocation.

| Static final-STG constructor sites | Before | STE | One arena |
|---|---:|---:|---:|
| Whole Slab module | 67 | 66 | 51 |
| Scalar worker | 12 | 12 | 11 |
| After worker | 15 | 15 | 8 |

Static site counts are not dynamic allocation counts. The prior ticky run's
8.502 GB / 96,609,130 state records belongs to the before arm; it must not be
relabelled as a dynamic count for the new arm. This comparison used normal,
non-ticky binaries and RTS allocation counters.

Exact line-numbered evidence:
[before](analysis/before-worker-extracts.txt),
[direct STE](analysis/after-worker-extracts.txt),
[one arena](analysis/arena-worker-extracts.txt).
Full final STG, Core and Cmm dumps are losslessly gzip-compressed in
`before/`, `after/` and `arena/`; recorded GHC commands are beside this report.
The first Cabal dump-options invocation did not emit dumps, so the exact
logged Cabal library commands were replayed with force/dump/lint flags.
Those compiler invocations completed successfully with Core and STG lint.

## Actual one-arena layout and fold

```text
low address                                           high address
[ completed objects and inline atom bytes -> | free | <- slots / frames ]
```

Invariant: `wordFrontier + stackDepth <= capacityWords`. All objects are word
aligned. Stack locations are depths from the end; growth copies the live
prefix and suffix without changing slab refs or stack depths. A frame stores
its tag and the previous frame depth. The close operation reserves a complete
object, strictly folds its pending slots in source order into that object,
then pops the frame/slots and pushes the completed reference. No new list or
traversal result is constructed. See [source snapshot](arena/Slab.hs).

Atom kinds 2/3/4/7 store raw bytes inline: the header count is bytes, with
zero alignment padding. Other kinds count payload words. This runtime layout
is not covered by the earlier abstract occupancy proof. The renderer was
updated and compiled, but not executed here; it copies exact atom ranges for
Builder output, not whole suffixes. The loader has no scratch-directory
source dependency and no additional persistent byte pool.

## Instrument configuration

Normal compilation: **GHC 9.14.2, -O2 -g2, no -prof**. Exact compiler/link
arguments are in the build logs; [provenance](provenance.json) records the flag
audit. Each frozen ELF has `.debug_info`/`.debug_line`; section listings are
retained. The final committed-source Cabal build also succeeded.

The existing [perf phase runner](../../../mixed-layout/direct/perf-phase.sh)
starts counters disabled, then uses acknowledged FIFO enable/disable around
mmap through final slab publication. The final accounting GC is outside the
phase. Only the loader is pinned to CPU 2; the recorder is not pinned.
Governor, SMT sibling and tool versions are in [environment](environment.json).

- Time/counter comparison: grouped user cycles/instructions/branches/misses,
  plus faults, task clock, context switches and migrations. No multiplexing
  loss was reported by these measurements.
- CPU time: `cpu-clock -F 997`, DWARF stack request 32768 bytes, monotonic
  timestamps. Function times are period-weighted sampled CPU estimates, not
  direct function timers or inclusive Haskell costs.
- IBS Op: `ibs_op/cnt_ctl=1/ -c 4194304`; hardware low-counter randomization.
- IBS Fetch: `ibs_fetch/rand_en=1/ -c 262144`; hardware randomization enabled.
- Cache capture: grouped user L1-load/miss and generic cache-reference/miss
  events; no unverified relabelling of generic cache events as L3.

[Sampling/config reference](https://man7.org/linux/man-pages/man1/perf-record.1.html),
[counter/gating reference](https://man7.org/linux/man-pages/man1/perf-stat.1.html),
[GHC debug info](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html).

## Profiles and reproducibility

The [source-resolved profile tables](render/CURRENT-PROFILE.md),
[current flame graph](render/arena/source-flame.svg), and
[precise instruction evidence](render/arena/precise-hot-instructions.json)
are in `render/`; their report distinguishes native captured segments
from Haskell logical stacks. GHC's apparent enclosing symbol labels are not
assumed to identify source operations. Raw source labels are retained alongside
any verified address corrections.

The workload orchestrator is [compare.py](../tools/compare.py). Run it with a
new output directory, the full input, and named frozen binaries; set `PERF`
and its `LD_LIBRARY_PATH` as recorded in the plan. New runs sample new OS seeds;
replay of this order uses the recorded seed/permutations unchanged. Analysis
sources are retained with the report. Raw perf recordings and frozen binaries
remain at the paths in provenance.json, with SHA3-256 hashes; the compact
Git evidence does not contain the large raw recordings.

Large derived perf-script exports and IBS symbol tables are retained as lossless gzip files. The analysis script emits their uncompressed forms.
