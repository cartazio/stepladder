# Additive non-prof perf tables

Author: Carter Schonwald

Exact sums of sampled self periods, expressed in seconds. Each sample appears
once. These are the separate CPU-clock captures, not the four-run median timings.
The final residual closes the ledger to each capture's measured load-phase wall
time. It combines sampling quantization and CPU/wall coverage differences; it is
not an independently measured scheduler-wait duration. Decimal digits preserve
the ledger, not nanosecond accuracy of function attribution.

| Operation / group | Raw slices + table | Arithmetic |
|---|---:|---:|
| Slab.tokenEnd | 0.255767295 | 0.539618842 |
| Slab.walk.scalar | 0.250752250 | 0.223671007 |
| Slab.following | 0.188565692 | 0.168505512 |
| Slab.skip | 0.180541620 | 0.189568701 |
| Slab.atom | 0.088264792 | 0.080240720 |
| Slab.close | 0.102306918 | 0.114343026 |
| Slab: all remaining source-attributed samples | 0.652958859 | 0.632898679 |
| Decimal.hs | 0.246740214 | 0.233701097 |
| Label.hs | 0.054162486 | 0.047141423 |
| StructuralIndex.hs | 0.079237711 | 0.079237711 |
| libc.so.6 | 0.184553656 | 0.205616845 |
| RTS / other executable code without source attribution | 0.373119348 | 0.361083240 |
| Kernel (including driver modules) | 0.351053150 | 0.393179528 |
| Other libraries | 0.030090270 | 0.032096288 |
| **Sampled CPU total** | 3.038114261 | 3.300902619 |
| Wall minus sampled CPU (coverage/quantization residual) | 0.000779348 | 0.000861556 |
| **Measured phase wall total** | 3.038893609 | 3.301764175 |

GHC cost-centre profiling is a separate instrumented run, not mixed into this ledger.
