# Packed-stack arena capacity comparison

Author: Carter Schonwald

**3x is the measured full-Voron winner:** 2.550673 s median versus half at 2.616251 s, winning 9/10 paired repetitions and allocating 1,086,850,256 fewer bytes. 1x is close at 2.561414 s (3x wins 7/10 against it); 2x is slower at 2.688892 s. These are workload-specific measurements, not a universal capacity optimum. Main remains at packed-half, the version promoted before these experiments.

[Whole-file timings and counters](TIMINGS.md). [Additive source-function profiles](CURRENT-PROFILE.md).

The only source change from packed-half is initial arena capacity, with an Int-overflow guard before rounding to eight-byte words. Packed stack, raw slices, table delimiters, DATA/exchange representation, doubling growth, and final immutable copy are unchanged.

## Source and outputs

| Variant | Initial arena bytes | Source commit | Source | Native flame graph | Speedscope |
|---|---:|---|---|---|---|
| original | 4,096 | `cb38c4348a23cd92dabe819ce79428cedf3f4b9b` | [Slab.hs](variants/original/Slab.hs) | [SVG](profiles/original/source-flame.svg) | [JSON](profiles/original/source-time.speedscope.json) |
| packed-half | 120,761,112 | `c6bb0036895e3279f509e616b6bc1a849a1b87bc` | [Slab.hs](variants/packed-half/Slab.hs) | [SVG](profiles/packed-half/source-flame.svg) | [JSON](profiles/packed-half/source-time.speedscope.json) |
| packed-1x | 241,522,216 | `36887a5634eadb240247430d2e00526cdc6600db` | [Slab.hs](variants/packed-1x/Slab.hs) | [SVG](profiles/packed-1x/source-flame.svg) | [JSON](profiles/packed-1x/source-time.speedscope.json) |
| packed-2x | 483,044,432 | `5317eb2dc9d00ad66cea7b527850460d9f814a7a` | [Slab.hs](variants/packed-2x/Slab.hs) | [SVG](profiles/packed-2x/source-flame.svg) | [JSON](profiles/packed-2x/source-time.speedscope.json) |
| packed-3x | 724,566,640 | `1f03945f0f148689865103ddcebefd5be74be7ba` | [Slab.hs](variants/packed-3x/Slab.hs) | [SVG](profiles/packed-3x/source-flame.svg) | [JSON](profiles/packed-3x/source-time.speedscope.json) |

## Capacity-only comparisons

| Initial capacity | Median load s | Difference from half s | Allocated bytes | Difference from half bytes | Faster repetitions than half |
|---|---:|---:|---:|---:|---|
| packed-half | 2.616251 | +0.000000 | 10,375,341,472 | +0 | — |
| packed-1x | 2.561414 | -0.054837 | 10,254,580,232 | -120,761,240 | 8/10 |
| packed-2x | 2.688892 | +0.072641 | 10,013,057,944 | -362,283,528 | 1/10 |
| packed-3x | 2.550673 | -0.065578 | 9,288,491,216 | -1,086,850,256 | 9/10 |

## Hot functions: exclusive sampled CPU seconds

Separate profiling captures, not timing medians. Top operations plus Other sum to the recorded-period CPU total; the residual to same-capture wall time is shown. These are sampled estimates, not exact per-function timers.

