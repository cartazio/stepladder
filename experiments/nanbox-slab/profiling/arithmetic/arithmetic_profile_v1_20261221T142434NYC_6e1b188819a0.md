# Arithmetic line-break and delimiter predicates — full Voron

Author: Carter Schonwald

## Scope

- Raw token slices unchanged from the preceding commit.
- CR/LF XOR/shift/mask predicate; exactly the same two-byte set.
- Delimiter byte-broadcast/XOR/zero-byte predicate; same eight delimiters.
- Remove unused table/helper/PrimArray import. No widened input reads.

Quoted spans and shared quote/comment scanning are untouched. Parser transitions,
arena, roots, strict stacks and writer are unchanged. Only `Slab.hs` changed.

## Build and execution

GHC 9.14.2, `-O2 -g2`, no `-prof`, `--disable-tests`. Build succeeded.
Four full-Voron timing/stat runs plus CPU-clock, IBS Op, IBS Fetch and cache-stat
captures all exited 0. No tests or writer runs. Input: 241,522,213 bytes;
3,645,173 entities; 610,696,768 arena bytes.

No baseline reruns. Existing measurements are preserved with source hashes in
[existing-measurements.json](existing-measurements.json). These are cross-session
comparisons, not newly interleaved paired timings.

## Results

| Metric | Previous measured variant | This variant |
|---|---:|---:|
| Load seconds | 3.039011 | 3.099273 |
| Allocation GB | 12.881441 | 12.881441 |
| GC copying MB | 312.535464 | 312.534696 |
| GC milliseconds | 147.228182 | 146.951334 |
| Instructions billions | 39.860114 | 40.280920 |
| Branches billions | 7.891989 | 7.570267 |
| Branch misses millions | 12.638845 | 11.996517 |
| Arena MB | 610.696768 | 610.696768 |

Timing range: 3.079431–3.254175 seconds.

### Existing comparisons

- `root_cleanup`: 3.351771 s; current change -7.53%.
- `pre_bitset_arena`: 2.677910 s; current change +15.73%.
- `bitset_packed_stack`: 2.877798 s; current change +7.70%.
- `no_normalize`: 3.039011 s; current change +1.98%.

## Sampled hot operations

Separate CPU-clock capture: 3.300903 sampled seconds.
DWARF source-line-attributed self periods, not inclusive times or median wall time.

| Operation | Sampled milliseconds |
|---|---:|
| `Slab.tokenEnd` | 539.619 |
| `Slab.walk.scalar` | 223.671 |
| `Slab.skip` | 189.569 |
| `Decimal.hs:stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziInternalziDecimal_zdwdecodeReal_info` | 178.536 |
| `libc.so.6:__memmove_avx_unaligned_erms` | 169.509 |
| `Slab.following` | 168.506 |
| `[kernel.kallsyms]:do_user_addr_fault` | 155.466 |
| `[kernel.kallsyms]:clear_highpages_kasan_tagged` | 118.355 |
| `Slab.close` | 114.343 |
| `step-slab:evacuate1` | 102.307 |
| `Slab.atom` | 80.241 |
| `Slab.walk.separator` | 75.226 |

Full [functions.csv](functions.csv), [modules.csv](modules.csv),
[hot-instructions.json](hot-instructions.json), [source-profile.json](source-profile.json).
GHC symbol ranges can mislabel loader PCs as writer functions; source lines are
used instead. No claim of complete Haskell/STG call-stack capture.

## Evidence and reproduction

- [run.py](run.py), [analyze.py](analyze.py): workload and analysis scripts.
- [build.log](build.log), [provenance.json](provenance.json), [plan.json](plan.json),
  [commands.jsonl](commands.jsonl): exact identities, flags, commands and results.
- [perf-phase.sh](perf-phase.sh): unchanged wrapper snapshot. Loader-only CPU 2;
  CPU clock 997 Hz, DWARF 32768 bytes; IBS Op `cnt_ctl=1`, period 4194304;
  IBS Fetch `rand_en=1`, period 262144. Existing sampling configuration reused.
  Final accounting GC is outside the profiling gate.
- Raw data and frozen executable remain in the named `dist-*-profile-work`
  directory and external archive, not as large Git binaries.

No unrelated implementation changes, baseline reruns, or tests.

[Predicate instruction excerpts](predicate-assembly.txt).
