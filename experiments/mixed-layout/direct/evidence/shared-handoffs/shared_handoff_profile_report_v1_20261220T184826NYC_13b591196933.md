# Full Voron: shared handoffs, profiling layers, and closure residency

Author: Carter Schonwald

Implementation commit: `c3b1e78e16a2b1b571bc6a4676d410127e22a7ad` on `experiment/native-shared-handoffs`.
Parent control: `4a10ec66c730a17e4e5f6abda4f9c1fea976b3c2`.

## Measurements, not surrogate benchmarks

Full semantic AP214 load: **3,645,173 entities**, 241,522,213-byte `Voron_2.4r2_Assembly.step`.
Input SHA3-256: `ac7c5547b6d7c3a2a5a1171c1513768360d21d7899cb100c1949b0050cefedf3`.
All six arms passed canonical write, reread, and byte-equal rewrite. Canonical output SHA3-256:
`ce8b87af6574a09de208a9fa7765ccb5a3ca6fdb60b8178837609e5fd5eca031`.

The comparisons below measure the full strict-file **load**, not save time. Save/reread is a semantic verification outside the timed load. Normal binaries, warm page cache, no custom GC settings; `+RTS -T -s`. No claim of an isolated host.

| Arm | Median load seconds (12 runs) | Allocated bytes | Copied bytes | Post-accounting-GC live bytes |
|---|---:|---:|---:|---:|
| original | 5.876928 | 14,289,342,896 | 2,426,439,440 | 720,901,288 |
| stock | 5.929146 | 14,289,342,896 | 2,426,439,440 | 720,901,288 |
| incremental | 5.475453 | 14,057,901,472 | 1,592,696,040 | 662,730,128 |
| immutable | 5.452465 | 14,307,902,184 | 1,593,252,720 | 662,730,128 |
| saturated | 5.476864 | 14,173,164,864 | 1,592,839,368 | 662,730,128 |
| shared | 5.236496 | 13,410,057,024 | 1,591,168,464 | 662,730,128 |

Against **original**: wall-time ratio of medians -10.897%; paired-block median -10.956%, 12 / 12 faster (range -16.471% to -2.227%). Instructions -10.394%, cycles -10.251%, branches -9.352%, branch misses -21.131%.

Against **saturated**: wall-time ratio of medians -4.389%; paired-block median -2.864%, 9 / 12 faster (range -29.028% to +5.557%). Instructions -4.036%, cycles -5.789%, branches -3.779%, branch misses -1.127%.

The latest shared-handoff change leaves the Native representation unchanged. Its median GC elapsed time is 0.800459 s versus 0.792011 s before, and final live bytes are identical. The latest speedup is **mutator work and transient allocation**, not a new retention improvement. The original-to-Native representation change already reduced final live data and copying.

### What the representations actually are

- **original**: original measured binary with generated entity ADTs and outer `Simple` tagging.
- **stock**: cabalized original-source control; same allocation/copy/live counts as original, not the new representation.
- **incremental**: Native physical shapes, initialized through the state-token path and filled as fields arrive.
- **immutable**: same Native shapes, ordinary immutable constructor application after decoding fields.
- **saturated**: same immutable shapes, terminal state-token handoff saturated.
- **shared**: same immutable shapes and terminal handoff, with the common parser/dispatch handoffs saturated too.

Native simple entities use 79 generated single-constructor physical shapes: one object containing the singleton tag reference, heap slots and unpacked words. Entity newtypes/patterns present the typed interface. The shapes are separate single-constructor types, not one 79-way sum. `Layout`, domain representation, `Slots`, Cmm, and saturated generated entity decoders were not changed by the latest patch. The complex/component route remains distinct; this is not a claim that every schema object has become a simple Native record.

## PAPs: exact allocation decomposition

Separate full-load ticky runs; these are not timing runs. GHC's allocation-counter units were checked in the versioned [Ticky generator source](https://raw.githubusercontent.com/ghc/ghc/ghc-9.14.2-release/compiler/GHC/StgToCmm/Ticky.hs).

