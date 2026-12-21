# CR/LF only and raw token slices — full Voron

Author: Carter Schonwald

## Scope

- `isLineBreak`: exactly CR or LF, using equality/OR.
- `rawTokenSlice`: only ByteString slicing; no `B.any` rescan or `B.filter`.
- Descriptive `isTokenDelimiter` name; delimiter table unchanged.
- This stage combines CR/LF narrowing with rescan removal; timing cannot be
  attributed solely to removal of the rescan.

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
| Load seconds | 3.351771 | 3.039011 |
| Allocation GB | 13.097223 | 12.881441 |
| GC copying MB | 312.490104 | 312.535464 |
| GC milliseconds | 153.659418 | 147.228182 |
| Instructions billions | 46.427533 | 39.860114 |
| Branches billions | 8.444009 | 7.891989 |
| Branch misses millions | 12.615171 | 12.638845 |
| Arena MB | 610.696768 | 610.696768 |

Timing range: 2.905926–3.086249 seconds.

### Existing comparisons

- `root_cleanup`: 3.351771 s; current change -9.33%.
- `pre_bitset_arena`: 2.677910 s; current change +13.48%.
- `bitset_packed_stack`: 2.877798 s; current change +5.60%.

## Sampled hot operations

Separate CPU-clock capture: 3.038114 sampled seconds.
DWARF source-line-attributed self periods, not inclusive times or median wall time.

| Operation | Sampled milliseconds |
|---|---:|
| `Slab.tokenEnd` | 255.767 |
| `Slab.walk.scalar` | 250.752 |
| `Decimal.hs:stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StepladderziInternalziDecimal_zdwdecodeReal_info` | 195.587 |
| `Slab.following` | 188.566 |
| `Slab.skip` | 180.542 |
| `libc.so.6:__memmove_avx_unaligned_erms` | 148.445 |
| `[kernel.kallsyms]:do_user_addr_fault` | 126.379 |
| `Slab.close` | 102.307 |
| `[kernel.kallsyms]:clear_highpages_kasan_tagged` | 101.304 |
| `step-slab:evacuate1` | 95.286 |
| `Slab.atom` | 88.265 |
| `Slab.walk.value` | 76.229 |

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
