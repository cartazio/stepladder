# Klanker hygiene — authorized design choices

Author: Carter Schonwald

## Authority

This is the set of authorized design choices and working directions from Carter.
It is not a catalogue of assistant proposals or a description of whatever the
current code happens to implement. Implementation does not establish approval.
Do not silently extend this set. Show new core types and material representation
choices for Carter's review before implementing them.

## Current science tip — 2026-12-21

Carter explicitly requested the standalone C slab producer, a separate
`malloc`-per-completed-object side variant, full-Voron `-O2 -g2` profiles and
flame charts, and plain shell timings. No tests or unrelated loader changes.

- `main` in `/home/carter/local_dev/stepladder` and
  `experiment/nanbox-c-populate-write` in this worktree track the same science tip.
  Carter requested advancing both, not leaving current work only in a worktree.
- The C producer builds the same untyped syntax objects as Haskell, not a
  schema-validated semantic CAD model. The scanner only counts sizes.
- The C slab variant preserves the packed arena format, word-relative refs,
  packed rear parsing stack, 3× input reservation, and exact-size final copy.
- The authorized malloc side experiment instead allocates completed objects
  separately. It is not a replacement for the slab representation.
- Carter requested removing peak-occupancy bookkeeping from the C producer
  hot loop and measuring full-Voron before/after, without other parser or
  allocation-policy changes. The counting scanner retains its sizing tallies.
- Open sampled profiles in the actual local Speedscope viewer, preloaded via
  its CLI, not a static SVG or a homemade hover-only canvas. Installation:
  `/home/carter/.local/share/speedscope`; the CLI is
  `node /home/carter/.local/share/speedscope/node_modules/speedscope/bin/cli.mjs PROFILE`.
- Page-fault analysis distinguishes observed fault-chain CPU samples from
  other kernel CPU time. No madvise/prefault policy is mixed into the no-peak
  comparison; any such experiment must include setup time in its total.
- Carter subsequently requested separate arena-only and final-copy-only
  `MADV_POPULATE_WRITE` experiments, advice time included, plus actual huge-page
  backing inspection. Those are separate compile-time Makefile targets; the
  ordinary slab target still enables neither. No THP/system policy was changed.
- Actual backing is inspected with `c/inspect-mappings.py` in separate GDB
  full-file runs (ASLR enabled), not during the performance runs. `smaps` VMA
  counters are retained with the profiling result; configuration alone is not
  treated as proof of actual huge-page backing.
- The current interactive profile bundle is in this repository at
  `experiments/nanbox-slab/c/profiles/current.speedscope.json`.
- Preserve `experiment/nanbox-data-packed-table-arena-3x` as the Haskell control.
- Retain source and compact measurements in Git. Keep requested flame charts,
  not temporary binaries, slab dumps, build directories or raw captures.

Current C files (relative to either checkout):

| Purpose | File |
|---|---|
| Standalone counting scanner | `experiments/nanbox-slab/c/scan.c` |
| Shared C parser, compile-time slab/malloc allocation | `experiments/nanbox-slab/c/produce.c` |
| Build both producers and both scanner classifiers | `experiments/nanbox-slab/c/Makefile` |
| Full-file timing/counter/sampling runner | `experiments/nanbox-slab/c/profile.py` |
| Symbolization, additive CPU tables, flame graphs, Speedscope | `experiments/nanbox-slab/c/report.py` |
| Actual arena/final-allocation VMA backing, separate diagnostic | `experiments/nanbox-slab/c/inspect-mappings.py` |

Build: `make -f experiments/nanbox-slab/c/Makefile OUT=/tmp/stepladder-c`.
The additional targets are `step-produce-c-populate-arena` and
`step-produce-c-populate-copy`. Run those or `step-produce-c-slab` /
`step-produce-c-malloc` with
`--load-only INPUT`; scanner targets use `--scan-only INPUT`.
Producer `--dump PATH` is an untimed full-output diagnostic, not part of the
performance workload. Malloc teardown is outside the load gate but included
in shell elapsed time. Report these separately.

The sections below preserve earlier directions and Haskell build flows;
older capacity/stack descriptions are not the current C experiment policy.

