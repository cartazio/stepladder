# Full Voron whole-file comparisons

Author: Carter Schonwald

Ten whole-file repetitions per executable. Each run loads the complete 241,522,213-byte Voron file. Execution order is position-balanced and randomized; each executable occupies every ordinal position twice. Ranges are observed ranges, not confidence intervals. Sampling profiles are separate whole-file runs.

| Variant | Load s | Range s | Delta vs original s | Allocated GB | Delta allocated GB | GC copied MB | GC elapsed s |
|---|---:|---:|---:|---:|---:|---:|---:|
| original | 3.475238 | 3.120293–3.549931 | +0.000000 | 10.554426 | +0.000000 | 0.764 | 0.012253 |
| packed-half | 2.939678 | 2.709304–2.980829 | -0.535560 | 10.375341 | -0.179085 | 0.687 | 0.009991 |
| packed-1x | 2.925033 | 2.681336–2.983800 | -0.550205 | 10.254580 | -0.299846 | 0.660 | 0.010539 |
| packed-2x | 2.963872 | 2.820207–3.079461 | -0.511365 | 10.013058 | -0.541368 | 0.643 | 0.008978 |
| packed-3x | 2.828531 | 2.732054–2.898165 | -0.646706 | 9.288491 | -1.265935 | 0.627 | 0.009920 |

GB/MB are decimal. GC copied bytes do not include explicit arena growth copies.

## Separate comparisons

| Change | Before s | After s | Difference of medians s | Median paired difference s | Faster whole-file repetitions | Allocated byte difference |
|---|---:|---:|---:|---:|---:|---:|
| initial arena capacity: packed-half → packed-1x | 2.939678 | 2.925033 | -0.014645 | -0.021728 | 7/10 | -120,761,240.0 |
| initial arena capacity: packed-half → packed-2x | 2.939678 | 2.963872 | +0.024195 | +0.044392 | 2/10 | -362,283,528.0 |
| initial arena capacity: packed-half → packed-3x | 2.939678 | 2.828531 | -0.111147 | -0.103212 | 9/10 | -1,086,850,256.0 |

## Hardware counts

| Variant | User instructions | User cycles | User branches | User branch misses |
|---|---:|---:|---:|---:|
| original | 38,087,749,787 | 12,908,120,054 | 9,321,921,925 | 14,568,545 |
| packed-half | 36,568,160,965 | 10,855,887,570 | 7,898,604,408 | 12,285,744 |
| packed-1x | 36,554,435,194 | 10,896,336,903 | 7,897,921,752 | 12,113,711 |
| packed-2x | 36,527,836,866 | 10,884,379,194 | 7,896,947,516 | 11,880,896 |
| packed-3x | 36,485,622,146 | 10,574,904,418 | 7,895,684,838 | 11,800,744 |

## Scheduling, faults and counter availability

| Variant | Task-clock s | Wall minus task-clock s (median per run) | Context switches | Minor faults | Major faults | Migrations |
|---|---:|---:|---:|---:|---:|---:|
| original | 3.027990 | 0.456441 | 4030 | 255790 | 0 | 0 |
| packed-half | 2.558440 | 0.383967 | 3408.5 | 202920 | 0 | 0 |
| packed-1x | 2.536160 | 0.388873 | 3369.5 | 173520 | 0 | 0 |
| packed-2x | 2.588180 | 0.383494 | 3419 | 268732 | 0 | 0 |
| packed-3x | 2.458905 | 0.372211 | 3272.5 | 163951 | 0 | 0 |

Counter-running fractions are retained in results.json. Each grouped hardware counter ran for its entire enabled measurement interval; no multiplex scaling was needed.
