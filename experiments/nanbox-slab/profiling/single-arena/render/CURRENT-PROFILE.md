# Three-arm packed-syntax CPU profiles

Author: Carter Schonwald

CPU seconds below are recorded-period-weighted sampled leaf time. The separate randomized stat runs supply workload timings.
Source labels use each frozen Slab.hs snapshot; raw enclosing Enum/renderRecord labels are not treated as actual hot function identities.
No builds, tests, or recordings were run by this analysis script.

## before

|Source operation|Sampled CPU seconds|Share|
|---|---:|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.331996|10.363%|
|`Stepladder.Syntax.Slab.walk.scalar`|0.297894|9.299%|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.213641|6.669%|
|`do_user_addr_fault`|0.174524|5.448%|
|`Stepladder.Syntax.Slab.skip`|0.171515|5.354%|
|`Stepladder.Syntax.Slab.magnitude`|0.163490|5.103%|
|`__memmove_avx_unaligned_erms`|0.151454|4.728%|
|`Stepladder.Syntax.Slab.reserve`|0.136409|4.258%|
|`Stepladder.Syntax.Slab.following`|0.105316|3.287%|
|`clear_highpages_kasan_tagged`|0.104313|3.256%|
|`Stepladder.Syntax.Slab.close`|0.093280|2.912%|
|`Stepladder.Syntax.Slab.walk.after`|0.090271|2.818%|
|`Stepladder.Syntax.Slab.atom`|0.083250|2.599%|
|`Stepladder.Syntax.Slab.logical`|0.072217|2.254%|
|`Stepladder.Syntax.Slab.walk.value`|0.071214|2.223%|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.059178|1.847%|
|`Stepladder.Syntax.Slab.walk.separator`|0.048144|1.503%|
|`stg_gc_noregs`|0.048144|1.503%|
|`Stepladder.Syntax.Slab.box`|0.043129|1.346%|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.041123|1.284%|

3194 CPU samples; 2559 one-frame stacks; 3 unresolved leaves; 0/2335 Haskell STG addresses captured.

## ste

|Source operation|Sampled CPU seconds|Share|
|---|---:|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.312939|10.166%|
|`Stepladder.Syntax.Slab.walk.scalar`|0.249749|8.113%|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.184554|5.995%|
|`__memmove_avx_unaligned_erms`|0.176530|5.735%|
|`do_user_addr_fault`|0.163490|5.311%|
|`Stepladder.Syntax.Slab.skip`|0.160481|5.213%|
|`Stepladder.Syntax.Slab.magnitude`|0.126379|4.106%|
|`Stepladder.Syntax.Slab.reserve`|0.113340|3.682%|
|`Stepladder.Syntax.Slab.walk.after`|0.104313|3.389%|
|`Stepladder.Syntax.Slab.close`|0.101304|3.291%|
|`Stepladder.Syntax.Slab.following`|0.091274|2.965%|
|`clear_highpages_kasan_tagged`|0.083250|2.704%|
|`Stepladder.Syntax.Slab.walk.value`|0.082247|2.672%|
|`Stepladder.Syntax.Slab.atom`|0.080241|2.607%|
|`Stepladder.Syntax.Slab.logical`|0.075226|2.444%|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.063190|2.053%|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.055165|1.792%|
|`stg_gc_noregs`|0.054162|1.760%|
|`stg_upd_frame_info`|0.043129|1.401%|
|`Stepladder.Syntax.Slab.box`|0.042126|1.369%|

3069 CPU samples; 2417 one-frame stacks; 1 unresolved leaves; 0/2209 Haskell STG addresses captured.

## arena

|Source operation|Sampled CPU seconds|Share|
|---|---:|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.319960|11.438%|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.210632|7.530%|
|`Stepladder.Syntax.Slab.walk.scalar`|0.206620|7.386%|
|`Stepladder.Syntax.Slab.skip`|0.173521|6.203%|
|`Stepladder.Syntax.Slab.following`|0.121364|4.338%|
|`Stepladder.Syntax.Slab.logical.control_scan [Cmm+assembly]`|0.120361|4.303%|
|`Stepladder.Syntax.Slab.ensure`|0.111334|3.980%|
|`__memmove_avx_unaligned_erms`|0.108325|3.872%|
|`do_user_addr_fault`|0.104313|3.729%|
|`Stepladder.Syntax.Slab.advance`|0.090271|3.227%|
|`Stepladder.Syntax.Slab.close`|0.079238|2.833%|
|`clear_highpages_kasan_tagged`|0.077232|2.761%|
|`Stepladder.Syntax.Slab.declaration@41`|0.068205|2.438%|
|`Stepladder.Syntax.Slab.atom`|0.063190|2.259%|
|`stg_upd_frame_info`|0.059178|2.115%|
|`Stepladder.Syntax.Slab.walk.value`|0.053159|1.900%|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.049147|1.757%|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.047141|1.685%|
|`Stepladder.Syntax.Slab.walk.after`|0.039117|1.398%|
|`Stepladder.Syntax.Slab.walk.separator`|0.038114|1.362%|

2789 CPU samples; 2328 one-frame stacks; 0 unresolved leaves; 0/2128 Haskell STG addresses captured.

Configuration: [perf record](https://man7.org/linux/man-pages/man1/perf-record.1.html), [GHC 9.14.2 debug info](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html).
Full compact counters/configuration/audits are in each arm's concise-profile.json; exact Op instructions in precise-hot-instructions.json.