## Authorized design choices

- **One arena** holds completed packed values/entities.
- **DATA and exchange objects are restored in the arena.** The exchange root
  reaches HEADER and DATA sections, whose slots reach completed assignments.
  This supersedes the earlier root-coordinate list / SectionInfo replacement.
  Authorization: Carter explicitly retracted the DATA objection on 2026-12-21.
- **An ordinary strict data stack** holds parsing state for open syntax.
  Compare it against the former packed rear stack; neither is declared faster
  without a matched measurement. Carter explicitly requested this comparison.
- **Monad STE**, rather than an Either-based internal pipeline.

## Authorized work and measurement

- Remove unauthorized design choices from the implementation.
- Evaluate ordinary versus unboxed handoffs and lexer changes separately.
- Preserve the original DATA/packed-stack baseline and compare matched stacks.
- The arena initial capacity is currently 4096 bytes; Carter proposed half the
  input size. Do not silently mix a capacity change into the other comparisons.
- Build and profile the actual full Voron loader, before/after and against the
  original baseline: **`-O2 -g2`, no `-prof`**.
- **No tests.** Profiling is the requested evaluation; no testing side quests.
- Version-track the work and profiling evidence; keep experimental controls
  separate.

## Reading and collaboration hygiene

- Be strategic in reads: orientation, current Git state, then the precise diff,
  definitions, or evidence needed for the next action.
- Do not restart with a whole-history, whole-repository, or whole-log reread.
- Keep provenance explicit: Carter's authorization is not an assistant's
  inference, a prior implementation, or a subagent's recommendation.
- Do not make Carter repeat established choices. Do not quietly introduce
  replacement architecture when removing an unauthorized choice.
- Report actual changes and measurements; do not claim work that was not done.

## Files: read by purpose, not wholesale

Worktree: `measure/layout-native-state-order`, relative to the workspace.
All paths below are relative to that worktree. This map describes build wiring,
not approval of every representation currently implemented in those files.

| Purpose | File / target |
|---|---|
| Cabal component definitions | `stepladder.cabal`: `lib:syntax-slab`, `exe:step-slab` |
| Project configuration | `cabal.project`, `cabal.project.local` |
| Parser, arena allocation, file writer | `experiments/nanbox-slab/Stepladder/Syntax/Slab.hs` |
| Slot/header bit encoding | `experiments/nanbox-slab/Stepladder/Syntax/Slot.hs` |
| Loader entry, timing, RTS accounting | `experiments/nanbox-slab/app/Main.hs` |
| Quoted-token/comment scanner helpers | `experiments/mixed-layout/direct/structure/StructuralIndex.hs` |
| Numeric conversion | `src/Stepladder/Numeric.hs`, `src/Stepladder/Internal/{Decimal,Label}.hs`, `src/Stepladder/Internal/Ryu/{Arithmetic,Double}.hs` |
| mmap input | `experiments/mixed-layout/direct/MappedFile.hs`, `mapped-file.c` in the same directory |
| Profiling phase gate | `experiments/mixed-layout/direct/gate.c` |
| perf invocation / loader-only affinity | `experiments/mixed-layout/direct/perf-phase.sh` |
| Balanced comparison runner | `experiments/nanbox-slab/profiling/tools/compare.py` |

`syntax-slab` compiles the slab and helper modules directly; `step-slab` links that
library plus the mmap/gate sources. This target has no generated-schema build
step. Do not rebuild unrelated generated entity modules for this experiment.
The recorded build plan uses **GHC 9.14.2 / Cabal 3.16.1.0**.
`cabal.project` currently says `tests: True`; disable tests explicitly below.
The local project file pins a `ralist` source revision; do not casually edit it.

## Build and run flows — fish shell

Run from the worktree. These are instructions, not claims of new executions.

### Build only the actual loader

```fish
set build dist-slab-bitset
cabal build exe:step-slab --builddir=$build -O2 \
    --enable-debug-info=2 --disable-profiling \
    --disable-library-profiling --disable-tests -v2 \
    > $build.build.log 2>&1
set exe (cabal list-bin exe:step-slab --builddir=$build -O2 \
    --enable-debug-info=2 --disable-profiling \
    --disable-library-profiling --disable-tests)
set input /home/carter/Downloads/stepladder-monsters/Voron_2.4r2_Assembly.step
```

