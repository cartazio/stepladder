# Hot functions — absolute sampled CPU seconds

Author: Carter Schonwald

Separate whole-file CPU-clock captures, not the seven-repetition timing medians. These are exclusive recorded-period-weighted samples, not exact function stopwatches or logical inclusive Haskell call-tree times. Zero means no samples attributed to that operation in this capture.
Slab labels come from each frozen source and DWARF line information. Enclosing ELF names such as renderRecord/EnumFrame are not silently treated as the executing function. The original baseline has a hash-scoped Cmm/assembly correction for its normalization scan.

[Variant keys and sources](VARIANTS.md). Complete operation lists and native flame graphs are linked below.

| Function / source operation | O | P | S | T | A | U | PA |
|---|---:|---:|---:|---:|---:|---:|---:|
| `Slab.tokenEnd` | 0.356068 | 0.439318 | 0.348044 | 0.310933 | 0.495486 | 0.478435 | 0.504514 |
| `Slab.byteMember` | 0.000000 | 0.439318 | 0.426279 | 0.066199 | 0.000000 | 0.000000 | 0.000000 |
| `Slab.walk.scalar` | 0.217653 | 0.187563 | 0.186560 | 0.261785 | 0.205617 | 0.176530 | 0.155466 |
| `Decimal.$wdecodeReal_info` | 0.183551 | 0.195587 | 0.200602 | 0.202608 | 0.221665 | 0.216650 | 0.170512 |
| `Slab.skip` | 0.178536 | 0.184554 | 0.157472 | 0.161484 | 0.146439 | 0.195587 | 0.172518 |
| `__memmove_avx_unaligned_erms` | 0.140421 | 0.158475 | 0.137412 | 0.156469 | 0.155466 | 0.147442 | 0.149448 |
| `Slab.following` | 0.136409 | 0.115346 | 0.145436 | 0.144433 | 0.132397 | 0.098295 | 0.097292 |
| `Slab.ensure` | 0.107322 | 0.114343 | 0.057172 | 0.037111 | 0.042126 | 0.032096 | 0.128385 |
| `Slab.packBuildHandoff` | 0.000000 | 0.000000 | 0.000000 | 0.000000 | 0.000000 | 0.125376 | 0.000000 |
| `Slab.logical.control_scan [Cmm+assembly]` | 0.122367 | 0.000000 | 0.000000 | 0.000000 | 0.000000 | 0.000000 | 0.000000 |
| `Slab.advance` | 0.107322 | 0.121364 | 0.000000 | 0.000000 | 0.000000 | 0.000000 | 0.119358 |
| `Slab.close` | 0.102307 | 0.088265 | 0.077232 | 0.087262 | 0.088265 | 0.110331 | 0.079238 |
| `evacuate1` | 0.003009 | 0.002006 | 0.086259 | 0.106319 | 0.102307 | 0.086259 | 0.003009 |
| `Slab.atom` | 0.058175 | 0.054162 | 0.087262 | 0.071214 | 0.076229 | 0.077232 | 0.052156 |
| `do_user_addr_fault` | 0.059178 | 0.084253 | 0.071214 | 0.059178 | 0.069208 | 0.077232 | 0.078235 |
| `Label.$wdecimalLabel#_info` | 0.055165 | 0.075226 | 0.061184 | 0.060181 | 0.059178 | 0.079238 | 0.072217 |
| `Slab.walk.value` | 0.075226 | 0.055165 | 0.056169 | 0.075226 | 0.072217 | 0.066199 | 0.068205 |
| Other functions, runtime, kernel and libraries | 1.025075 | 1.147442 | 1.114343 | 1.189569 | 1.036108 | 1.045135 | 0.936810 |
| **Sampled CPU total** | 2.927783 | 3.462387 | 3.212638 | 2.989970 | 2.902708 | 3.012036 | 2.787362 |
| Same-capture wall time | 2.928495 | 3.463541 | 3.213487 | 2.990844 | 2.903732 | 3.013140 | 2.800388 |
| Wall minus sampled CPU | 0.000712 | 0.001154 | 0.000849 | 0.000874 | 0.001024 | 0.001104 | 0.013026 |

Each column accounts for its sampled CPU total; adding the displayed residual gives that same capture’s wall time (within printed rounding). The residual includes coverage/quantization error and any descheduling, not a separately measured wait category. No rescaling of samples to the faster timing median.

## Each variant against the original baseline

Each row below is one of that variant’s five hottest source operations. Baseline seconds refer to the same operation in the separate original capture.

