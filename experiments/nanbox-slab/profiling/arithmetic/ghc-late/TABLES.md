# Late GHC profile — arithmetic variant

Author: Carter Schonwald

`-O2 -g2 -prof -fprof-late`, full Voron, no tests. Cost centres inserted after
Core optimization. This is the arithmetic descendant of the root-coordinate
change, not a fresh DATA-versus-roots benchmark. It is separate from non-prof perf.

Load-phase wall time: **6.207652934 s**. Whole-process RTS elapsed: **6.284 s**.
The following is the whole-process exclusive cost-centre ledger, not a load-only
ledger: **6,277 ticks × 1 ms = 6.277 s** (the JSON header rounds this to 6.28 s).
No inherited/inclusive time is added to the self-time sum.

## Additive module time

| Module / attribution | Self ticks | Self seconds |
|---|---:|---:|
| Control.Monad.STE.Internal | 2834 | 2.834 |
| Stepladder.Syntax.Slab | 2394 | 2.394 |
| Stepladder.Internal.Decimal | 362 | 0.362 |
| GC | 240 | 0.240 |
| GHC.Internal.Bignum.Integer | 163 | 0.163 |
| StructuralIndex | 77 | 0.077 |
| Stepladder.Internal.Label | 57 | 0.057 |
| GHC.Internal.Bignum.BigNat | 48 | 0.048 |
| GHC.Internal.Bignum.WordArray | 38 | 0.038 |
| GHC.Internal.Float | 32 | 0.032 |
| SYSTEM | 14 | 0.014 |
| GHC.Internal.Real | 14 | 0.014 |
| All other modules | 4 | 0.004 |
| **Total** | **6277** | **6.277** |

## Additive function time

| Function / cost centre | Self ticks | Self seconds |
|---|---:|---:|
| `Control.Monad.STE.Internal.unSTE` | 2834 | 2.834 |
| `Stepladder.Syntax.Slab.$wensure` | 384 | 0.384 |
| `Stepladder.Syntax.Slab.$wtokenEnd` | 376 | 0.376 |
| `Stepladder.Internal.Decimal.$wdecodeReal` | 350 | 0.350 |
| `Stepladder.Syntax.Slab.$wfollowing` | 323 | 0.323 |
| `Stepladder.Syntax.Slab.$wpunct` | 322 | 0.322 |
| `GC.GC` | 240 | 0.240 |
| `Stepladder.Syntax.Slab.$wreserve` | 231 | 0.231 |
| `Stepladder.Syntax.Slab.$watom` | 224 | 0.224 |
| `Stepladder.Syntax.Slab.close` | 214 | 0.214 |
| `Stepladder.Syntax.Slab.$wmagnitude` | 141 | 0.141 |
| `Stepladder.Syntax.Slab.$wbox` | 114 | 0.114 |
| All other centres | 524 | 0.524 |
| **Total** | **6277** | **6.277** |

## Additive allocation

| Function / cost centre | Attributed bytes | Entries |
|---|---:|---:|
| `Control.Monad.STE.Internal.unSTE` | 6219929032 | 1 |
| `Stepladder.Syntax.Slab.$wensure` | 2147477184 | 25949980 |
| `Stepladder.Syntax.Slab.close` | 980143976 | 9424461 |
| `Stepladder.Syntax.Slab.$watom` | 890779360 | 8565186 |
| `Stepladder.Syntax.Slab.$wbox` | 827874840 | 7960335 |
| `Stepladder.Internal.Decimal.$wdecodeReal` | 539062600 | 5383617 |
| `Stepladder.Syntax.Slab.$wtokenEnd` | 372760736 | 23297546 |
| `Stepladder.Syntax.Slab.$wmagnitude` | 330431920 | 8260798 |
| `Stepladder.Internal.Label.$wdecimalLabel#` | 132172768 | 8260798 |
| `StructuralIndex.$wquoted` | 87551544 | 3647981 |
| All other centres | 360419840 | — |
| **Total** | **12888603800** | — |

`unSTE` is the enclosing centre for inlined parser work; its totals are not proof
that monad dispatch itself causes that time/allocation. `ensure` includes arena
growth. Late centres preserve optimization better but still add profiling costs.

The allocation ledger excludes profiling overheads. RTS total allocation is
16,769,871,696 bytes, versus 12,888,603,800 attributed bytes. Their difference is
not hidden or assigned to a parser function. The non-prof load measurement was
12,881,440,720 bytes; do not substitute instrumented RTS allocation for it.

## Concrete allocation arithmetic

- `box`: 7,960,335 entries × 104 bytes = 827,874,840 bytes, exactly.
- `atom`: 8,565,186 × 104 = 890,779,344 bytes; recorded total is 16 bytes higher.
- `close`: 9,424,461 × 104 = 980,143,944 bytes; recorded total is 32 bytes higher.
- The non-prof Cmm layout shows 80-byte BuildState + 24-byte SlotCons = 104 bytes.
  This is evidence of repeated result/state construction, not merely GC walking.
- `tokenEnd`: 23,297,546 × 16 = 372,760,736 bytes, exactly.
- `ensure`: 18 doubling steps from 4 KiB to 1 GiB allocate
  2,147,475,456 data bytes + 18 × (16-byte array header + 80-byte state)
  = 2,147,477,184 bytes, exactly the attributed total.

Raw JSON profile, build/run commands, stdout and RTS stderr are retained alongside
these derived tables. The earlier all-functions profile is retained separately;
it had 67.448 s load wall time and substantially perturbed optimization.
