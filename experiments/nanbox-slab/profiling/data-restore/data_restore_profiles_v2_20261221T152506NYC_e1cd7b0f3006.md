# DATA restored: full Voron profiling

Author: Carter Schonwald

## Retained branch and evidence

`experiment/nanbox-data-strict` retains **T: DATA/exchange, ordinary strict parsing stack, ordinary state handoffs, raw token slices, CR/LF-only layout and table delimiters**. Source commit: `eb5cbba6145d5e6d4d2afec2a905747d34e16728`.

- [Whole-file timings, allocated bytes and hardware counts](TIMINGS.md)
- [Hot functions, absolute CPU seconds, and flame graphs](HOT-FUNCTIONS.md)
- [Module CPU times](MODULES.md)
- [Precise hot instructions](HOT-INSTRUCTIONS.md)
- [Actual hot source definitions](HOT-DEFINITIONS.md)
- [Source commits and branches](VARIANTS.md)
- [Capture, cache and STG audit](AUDIT.md)

The original baseline is O (`cb38c43`), DATA/exchange with packed rear stack, original branching predicates and normalization rescan. All seven executable variants were measured on the complete same Voron file. There are no partial-file benchmarks here.

## Findings, separated by change

**Lexer:** S → T saves **0.463487 s** between whole-file medians and **215,781,760 allocated bytes**. T is faster in all seven paired whole-file repetitions. This is the requested raw-slice/CRLF-policy change as a package, not an experiment isolating normalization from its policy change.

**Arithmetic predicates:** T → A adds **0.083789 s** between medians. A is slower in all seven paired whole-file repetitions. It executes **420,726,321 more user instructions**, despite **321,724,814 fewer user branches** and **843,696 fewer branch misses**. Retain T, not arithmetic.

**Stack:** P → S changes the median by **−0.071676 s**, but the median paired difference is **+0.014310 s**, and strict wins only 3 of 7 repetitions. PA → A changes the median by **−0.049509 s**, with strict winning 4 of 7. Neither comparison establishes a consistent speed advantage. Strict allocates **710,899,272 more bytes** in each comparison, with about **312 MB GC copying** versus under **1 MB** for packed. The completed slab representation and size are identical across these runs. Packed stores pending words in the non-pointer arena suffix; strict stores them in GC-managed SlotCons/FrameCons nodes. The packed alternative remains a committed branch, not a rejected design.

**Handoffs:** A → U saves **3,519,797,848 allocated bytes**, but adds **0.039759 s** between medians, with U faster in only 3 of 7 repetitions. U executes **1,141,717,116 more user instructions**. Its box/atom/close/ensure workers no longer allocate BuildState, but caller transport remains; the source-attributed packBuildHandoff region accounts for **0.125376 s** in its CPU capture. That is not a claim that every instruction there is a tag check or heap allocation. Do not promote allocation reduction into an observed speed win.

T has the fastest observed median among these seven variants, **2.717505 s**, versus the original **3.029742 s**. This is not a complete factorial search: unboxed handoffs on the table lexer and packed stack on the raw/table lexer were not run. No unmeasured combination is claimed to win.

## Arena and runtime settings

One unpinned growable arena starts at **4096 bytes**, doubles when required, and finally copies the used prefix into an exactly sized immutable array. This capacity policy was kept fixed in all comparisons. The resulting slab is **639,858,192 bytes**; retained live bytes after accounting GC are **639,899,840**.

RTS arguments were only `+RTS -T -s`, with GHCRTS cleared. The actual executable's RTS help reports default **4 MiB allocation area, two generations, one capability**; large-object allocation has its separate default threshold following -A. The arena size and nursery size are distinct. [GHC RTS documentation](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/runtime_control.html).

Carter's proposed half-input starting capacity is **120,761,112 bytes**, rounded up to a word boundary. Capacity arithmetic predicts three growth steps rather than eighteen for this result. That is not a measured timing result; no initial-capacity change was mixed into this experiment. GC copied-byte counters do not include our explicit arena growth/final-copy traffic.

## Measurement configuration

- GHC **9.14.2**, Cabal **3.16.1.0**; `-O2 -g2`, no `-prof`, no tests.
- Input: Voron_2.4r2_Assembly.step, **241,522,213 bytes**, SHA3-256 `ac7c5547b6d7c3a2a5a1171c1513768360d21d7899cb100c1949b0050cefedf3`.
- AMD Ryzen 9 5950X; kernel and topology captured in machine.json. Only the loader is pinned to CPU 2, not perf. No overlapping other full-file loader was active when this batch started.
- FIFO acknowledgement gates counters around mmap, parse and publication; the final accounting GC is outside the timed phase. The workload is `step-slab --load-only`: packed syntax construction, not writer execution or schema resolution.
- Whole-file run-order seed: **2261476700254527218**, sampled with `secrets.randbits(64)`. Python Random shuffles the executable cycle, forms all seven cyclic rotations and shuffles their order. Each executable appears in each ordinal position once. Exact order and commands: runs/plan.json and runs/commands.jsonl. This ordering is not hardware sample randomization.
- Hardware counts: grouped cycles:u, instructions:u, branches:u, branch-misses:u; faults, task-clock, context switches and migrations separately. All grouped counters ran through their full enabled intervals, with no multiplex scaling. All timing runs had zero major faults and zero CPU migrations.
- CPU profiles: cpu-clock at 997 Hz, DWARF native stack dump request 32768 bytes, 64 MiB buffer. Recorded periods give sampled CPU seconds; do not scale them to an unrelated timing median. [perf record](https://man7.org/linux/man-pages/man1/perf-record.1.html), [GHC debug information](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html).
- IBS Op: `ibs_op/cnt_ctl=1/`, period 4194304; raw controls contain all 128 low-seven-bit counter values. IBS Fetch: `ibs_fetch/rand_en=1/`, period 262144. Raw PMU configurations, validity and exact-IP checks are retained per capture. One invalid/inexact original Op sample was excluded; no sample-loss or throttle records were observed.
- The native stack-memory audit captures **zero Haskell stack-pointer words**. Source-attributed leaf positions are available; complete Haskell call stacks are not. The SVG/Speedscope files explicitly describe observed native stacks.

## Reproduce the build

From the repository worktree, in fish:

```fish
cabal build exe:step-slab --builddir=dist-slab-data-restore -O2 \
    --enable-debug-info=2 --disable-profiling \
    --disable-library-profiling --disable-tests -v2
```

The selected source builds. Its .text, .rodata and .data sections match the frozen measured executable; full ELF hashes differ in debug info, so use the archived exact measured binary to replay address symbolization. See final-build.json and the per-variant build/lint logs.

No tests were created, restored or executed. No unrelated representation, generator, writer/API redesign or arena-capacity change was made. The writer rollback is only the restoration required by DATA/exchange objects.