| Variant | Operation | CPU s | Original CPU s | Difference s |
|---|---|---:|---:|---:|
| O | `Slab.tokenEnd` | 0.356068 | 0.356068 | +0.000000 |
| O | `Slab.walk.scalar` | 0.217653 | 0.217653 | +0.000000 |
| O | `Stepladder.Internal.Decimal_$wdecodeReal_info` | 0.183551 | 0.183551 | +0.000000 |
| O | `Slab.skip` | 0.178536 | 0.178536 | +0.000000 |
| O | `__memmove_avx_unaligned_erms` | 0.140421 | 0.140421 | +0.000000 |
| P | `Slab.tokenEnd` | 0.439318 | 0.356068 | +0.083250 |
| P | `Slab.byteMember` | 0.439318 | 0.000000 | +0.439318 |
| P | `Stepladder.Internal.Decimal_$wdecodeReal_info` | 0.195587 | 0.183551 | +0.012036 |
| P | `Slab.walk.scalar` | 0.187563 | 0.217653 | -0.030090 |
| P | `Slab.skip` | 0.184554 | 0.178536 | +0.006018 |
| S | `Slab.byteMember` | 0.426279 | 0.000000 | +0.426279 |
| S | `Slab.tokenEnd` | 0.348044 | 0.356068 | -0.008024 |
| S | `Stepladder.Internal.Decimal_$wdecodeReal_info` | 0.200602 | 0.183551 | +0.017051 |
| S | `Slab.walk.scalar` | 0.186560 | 0.217653 | -0.031093 |
| S | `Slab.skip` | 0.157472 | 0.178536 | -0.021063 |
| T | `Slab.tokenEnd` | 0.310933 | 0.356068 | -0.045135 |
| T | `Slab.walk.scalar` | 0.261785 | 0.217653 | +0.044132 |
| T | `Stepladder.Internal.Decimal_$wdecodeReal_info` | 0.202608 | 0.183551 | +0.019057 |
| T | `Slab.skip` | 0.161484 | 0.178536 | -0.017051 |
| T | `__memmove_avx_unaligned_erms` | 0.156469 | 0.140421 | +0.016048 |
| A | `Slab.tokenEnd` | 0.495486 | 0.356068 | +0.139418 |
| A | `Stepladder.Internal.Decimal_$wdecodeReal_info` | 0.221665 | 0.183551 | +0.038114 |
| A | `Slab.walk.scalar` | 0.205617 | 0.217653 | -0.012036 |
| A | `__memmove_avx_unaligned_erms` | 0.155466 | 0.140421 | +0.015045 |
| A | `Slab.skip` | 0.146439 | 0.178536 | -0.032096 |
| U | `Slab.tokenEnd` | 0.478435 | 0.356068 | +0.122367 |
| U | `Stepladder.Internal.Decimal_$wdecodeReal_info` | 0.216650 | 0.183551 | +0.033099 |
| U | `Slab.skip` | 0.195587 | 0.178536 | +0.017051 |
| U | `Slab.walk.scalar` | 0.176530 | 0.217653 | -0.041123 |
| U | `__memmove_avx_unaligned_erms` | 0.147442 | 0.140421 | +0.007021 |
| PA | `Slab.tokenEnd` | 0.504514 | 0.356068 | +0.148445 |
| PA | `Slab.skip` | 0.172518 | 0.178536 | -0.006018 |
| PA | `Stepladder.Internal.Decimal_$wdecodeReal_info` | 0.170512 | 0.183551 | -0.013039 |
| PA | `Slab.walk.scalar` | 0.155466 | 0.217653 | -0.062187 |
| PA | `__memmove_avx_unaligned_erms` | 0.149448 | 0.140421 | +0.009027 |

## Source and visual outputs

| Variant | Source | Function table | Observed-native flame graph | Speedscope |
|---|---|---|---|---|
| original | [Slab.hs](variants/original/Slab.hs) | [CSV](profiles/original/source-operation-times.csv) | [SVG](profiles/original/source-flame.svg) | [JSON](profiles/original/source-time.speedscope.json) |
| packed-table-rescan | [Slab.hs](variants/packed-table-rescan/Slab.hs) | [CSV](profiles/packed-table-rescan/source-operation-times.csv) | [SVG](profiles/packed-table-rescan/source-flame.svg) | [JSON](profiles/packed-table-rescan/source-time.speedscope.json) |
| strict-rescan | [Slab.hs](variants/strict-rescan/Slab.hs) | [CSV](profiles/strict-rescan/source-operation-times.csv) | [SVG](profiles/strict-rescan/source-flame.svg) | [JSON](profiles/strict-rescan/source-time.speedscope.json) |
| strict-table | [Slab.hs](variants/strict-table/Slab.hs) | [CSV](profiles/strict-table/source-operation-times.csv) | [SVG](profiles/strict-table/source-flame.svg) | [JSON](profiles/strict-table/source-time.speedscope.json) |
| strict-arithmetic | [Slab.hs](variants/strict-arithmetic/Slab.hs) | [CSV](profiles/strict-arithmetic/source-operation-times.csv) | [SVG](profiles/strict-arithmetic/source-flame.svg) | [JSON](profiles/strict-arithmetic/source-time.speedscope.json) |
| strict-unboxed | [Slab.hs](variants/strict-unboxed/Slab.hs) | [CSV](profiles/strict-unboxed/source-operation-times.csv) | [SVG](profiles/strict-unboxed/source-flame.svg) | [JSON](profiles/strict-unboxed/source-time.speedscope.json) |
| packed-arithmetic | [Slab.hs](variants/packed-arithmetic/Slab.hs) | [CSV](profiles/packed-arithmetic/source-operation-times.csv) | [SVG](profiles/packed-arithmetic/source-flame.svg) | [JSON](profiles/packed-arithmetic/source-time.speedscope.json) |