| Counter | Saturated | Shared | Reduction |
|---|---:|---:|---:|
| PAP allocations | 16,807,378 | 760,612 | 16,046,766 |
| PAP allocated bytes | 618,248,096 | 30,192,040 | 588,056,056 |
| PAP entries (whole process) | 16,236,535 | 759,057 | 15,477,478 |

**77.060675% of the 763,107,840-byte saving is PAP allocation.** The complete class delta balances exactly:

```text
  588,056,056  fewer PAP bytes
+ 137,182,256  fewer FUN bytes
+  67,249,824  fewer THUNK bytes
-  29,380,296  extra CONSTRUCTOR bytes
= 763,107,840  net bytes saved
```

PAP allocation count fell 95.4745%; this is **not PAP-free**.
Independent execution-breakpoint counting on the normal shared binary gives **759,024 load-phase `stg_PAP_apply` entries**. The ticky whole-process count includes 33 additional entries outside that phase. The preceding saturated normal-build count was 16,236,502 in the previous diagnostic, also 33 below its new whole-process ticky count; that preceding breakpoint run was not repeated here.

### Exact per-target census: explicitly unfinished

The collector is built but runtime validation and target totals are pending. BPF program load previously returned EPERM; `kernel.unprivileged_bpf_disabled=2`, with no file capabilities on the helper. Do not treat a standalone test-program exit as validation of its BPF probes.

The proposed census attaches child-only uprobes at the entry, after the target info pointer has been loaded, and at the phase gate. Per-CPU maps count every hit; no periodic sampling or sample-output ring is used. Before accepting results: known-count self-test, zero map failures, sum target counts equals entry count, then compare against independent normal-build totals. The source checks the actual `stg_PAP_apply` disassembly and ELF virtual-to-file offset conversion.

User-side fish command already requested, not executed by the agent:

```fish
set pap /home/carter/Documents/Codex/2026-12-18/lets-eval-perf-engineering-tricks-in/measure/layout-native-shared/dist-pap-exact/pap-exact
sudo setcap cap_bpf,cap_perfmon=ep $pap
getcap $pap
```