`lib:syntax-slab` is built as the executable's dependency. Do not run `cabal test`
or a broad `cabal build all`. Use separate build directories and frozen executable
copies for distinct controls; rebuilding a shared executable is not a comparison.

### Full-file load timing / RTS counters

```fish
env -u GHCRTS "$exe" --load-only "$input" +RTS -T -s
```

The driver gates mmap + parsing + result publication. It disables perf before
its final accounting GC. `load_seconds` excludes that final GC; the full-process
RTS stderr includes it. Load-phase counters and post-GC residency are separately
printed. The writer is not exercised by `--load-only`.

### Replay the existing frozen before/bitset comparison

```fish
set run dist-profile-(date +%Y%m%dT%H%M%S)
env -u GHCRTS PERF=(pwd)/../usr/bin/perf LD_LIBRARY_PATH=(pwd)/../usr/lib64 \
    python3 experiments/nanbox-slab/profiling/tools/compare.py \
    "$run" "$input" \
    before=dist-bitset-profile-work/before/step-slab \
    bitset=dist-bitset-profile-work/bitset/step-slab
```

The output directory must not exist. For a new experiment, substitute its frozen
executables; those two paths replay the existing bitset comparison, not a future
root/stack correction. Add the original baseline as a separate named arm when
running the requested baseline comparison; `before` is not automatically it.

The runner records input/binary SHA3 hashes, an OS-random seed, balanced shuffled
arm order, commands, and exit codes. It runs `stat`, `cpu-time`, `ibs-op`,
`ibs-fetch`, and `cache-stat`. Only the loader is pinned (default CPU 2), not perf.
Two arms yield four balanced timing blocks. Sampling captures follow separately;
the shuffled timing order is not itself hardware sampling randomization.

Current wrapper configuration, inspect there if changing it:
- `stat`: grouped cycles/instructions/branches/branch misses, plus faults,
  task-clock, context switches and migrations.
- `cpu-time`: CPU clock 997 Hz, DWARF stack dump 32768 bytes, 64 MiB buffer.
- `ibs-op`: `ibs_op/cnt_ctl=1/`, period 4194304.
- `ibs-fetch`: `ibs_fetch/rand_en=1/`, period 262144.
- `cache-stat`: L1 data-load events plus generic cache references/misses.
- FIFO acknowledgement gates collection; wrapper timeout is 240 seconds.

Do not call generic cache misses “L3 misses” without checking their mapping.
Do not label native DWARF callchains complete Haskell stack capture without
checking what was actually captured.

### Inspect generated STG/Core/Cmm

Use the exact library GHC command from the verbose build log, retaining its
package databases and flags. Replay it with `-fforce-recomp -ddump-to-file
-ddump-stg-final -ddump-simpl -ddump-cmm -dcore-lint -dstg-lint`.
Freeze the normal benchmark executable before this separate diagnostic compile.

The existing command is recorded in
`dist-bitset-profile-work/bitset-ghc-command.json`; it is tied to that build plan,
not a timeless command to replay after dependencies or build paths change.

## Evidence locations

- Build plan: `dist-slab-bitset/cache/plan.json`.
- Recorded build and dump logs: `dist-bitset-profile-work/{build,dumps}.log`.
- Frozen binaries, source and compiler dumps:
  `dist-bitset-profile-work/{before,bitset}/`.
- Existing comparison: `dist-bitset-profile-work/comparison/` (`plan.json`,
  `commands.jsonl`, `results.json`, raw runs).
- Profiles/visuals: `dist-bitset-profile-work/render/`.
- Instruction/compiler analysis: `dist-bitset-profile-work/analysis/`.
- Pending bitset evidence packaging:
  `experiments/nanbox-slab/profiling/bitset-classifier/`.
- Earlier tracked comparisons:
  `experiments/nanbox-slab/profiling/single-arena/`.

Check Git status to distinguish committed evidence from pending packaging.
The comparison runner creates raw captures and its plan/command log; do not
assume it also generates all derived tables or flame graphs.
