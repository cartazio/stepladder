# Module and native-library CPU seconds

Author: Carter Schonwald

The same CPU captures as HOT-FUNCTIONS.md. Native/unclassified executable time includes RTS/C routines without Haskell module attribution; it is not silently all labelled GC.

| Module / native image | O | P | S | T | A | U | PA |
|---|---:|---:|---:|---:|---:|---:|---:|
| `Stepladder.Syntax.Slab` | 1.891675 | 2.268806 | 2.009027 | 1.697091 | 1.686058 | 1.773320 | 1.742227 |
| `Native/unclassified in step-slab` | 0.127382 | 0.177533 | 0.266800 | 0.322969 | 0.257773 | 0.238716 | 0.137412 |
| `Native/unclassified in [kernel.kallsyms]` | 0.237713 | 0.285858 | 0.243731 | 0.236710 | 0.243731 | 0.263791 | 0.259779 |
| `Stepladder.Internal.Decimal` | 0.244734 | 0.253761 | 0.259779 | 0.261785 | 0.276830 | 0.272818 | 0.239719 |
| `Native/unclassified in libc.so.6` | 0.170512 | 0.187563 | 0.172518 | 0.187563 | 0.175527 | 0.174524 | 0.167503 |
| `StructuralIndex` | 0.061184 | 0.068205 | 0.067202 | 0.089268 | 0.075226 | 0.080241 | 0.072217 |
| `GHC.Internal.Bignum.Integer` | 0.074223 | 0.080241 | 0.065196 | 0.065196 | 0.068205 | 0.071214 | 0.043129 |
| `Stepladder.Internal.Label` | 0.055165 | 0.075226 | 0.061184 | 0.060181 | 0.059178 | 0.079238 | 0.072217 |
| `Native/unclassified in libgmp.so.10.5.0` | 0.032096 | 0.023069 | 0.019057 | 0.030090 | 0.022066 | 0.022066 | 0.023069 |
| `GHC.Internal.Bignum.BigNat` | 0.015045 | 0.014042 | 0.014042 | 0.019057 | 0.018054 | 0.018054 | 0.016048 |
| `Data.Primitive.PrimArray` | 0.000000 | 0.011033 | 0.014042 | 0.006018 | 0.000000 | 0.001003 | 0.000000 |
| `GHC.Internal.Float` | 0.009027 | 0.010030 | 0.007021 | 0.008024 | 0.008024 | 0.009027 | 0.007021 |
| `Native/unclassified in libm.so.6` | 0.005015 | 0.001003 | 0.004012 | 0.000000 | 0.002006 | 0.001003 | 0.001003 |
| `GHC.Internal.Bignum.WordArray` | 0.002006 | 0.002006 | 0.005015 | 0.001003 | 0.003009 | 0.004012 | 0.002006 |
| `GHC.Internal.Real` | 0.001003 | 0.002006 | 0.003009 | 0.004012 | 0.004012 | 0.002006 | 0.002006 |
| `Native/unclassified in inlined` | 0.001003 | 0.002006 | 0.001003 | 0.001003 | 0.003009 | 0.001003 | 0.002006 |
| **Sampled CPU total** | 2.927783 | 3.462387 | 3.212638 | 2.989970 | 2.902708 | 3.012036 | 2.787362 |
