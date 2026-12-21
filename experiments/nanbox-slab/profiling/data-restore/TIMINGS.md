# Full Voron whole-file comparisons

Author: Carter Schonwald

Seven whole-file repetitions per executable. Each run loads the complete 241,522,213-byte Voron file. Execution order is position-balanced and randomized; each executable occupies every ordinal position once. Ranges are observed ranges, not confidence intervals. Sampling profiles are separate whole-file runs.

| Variant | Load s | Range s | Delta vs original s | Allocated GB | Delta allocated GB | GC copied MB | GC elapsed s |
|---|---:|---:|---:|---:|---:|---:|---:|
| original | 3.029742 | 2.807628–3.292807 | +0.000000 | 10.554426 | +0.000000 | 0.764 | 0.008679 |
| packed-table-rescan | 3.252668 | 3.067460–3.535552 | +0.222926 | 10.927187 | +0.372761 | 0.788 | 0.008854 |
| strict-rescan | 3.180991 | 3.163904–3.999145 | +0.151250 | 11.638086 | +1.083660 | 312.077 | 0.144222 |
| strict-table | 2.717505 | 2.603175–3.064168 | -0.312237 | 11.422304 | +0.867878 | 311.967 | 0.140413 |
| strict-arithmetic | 2.801293 | 2.700439–3.215663 | -0.228448 | 11.422304 | +0.867878 | 311.966 | 0.140255 |
| strict-unboxed | 2.841053 | 2.716765–2.897258 | -0.188689 | 7.902507 | -2.651920 | 311.619 | 0.140395 |
| packed-arithmetic | 2.850802 | 2.735264–2.986475 | -0.178940 | 10.711405 | +0.156979 | 0.775 | 0.007881 |

GB/MB are decimal. GC copied bytes do not include explicit arena growth copies.

## Separate comparisons

| Change | Before s | After s | Difference of medians s | Median paired difference s | Faster whole-file repetitions | Allocated byte difference |
|---|---:|---:|---:|---:|---:|---:|
| stack with table/rescan lexer: packed-table-rescan → strict-rescan | 3.252668 | 3.180991 | -0.071676 | +0.014310 | 3/7 | +710,899,272 |
| stack with raw/arithmetic lexer: packed-arithmetic → strict-arithmetic | 2.850802 | 2.801293 | -0.049509 | -0.035165 | 4/7 | +710,899,272 |
| raw slices and CRLF policy: strict-rescan → strict-table | 3.180991 | 2.717505 | -0.463487 | -0.512852 | 7/7 | -215,781,760 |
| arithmetic predicates: strict-table → strict-arithmetic | 2.717505 | 2.801293 | +0.083789 | +0.067014 | 0/7 | -80 |
| unboxed handoffs: strict-arithmetic → strict-unboxed | 2.801293 | 2.841053 | +0.039759 | +0.035581 | 3/7 | -3,519,797,848 |

## Hardware counts

| Variant | User instructions | User cycles | User branches | User branch misses |
|---|---:|---:|---:|---:|
| original | 38,087,574,545 | 13,289,957,823 | 9,321,762,298 | 12,818,626 |
| packed-table-rescan | 43,774,503,949 | 13,954,984,344 | 8,525,069,313 | 20,457,909 |
| strict-rescan | 43,597,363,225 | 14,009,646,487 | 8,412,768,588 | 12,253,864 |
| strict-table | 37,036,347,777 | 11,726,308,226 | 7,860,019,412 | 13,339,181 |
| strict-arithmetic | 37,457,074,098 | 12,214,037,452 | 7,538,294,598 | 12,495,485 |
| strict-unboxed | 38,598,791,214 | 12,451,412,350 | 7,665,522,150 | 10,977,996 |
| packed-arithmetic | 37,649,834,770 | 12,395,652,901 | 7,650,589,040 | 11,765,277 |

## Scheduling, faults and counter availability

| Variant | Task-clock s | Wall minus task-clock s (median per run) | Context switches | Minor faults | Major faults | Migrations |
|---|---:|---:|---:|---:|---:|---:|
| original | 3.029450 | 0.000292 | 675 | 103707 | 0 | 0 |
| packed-table-rescan | 3.166440 | 0.000412 | 713 | 100637 | 0 | 0 |
| strict-rescan | 3.180720 | 0.000293 | 656 | 94209 | 0 | 0 |
| strict-table | 2.666230 | 0.001137 | 573 | 90119 | 0 | 0 |
| strict-arithmetic | 2.776050 | 0.001689 | 581 | 92674 | 0 | 0 |
| strict-unboxed | 2.835000 | 0.000298 | 602 | 101112 | 0 | 0 |
| packed-arithmetic | 2.842150 | 0.000224 | 611 | 106316 | 0 | 0 |

Counter-running fractions are retained in results.json. Each grouped hardware counter ran for its entire enabled measurement interval; no multiplex scaling was needed.
