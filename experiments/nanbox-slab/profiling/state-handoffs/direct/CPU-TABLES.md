# Additive native CPU-time profile

Author: Carter Schonwald

Exclusive sampled periods; not the timing medians. DWARF source-line attribution, not full Haskell stack reconstruction. The residual is sampling/coverage difference, not a separately measured wait.

| Source attribution | Before seconds | After seconds |
|---|---:|---:|
| Slab.tokenEnd | 0.506519545 | 0.520561671 |
| Slab.walk.scalar | 0.220661980 | 0.239719151 |
| Slab.atom | 0.063189567 | 0.073219657 |
| Slab.box | 0.033099297 | 0.041123369 |
| Slab.close | 0.095285855 | 0.124373116 |
| Slab.ensure | 0.029087261 | 0.028084252 |
| Slab.reserve | 0.029087261 | 0.052156468 |
| Slab.following | 0.149448341 | 0.132397188 |
| Slab.skip | 0.178535602 | 0.161484449 |
| Other Slab source attribution | 0.517552644 | 0.602808409 |
| Decimal.hs | 0.228686052 | 0.243731187 |
| Label.hs | 0.048144432 | 0.051153459 |
| StructuralIndex.hs | 0.076228684 | 0.083249747 |
| libc.so.6 | 0.159478431 | 0.189568701 |
| step-slab | 0.374122357 | 0.392176519 |
| Kernel and drivers | 0.293881637 | 0.331995979 |
| Other libraries | 0.023069207 | 0.034102306 |
| **Sampled CPU total** | 3.026078153 | 3.301905628 |
| **Same-capture wall time** | 3.027287174 | 3.302870009 |
| Wall minus sampled periods | 0.001209021 | 0.000964381 |
