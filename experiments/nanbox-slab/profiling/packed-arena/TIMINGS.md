# Full Voron whole-file comparisons

Author: Carter Schonwald

Eight whole-file repetitions per executable. Each run loads the complete 241,522,213-byte Voron file. Execution order is position-balanced and randomized; each executable occupies every ordinal position twice. Ranges are observed ranges, not confidence intervals. Sampling profiles are separate whole-file runs.

| Variant | Load s | Range s | Delta vs original s | Allocated GB | Delta allocated GB | GC copied MB | GC elapsed s |
|---|---:|---:|---:|---:|---:|---:|---:|
| original | 3.004495 | 2.906279–3.101757 | +0.000000 | 10.554426 | +0.000000 | 0.764 | 0.007907 |
| current-best | 2.680311 | 2.605876–2.802673 | -0.324183 | 11.422304 | +0.867878 | 311.967 | 0.134764 |
| packed-table | 2.776597 | 2.712131–3.230535 | -0.227897 | 10.711405 | +0.156979 | 0.775 | 0.008489 |
| half-arena | 2.571845 | 2.440958–2.741913 | -0.432650 | 10.375341 | -0.179085 | 0.687 | 0.007497 |

GB/MB are decimal. GC copied bytes do not include explicit arena growth copies.

## Separate comparisons

| Change | Before s | After s | Difference of medians s | Median paired difference s | Faster whole-file repetitions | Allocated byte difference |
|---|---:|---:|---:|---:|---:|---:|
| packed stack with raw/table lexer: current-best → packed-table | 2.680311 | 2.776597 | +0.096286 | +0.104613 | 1/8 | -710,899,272.0 |
| half-input arena on packed baseline: packed-table → half-arena | 2.776597 | 2.571845 | -0.204752 | -0.231043 | 8/8 | -336,063,728.0 |

## Hardware counts

| Variant | User instructions | User cycles | User branches | User branch misses |
|---|---:|---:|---:|---:|
| original | 38,087,646,545 | 13,029,120,747 | 9,321,838,022 | 12,896,570 |
| current-best | 37,036,433,446 | 11,516,209,549 | 7,860,107,206 | 13,828,295 |
| packed-table | 37,229,214,694 | 12,027,399,724 | 7,972,396,401 | 12,730,746 |
| half-arena | 36,568,066,814 | 11,183,985,170 | 7,898,523,424 | 13,189,005 |

## Scheduling, faults and counter availability

| Variant | Task-clock s | Wall minus task-clock s (median per run) | Context switches | Minor faults | Major faults | Migrations |
|---|---:|---:|---:|---:|---:|---:|
| original | 3.003740 | 0.000534 | 621.5 | 181636 | 0 | 0 |
| current-best | 2.679855 | 0.000558 | 555 | 178072 | 0 | 0 |
| packed-table | 2.775605 | 0.000526 | 578 | 184728 | 0 | 0 |
| half-arena | 2.571390 | 0.000552 | 532 | 128609 | 0 | 0 |

Counter-running fractions are retained in results.json. Each grouped hardware counter ran for its entire enabled measurement interval; no multiplex scaling was needed.
