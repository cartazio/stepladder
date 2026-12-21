# Full Voron whole-file comparisons

Author: Carter Schonwald

Ten whole-file repetitions per executable. Each run loads the complete 241,522,213-byte Voron file. Execution order is position-balanced and randomized; each executable occupies every ordinal position twice. Ranges are observed ranges, not confidence intervals. Sampling profiles are separate whole-file runs.

| Variant | Load s | Range s | Delta vs original s | Allocated GB | Delta allocated GB | GC copied MB | GC elapsed s |
|---|---:|---:|---:|---:|---:|---:|---:|
| original | 3.016007 | 2.974852–3.273024 | +0.000000 | 10.554426 | +0.000000 | 0.764 | 0.005879 |
| packed-half | 2.616251 | 2.564728–2.765049 | -0.399755 | 10.375341 | -0.179085 | 0.687 | 0.005674 |
| packed-1x | 2.561414 | 2.541596–2.716229 | -0.454593 | 10.254580 | -0.299846 | 0.660 | 0.005196 |
| packed-2x | 2.688892 | 2.659584–2.833552 | -0.327114 | 10.013058 | -0.541368 | 0.643 | 0.005073 |
| packed-3x | 2.550673 | 2.494612–2.640136 | -0.465334 | 9.288491 | -1.265935 | 0.627 | 0.005010 |

GB/MB are decimal. GC copied bytes do not include explicit arena growth copies.

## Separate comparisons

| Change | Before s | After s | Difference of medians s | Median paired difference s | Faster whole-file repetitions | Allocated byte difference |
|---|---:|---:|---:|---:|---:|---:|
| initial arena capacity: packed-half → packed-1x | 2.616251 | 2.561414 | -0.054837 | -0.040638 | 8/10 | -120,761,240.0 |
| initial arena capacity: packed-half → packed-2x | 2.616251 | 2.688892 | +0.072641 | +0.075756 | 1/10 | -362,283,528.0 |
| initial arena capacity: packed-half → packed-3x | 2.616251 | 2.550673 | -0.065578 | -0.074056 | 9/10 | -1,086,850,256.0 |

## Hardware counts

| Variant | User instructions | User cycles | User branches | User branch misses |
|---|---:|---:|---:|---:|
| original | 38,087,734,846 | 12,401,883,330 | 9,321,924,710 | 12,846,068 |
| packed-half | 36,568,156,528 | 10,628,774,428 | 7,898,609,951 | 12,844,423 |
| packed-1x | 36,554,423,996 | 10,625,108,551 | 7,897,924,930 | 12,840,563 |
| packed-2x | 36,527,839,566 | 10,861,035,716 | 7,896,957,147 | 12,824,214 |
| packed-3x | 36,485,614,414 | 10,436,847,786 | 7,895,686,730 | 13,217,230 |

## Scheduling, faults and counter availability

| Variant | Task-clock s | Wall minus task-clock s (median per run) | Context switches | Minor faults | Major faults | Migrations |
|---|---:|---:|---:|---:|---:|---:|
| original | 3.007175 | 0.000212 | 621.5 | 267288 | 0 | 0 |
| packed-half | 2.576765 | 0.000328 | 551 | 212925 | 0 | 0 |
| packed-1x | 2.550505 | 0.000186 | 524.5 | 182462 | 0 | 0 |
| packed-2x | 2.661400 | 0.000237 | 566.5 | 283042 | 0 | 0 |
| packed-3x | 2.505480 | 0.000277 | 531.5 | 169191 | 0 | 0 |

Counter-running fractions are retained in results.json. Each grouped hardware counter ran for its entire enabled measurement interval; no multiplex scaling was needed.
