# Additive native CPU-time profile

Author: Carter Schonwald

Exclusive sampled periods; not the timing medians. DWARF source-line attribution, not full Haskell stack reconstruction. The residual is sampling/coverage difference, not a separately measured wait.

| Source attribution | Before seconds | After seconds |
|---|---:|---:|
| Slab.tokenEnd | 0.492477419 | 0.479438302 |
| Slab.walk.scalar | 0.219658971 | 0.208625872 |
| Slab.atom | 0.080240720 | 0.041123369 |
| Slab.box | 0.037111333 | 0.061183549 |
| Slab.close | 0.111333999 | 0.133400197 |
| Slab.ensure | 0.044132396 | 0.164493476 |
| Slab.reserve | 0.040120360 | 0.117352053 |
| Slab.following | 0.126379134 | 0.145436305 |
| Slab.skip | 0.166499494 | 0.184553656 |
| Other Slab source attribution | 0.498495473 | 0.787362065 |
| Decimal.hs | 0.208625872 | 0.273821457 |
| Label.hs | 0.056168504 | 0.056168504 |
| StructuralIndex.hs | 0.085255765 | 0.070210630 |
| libc.so.6 | 0.164493476 | 0.162487458 |
| step-slab | 0.360080231 | 0.381143420 |
| Kernel and drivers | 0.306920754 | 0.301905709 |
| Other libraries | 0.022066198 | 0.021063189 |
| **Sampled CPU total** | 3.020060099 | 3.589769211 |
| **Same-capture wall time** | 3.021506906 | 3.590705927 |
| Wall minus sampled periods | 0.001446807 | 0.000936716 |
