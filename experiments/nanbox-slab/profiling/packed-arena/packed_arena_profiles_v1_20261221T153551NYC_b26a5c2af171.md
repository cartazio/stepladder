# Packed stack, then half-input arena

Author: Carter Schonwald

These changes are sequential, not two experiments on the old strict-stack code. Packed/raw/table is the new baseline; half-input capacity changes only allocation startup on that code. No tests. No unboxed handoff change. No arena/stack combined change is attributed to either isolated comparison.

## Whole-file results

[Absolute timing, allocation, instruction, branch, fault and scheduling tables](TIMINGS.md). Eight whole-file repetitions per executable; the same 241,522,213-byte Voron input. Current-best means the preceding strict/raw/table variant, source eb5cbba; original means cb38c43.

- Current best: **2.680311 s**. Packed/raw/table with 4 KiB startup: **2.776597 s**, **710,899,272 fewer allocated bytes**, but faster in only 1 of 8 comparisons.
- Half-input arena on packed/raw/table: **2.571845 s**, **336,063,728 fewer allocated bytes** than its packed baseline; faster in all 8 comparisons.
- Final variant versus current best: **0.108466 s lower median**, faster in 7 of 8 comparisons. Versus original: **0.432650 s lower median**.
- All timing runs report a **639,858,192-byte slab**, **639,899,840 live bytes after accounting GC**, and **3,645,173 entities**. These observed metrics are not a semantic correctness proof.

## Sources and profile outputs

| Variant | Source commit | Source | Flame graph | Speedscope |
|---|---|---|---|---|
| original | `cb38c4348a23cd92dabe819ce79428cedf3f4b9b` | [Slab.hs](variants/original/Slab.hs) | [SVG](profiles/original/source-flame.svg) | [JSON](profiles/original/source-time.speedscope.json) |
| current-best | `eb5cbba6145d5e6d4d2afec2a905747d34e16728` | [Slab.hs](variants/current-best/Slab.hs) | [SVG](profiles/current-best/source-flame.svg) | [JSON](profiles/current-best/source-time.speedscope.json) |
| packed-table | `8ad88ca641ad495af7d13b64ac0f92cfb9c1574a` | [Slab.hs](variants/packed-table/Slab.hs) | [SVG](profiles/packed-table/source-flame.svg) | [JSON](profiles/packed-table/source-time.speedscope.json) |
| half-arena | `c6bb0036895e3279f509e616b6bc1a849a1b87bc` | [Slab.hs](variants/half-arena/Slab.hs) | [SVG](profiles/half-arena/source-flame.svg) | [JSON](profiles/half-arena/source-time.speedscope.json) |

Source commits: packed/table `8ad88ca`; its child half-arena `c6bb003`. Both branches retain ordinary handoffs, DATA/exchange objects, raw quoted payloads, CR/LF-only layout and table delimiters.

## Hot functions — exclusive sampled CPU seconds

Separate whole-file captures, not rescaled to timing medians. The three hot functions plus other CPU sum to that capture’s sampled CPU total. Complete tables with wall-time residuals are in [CURRENT-PROFILE.md](CURRENT-PROFILE.md); all operation/module CSVs are in profiles/.

| Variant | Three hottest operations (CPU s) | Other CPU s | Total sampled CPU s | Same-capture wall s |
|---|---|---:|---:|---:|
| original | Slab.tokenEnd 0.371113; Slab.walk.scalar 0.273821; Decimal.decodeReal 0.188566 | 2.316951 | 3.150451 | 3.151302 |
| current-best | Slab.tokenEnd 0.268806; Slab.walk.scalar 0.222668; Decimal.decodeReal 0.190572 | 2.113340 | 2.795386 | 2.796032 |
| packed-table | Slab.tokenEnd 0.337011; Slab.walk.scalar 0.244734; Decimal.decodeReal 0.221665 | 2.376128 | 3.179539 | 3.180621 |
| half-arena | Slab.tokenEnd 0.326981; Decimal.decodeReal 0.213641; Slab.skip 0.180542 | 2.121364 | 2.842528 | 2.843930 |

`memmove` source-symbol CPU samples: packed baseline **0.158475 s**, half-input variant **0.136409 s**. This sampled difference is not an exact accounting of all arena copying. GC copied-byte counters exclude explicit arena copies.

## Allocation policy

For n input bytes, startup capacity is max(4096, 8 × ceil(n/16)). Division precedes rounding to avoid overflow. For Voron this is **120,761,112 bytes**. Doubling and the final exact-prefix copy remain unchanged. No nursery or RTS tuning was mixed in.

## Instrument and verification

- 48 successful full-file runs: 32 timing runs plus CPU-time, IBS Op, IBS Fetch and cache-counter captures for each variant.
- `-O2 -g2`, no `-prof`; both changed sources built and passed Core/STG lint. The exact commands, frozen source and compressed compiler dumps are included.
- Loader-only CPU 2 affinity; phase-gated mmap + parsing + publication. The final accounting GC is outside load timing. RTS arguments `-T -s`, GHCRTS cleared: default 4 MiB allocation area, two generations, one capability.
- Random whole-file run order: OS-random seed **17188939735374822338**; shuffled cyclic rotations repeated twice, then shuffled. Every variant occupies each ordinal position twice. Exact commands/order are in runs/.
- CPU-clock at 997 Hz, DWARF native stack request 32768 bytes, 64 MiB buffer. IBS Op cnt_ctl=1 period 4194304; IBS Fetch rand_en=1 period 262144. The executable-order randomization is distinct from IBS sampling randomization.
- Original Fetch: one out-of-phase sample excluded. Half-arena Op: two invalid/inexact samples excluded. Detailed raw-control audits are in profiles/. Native stacks do not contain the Haskell stack-pointer word; flame graphs are observed native segments, not full Haskell stacks.
- [perf record configuration](https://man7.org/linux/man-pages/man1/perf-record.1.html); [GHC RTS flags](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/runtime_control.html).

Build from either branch with `cabal build exe:step-slab --builddir=dist-slab-packed-arena -O2 --enable-debug-info=2 --disable-profiling --disable-library-profiling --disable-tests -v2`. No scratch-directory source dependency was introduced.