| Variant | Three hottest operations | Other CPU s | Sampled CPU total s | Same-capture wall s | Wall minus sampled CPU s |
|---|---|---:|---:|---:|---:|
| original | Stepladder.Syntax.Slab.tokenEnd 0.364092; Stepladder.Syntax.Slab.walk.scalar 0.244734; Stepladder.Internal.Decimal_$wdecodeReal_info 0.212638 | 2.257773 | 3.079238 | 3.079741 | 0.000504 |
| packed-half | Stepladder.Syntax.Slab.tokenEnd 0.299900; Stepladder.Internal.Decimal_$wdecodeReal_info 0.219659; Stepladder.Syntax.Slab.skip 0.186560 | 1.915747 | 2.621866 | 2.659741 | 0.037875 |
| packed-1x | Stepladder.Syntax.Slab.tokenEnd 0.321966; Stepladder.Syntax.Slab.skip 0.193581; Stepladder.Internal.Decimal_$wdecodeReal_info 0.179539 | 1.954865 | 2.649950 | 2.651276 | 0.001326 |
| packed-2x | Stepladder.Syntax.Slab.tokenEnd 0.305918; Stepladder.Internal.Decimal_$wdecodeReal_info 0.182548; Stepladder.Syntax.Slab.skip 0.181545 | 2.059177 | 2.729187 | 2.729834 | 0.000646 |
| packed-3x | Stepladder.Syntax.Slab.tokenEnd 0.315948; Stepladder.Internal.Decimal_$wdecodeReal_info 0.199599; Stepladder.Syntax.Slab.skip 0.190572 | 2.074223 | 2.780341 | 2.781435 | 0.001094 |

## Measurement configuration and limits

- Full Voron: 241,522,213 input bytes. Observed entity, slab and live-byte counters are retained per run; matching counters are not a semantic correctness proof.
- Ten complete-file timing runs per executable, plus separate CPU-time, IBS Op, IBS Fetch, and cache-counter captures: 70 successful full-file runs total. No tests.
- OS randomness via secrets.randbits(64), recorded seed **2736232582177137522**. Python random.Random(seed) shuffles the five-arm cycle, forms all cyclic rotations twice, and shuffles repetition order. Every arm occupies each ordinal position twice. Exact order and commands are in runs/.
- GHC 9.14.2, Cabal 3.16.1.0; -O2 -g2, no -prof. New source built and passed Core/STG lint; compiler commands and compressed dumps are included. Frozen binaries and source hashes identify the actual inputs.
- Loader alone pinned to CPU 13. FIFO gates bracket mmap, parse and publication, excluding final accounting GC. RTS -T -s, GHCRTS cleared; default 4 MiB allocation area, two generations, one capability. Arena capacity is not nursery size.
- The initial CPU-2 batch showed 0.38–0.46 s per-run wall-minus-task-clock gaps and thousands of context switches. It is retained separately as comparison-cpu2-contention / render-cpu2-contention in the archive, excluded from final timing conclusions. A follow-up /proc thread sample found Firefox rendering active on CPU 2; a short per-CPU sample found siblings 13/29 quietest. All variants were rerun on CPU 13 without altering other processes. See CPU2-CONTENTION-TIMINGS.md and the recorded activity samples.
- Existing paused count.py launcher PID 1499646 remains suspended. Runner waits for other step-slab/perf record/stat workloads before each launch.
- CPU-clock 997 Hz; requested DWARF native stack 32768 bytes, 64 MiB buffer. IBS Op cnt_ctl=1, period4194304; IBS Fetch rand_en=1, period262144. Exact event configurations and sample audits retained.
- Profile analysis initially rejected the CPU-13 captures because the analyzer and its stack-audit helper had CPU 2 hard-coded. The caller and IBS/stack audits now check the recorded CPU explicitly; previous CPU-2 callers retain their default. Failed analysis logs are archived; no capture data was modified.
- Native flame graphs are observed native segments, not full Haskell call stacks: the Haskell Sp stack is not captured by these DWARF native-stack dumps. Source mapping uses the frozen source, DWARF, and the established Cmm correction for the original baseline.
- Hot instructions/IBS sample counts are attribution evidence, not exact execution counts or elapsed times. Generic cache references/misses are not labelled as L3.
- [perf record documentation](https://man7.org/linux/man-pages/man1/perf-record.1.html); [GHC debug info](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html).

Build: cabal build exe:step-slab --builddir=dist-slab-packed-capacity -O2 --enable-debug-info=2 --disable-profiling --disable-library-profiling --disable-tests -v2.