No perf sysctl change is needed for the already working IBS runs. [Capabilities documentation](https://man7.org/linux/man-pages/man7/capabilities.7.html), [BPF sysctl documentation](https://docs.kernel.org/admin-guide/sysctl/kernel.html#unprivileged-bpf-disabled).

## Residency by closure tag over time

![Full Voron closure residency](closure_residency_over_time_v1_20261220T184147NYC_8e4e600af633.png)

Unchanged normal binaries, separate diagnostic runs:

```text
taskset -c 2 LOADER --load-only INPUT +RTS -T -hT -i0.05 -poPREFIX
```

`-hT` reports constructor descriptions for constructors and closure kinds for other closures; it does not require a `-prof` rebuild. These semantics are in the [GHC 9.14.2 profiler](https://raw.githubusercontent.com/ghc/ghc/ghc-9.14.2-release/rts/ProfHeap.c) and [profiling options](https://raw.githubusercontent.com/ghc/ghc/ghc-9.14.2-release/docs/users_guide/profiling.rst).
The horizontal axis is **mutator CPU seconds, excluding GC CPU**, not wall time: [GC.c passes `mut_time` to the census](https://raw.githubusercontent.com/ghc/ghc/ghc-9.14.2-release/rts/sm/GC.c).

| Arm | Nonempty censuses | Sampled peak live bytes | Final census live bytes |
|---|---:|---:|---:|
| original | 114 | 959,645,568 | 720,912,672 |
| saturated | 106 | 903,837,872 | 662,741,512 |
| shared | 101 | 898,167,408 | 662,741,512 |

- **No PAP bytes observed at any of 321 censuses.** These snapshots do not observe lifetimes between collections. The large PAP allocation reduction is churn, not a large retained PAP band.
- Both Native final censuses are exactly equal. The 5.67 MB peak difference between them is not evidence of a representation difference; census positions differ.
- Heap profiling forced 114/106/101 major collections, versus 3/2/2 during normal loads. These diagnostic runs took 38.46/32.28/30.14 wall seconds and are excluded from timing comparisons.
- Final census values exceed the normal post-GC live-byte values by 11,384 bytes. Driver/profiler roots differ; do not substitute one measure for the other.
- `Layout.S2`, `S25`, etc. are **physical layout constructor tags**, not semantic entity tags. Newtypes do not create a distinct heap tag.
- The initial `ARR_WORDS` band peaks at 483,077,296 bytes. The retained final `ARR_WORDS` band is 156,747,496 bytes; this includes byte-array data, not only entity records. No retainer/path attribution is claimed by `-hT`.
- Other large final bands shared across runs: `Map.Bin` 174,968,304 bytes; `SuppliedText` 116,735,040; boxed `Int64` 63,817,728. Original `Simple` outer wrappers occupy 87,332,544 bytes. Native `S2` occupies 55,185,792; `S25` 38,885,560; `S46` 15,040,200.
- The plot shows seven largest bands plus an explicit remainder. Every tag at every census remains in the [full series JSON](closure_residency_series_v1_20261220T184147NYC_0850f2bc9221.json). Synthetic empty start/end records remain in that JSON; the final empty end marker is not drawn as a false model deallocation.

## GHC layer: remaining allocation sites

These are ticky bytes allocated while executing the named STG closure, **not residency and not the closure's own size**. Whole diagnostic process, full Voron:

| STG allocator | Entries | Allocated bytes |
|---|---:|---:|
| `Stepladder.Internal.Structure.$wtransition{v rPok} (fun)` | 36,169,423 | 2,101,024,928 |
| `Stepladder.Internal.EventDecoder.atom2{v r29uv} (fun)` | 15,968,234 | 1,532,950,464 |
| `Stepladder.Internal.DocumentStream.$wrecognize{v rTVc} (fun)` | 54,462,665 | 959,779,088 |
| `Stepladder.Internal.Incremental.$w$sdrive{v rKam} (fun)` | 2 | 949,643,512 |
| `Stepladder.Internal.EventDecoder.resume1{v r29we} (fun)` | 23,850,608 | 949,339,912 |
| `Stepladder.Internal.Decimal.$wdecodeReal{v rbhk} (fun)` | 5,383,617 | 444,377,096 |
| `$wtoken_foldExchangeWithRecords_sat_s2pzq{v} (Stepladder.Model.Stream) (fun) in s2pzr` | 23,650,917 | 378,414,672 |
| `$wtoken{v s2pud} (Stepladder.Model.Stream) (fun) in s2pD5` | 54,462,665 | 292,658,056 |
| `Stepladder.AP214.Model.readChunks2{v rEcdT} (fun)` | 3,638,856 | 291,108,480 |
| `complete{v s2pz7} (Stepladder.Model.Stream) (fun) in s2pzr` | 3,638,856 | 261,997,632 |
| `$wtoken_foldExchangeWithRecords_sat_s2pzr{v} (Stepladder.Model.Stream) (fun) in s2pud` | 3,638,856 | 261,997,632 |
| `Stepladder.Internal.Scalar.Decode.decodeStringWith{v r1TWP} (fun)` | 3,647,981 | 242,849,960 |
| `Stepladder.Internal.Arena.$wappend{v r4bk} (fun)` | 6,735,347 | 226,580,992 |

The main parser allocation thread remains structural transitions, scalar/event decoding, recognition and incremental driving—not merely “GC is expensive.” No additional parser rewrite is bundled into this measurement commit.

STG witnesses preserve file hashes and actual dump lines: schema lookup ends in `found tag void#`; `RecordDone complete value` is consumed at `EndRecord` with `complete value void#`; packed decode resumes with `[value remaining void#]`. The continuation and its argument are carried separately until the existing effect boundary. Effects were not moved earlier to manufacture saturation. Event-by-event tests check that boundary. [STG witnesses](shared_handoff_stg_witnesses_v1_20261220T184147NYC_bbd03f1703cd.json).

## DWARF and instruction layer

Audited accepted instruction addresses, not an interrupt skid guess. Shared profile: 12,237 Op samples and 50,541 Fetch samples. Percentages are **shares of their respective samples**, not elapsed-time shares; Op and Fetch distributions answer different questions.

| Resolved region / inspected work | Op share | Fetch share |
|---|---:|---:|
| DocumentStream recognition | 10.57% | 7.31% |
| Model.Stream token/event handling | 10.30% | 8.12% |
| Incremental driver | 9.83% | 9.67% |
| `evacuate` | 9.58% | — |
| Logical-chunk control-byte filtering/copy | 5.02% | 2.10% |
| Decimal real decoding | 4.41% | 2.94% |
| Structure transition | 3.71% | 2.89% |
| Lexical-run scanning | 3.17% | 2.32% |
| `scavenge_block` | 2.84% | — |
| EventDecoder resume | 2.30% | 1.76% |
| `stg_ap_0_fast` | 2.29% | 9.78% |

Resolution uses bounded ELF symbols where available, DWARF enclosing regions otherwise, preserving the DWARF source separately. A region named `foldExchangeWithRecords_slow` is **not proof that all its samples are slow-entry-stub execution**. Source lines locate token/event handling. Likewise GHC debug regions named `finishM` and `EqToken` contain the copy and lexical-scan loops. The raw addresses and both naming layers are preserved.

A concrete shared-binary hot loop, source `Stepladder/Internal/Incremental.hs:96`:

```asm
13bc453: inc    %rsi
13bc456: cmp    %rbx,%rsi
13bc459: je     13bc47b
13bc45b: mov    (%rcx,%rsi,1),%dil
13bc45f: cmp    $0x20,%dil
13bc463: jb     13bc453
13bc465: movzbl %dil,%r8d
13bc469: cmp    $0x7f,%r8
13bc46d: je     13bc453
13bc46f: mov    %dil,(%rax,%rdx,1)
13bc473: inc    %rdx
13bc476: inc    %rsi
13bc479: jmp    13bc456
```

614 Op samples fall in `[0x13bc453,0x13bc47b)`: **not heap checks**. The subsequent heap-pointer increment/check is outside that interval at `0x13bc47e/0x13bc482`. `stg_ap_0_fast` is a general closure-entry path, not specifically PAP application; see [versioned Apply.cmm](https://raw.githubusercontent.com/ghc/ghc/ghc-9.14.2-release/rts/Apply.cmm). Full [GHC/DWARF tables](ghc_dwarf_layers_v1_20261220T184147NYC_63b5ca2e5682.json).

## Instrument configuration and randomization

Machine: Ryzen 9 5950X; Linux 7.3.8-1-default; perf 7.3.8; GHC 9.14.2; normal RTS; `-O2 -g1`. Cabal's top-level profile banner says `-O1`, but the measured component explicitly supplies `-O2 -g1`; do not infer code flags from that banner. Only loader CPU affinity is pinned (CPU 2, SMT sibling 18). Perf is not pinned. No sibling isolation was requested or claimed.

### Trial order

OS-generated 128-bit seed: **1498880838752153013189242283170691806**.
Python `random.Random` (MT19937): shuffle the six-arm base order, shuffle rotations of it, then shuffled rotations of its reverse. Twelve blocks, six arms each; every arm appears twice at every ordinal position. The recorded full order and executable hashes are in the measurements JSON. This balances order; it does not turn this host into an isolated laboratory.

### Counting

```text
perf stat -D -1 --control fifo:CONTROL,ACK -x ';' \
  -e '{cycles:u,instructions:u,branches:u,branch-misses:u}' \
  -e minor-faults,major-faults,task-clock,context-switches,cpu-migrations \
  -- taskset -c 2 LOADER --load-only INPUT +RTS -T -s
```

The phase gate waits for perf acknowledgement. Counters bracket the timestamps and contain the small gate edge; that edge is not subtracted. Sample timestamps are additionally filtered against the exact load interval. Post-load accounting GC is outside the phase. All 72 count runs show 100% counter running, zero major faults and zero CPU migrations; minor faults and context switches are retained, not omitted. [perf stat](https://man7.org/linux/man-pages/man1/perf-stat.1.html), [perf control/record](https://man7.org/linux/man-pages/man1/perf-record.1.html).

### IBS position sampling

Common arguments: `-D -1 --control fifo:CONTROL,ACK -k mono -T -P --sample-cpu --raw-samples -m 64M`.

| Mode | Event | Nominal period | Actual jitter mechanism |
|---|---|---:|---|
| Op | `ibs_op/cnt_ctl=1/` | 4,194,304 | Hardware-preloaded random low seven counter bits, preserved on supported micro-op-mode reload |
| Fetch | `ibs_fetch/rand_en=1/` | 262,144 | Hardware fetch randomization enabled |

These are not different prime periods or frequency adaptation. The [running-version IBS driver](https://github.com/gregkh/linux/blob/v7.3.8/arch/x86/events/amd/ibs.c) implements the supported Op reload; the [register definitions](https://github.com/gregkh/linux/blob/v7.3.8/arch/x86/include/asm/perf_event.h) document the bits. [perf IBS documentation](https://man7.org/linux/man-pages/man1/perf-amd-ibs.1.html) distinguishes precise IBS addresses from ordinary core-PMU interrupt skid. This does not assert statistically independent, uniformly random instruction draws or remove all sampling bias.

Raw-record audits: every Op capture exhibited all 128 low-bit values; every Fetch capture had randomization enabled. All twelve captures were CPU 2 only, zero outside-phase samples, zero lost/throttle records. One invalid/inexact Op RIP in stock was rejected; all other samples passed. Metadata-only dummy records are distinguished from IBS samples by event ID. The retained raw data permits later cache/TLB/latency decoding; no new L1/L2/L3 attribution is claimed here.

## Verification and reproduction

- Shared Cabal build and tests: generation, laws, GC stress, handoff effect order **passed**. [Log](shared_build_and_tests_v1_20261220T184826NYC_4ec51bcf6ff0.txt).
- Stock Cabal build and generation/laws tests **passed**. [Log](stock_build_and_tests_v1_20261220T184826NYC_837b5d4984dd.txt).
- All six full canonical output checks **passed**.
- Six Python scripts parsed; three shell scripts checked individually; host collector and BPF object compiled with `-Wall -Wextra -Werror`; standalone known-count workload exited successfully. All twelve raw IBS files were re-audited. [Tool checks](profiling_tooling_validation_v1_20261220T184826NYC_283f3ba8dfd1.json).
- BPF collector runtime self-test **not run**, exact per-target results **not available**. No claim otherwise.
- Source-only shared handoff commit does not add `INLINE`/`INLINABLE`. Original `~/local_dev/stepladder` checkout was not edited.

From repository root, build each control with `bash experiments/mixed-layout/direct/build-control.sh shared` (or stock/incremental/immutable/saturated). Add `ticky` for the separate ticky build. `pap-native.py ticky INPUT NEW_DIR --arms saturated shared` and `pap-native.py count INPUT NEW_DIR --arms shared` reproduce the diagnostic modes once those build paths exist.

`compare-shared.py INPUT NEW_DIR --arm original=EXE --arm stock=EXE --arm incremental=EXE --arm immutable=EXE --arm saturated=EXE --arm shared=EXE --seed 1498880838752153013189242283170691806` replays the trial order. The original historical executable must be supplied explicitly; stock is the source-rebuilt control, not a byte-identical replacement.

Set `PERF` and `LD_LIBRARY_PATH` in the environment if using the unpacked perf binary rather than the system command. In fish use `set -lx PERF PATH` and `set -lx LD_LIBRARY_PATH DIRECTORY`. The scripts use `SL_CPU`, not openSUSE's existing `CPU` environment variable.

Plot: `uv run --with matplotlib python experiments/mixed-layout/direct/plot-residency.py HEAP_DIRECTORY NEW_PREFIX`. This capture used matplotlib 3.11.2; all data are in JSON, independent of rendering version. Symbolization: `python3 experiments/mixed-layout/direct/profile-layers.py COMPARISON_DIRECTORY TICKY_DIRECTORY NEW_DIRECTORY` with the original measured binaries available.

Exact census, after the capability grant: first `python3 experiments/mixed-layout/direct/pap-exact.py dist-pap-exact/pap-exact-test NEW_SELF_TEST.json --self-test`; only if it passes, run each loader with `--load-only INPUT +RTS -T`. Do not rebuild the capability-bearing helper after granting capabilities. Remove them afterward with `sudo setcap -r $pap`.
