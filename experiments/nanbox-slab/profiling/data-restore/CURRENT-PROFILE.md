# DATA restoration: observed native CPU profiles

Author: Carter Schonwald

CPU seconds below are recorded-period-weighted sampled leaf time. The separate randomized stat runs supply workload timings.
Source labels use each frozen Slab.hs snapshot; raw enclosing Enum/renderRecord labels are not treated as actual hot function identities.
No builds, tests, or recordings were run by this analysis script.

## original

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.356068|
|`Stepladder.Syntax.Slab.walk.scalar`|0.217653|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.183551|
|`Stepladder.Syntax.Slab.skip`|0.178536|
|`__memmove_avx_unaligned_erms`|0.140421|
|`Stepladder.Syntax.Slab.following`|0.136409|
|`Stepladder.Syntax.Slab.logical.control_scan [Cmm+assembly]`|0.122367|
|`Stepladder.Syntax.Slab.ensure`|0.107322|
|`Stepladder.Syntax.Slab.advance`|0.107322|
|`Stepladder.Syntax.Slab.close`|0.102307|
|`Stepladder.Syntax.Slab.walk.value`|0.075226|
|`Stepladder.Syntax.Slab.declaration@41`|0.066199|
|`clear_highpages_kasan_tagged`|0.059178|
|`do_user_addr_fault`|0.059178|
|`Stepladder.Syntax.Slab.atom`|0.058175|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.058175|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.055165|
|`stg_upd_frame_info`|0.050150|
|`Stepladder.Syntax.Slab.walk.after`|0.042126|
|`folio_zero_user`|0.039117|
|Other source operations|0.713139|
|**Sampled CPU total**|**2.927783**|
|Same-capture wall time|2.928495|
|Wall minus sampled CPU periods|0.000712|

2919 CPU samples; 2465 one-frame stacks; 1 unresolved leaves; 0/2246 Haskell STG addresses captured.

## packed-table-rescan

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.439318|
|`Stepladder.Syntax.Slab.byteMember`|0.439318|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.195587|
|`Stepladder.Syntax.Slab.walk.scalar`|0.187563|
|`Stepladder.Syntax.Slab.skip`|0.184554|
|`__memmove_avx_unaligned_erms`|0.158475|
|`Stepladder.Syntax.Slab.advance`|0.121364|
|`Stepladder.Syntax.Slab.following`|0.115346|
|`Stepladder.Syntax.Slab.ensure`|0.114343|
|`Stepladder.Syntax.Slab.close`|0.088265|
|`do_user_addr_fault`|0.084253|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.075226|
|`Stepladder.Syntax.Slab.declaration@43`|0.068205|
|`clear_highpages_kasan_tagged`|0.059178|
|`Stepladder.Syntax.Slab.punct`|0.058175|
|`Stepladder.Syntax.Slab.walk.value`|0.055165|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.055165|
|`Stepladder.Syntax.Slab.atom`|0.054162|
|`stg_gc_noregs`|0.052156|
|`folio_zero_user`|0.050150|
|Other source operations|0.806419|
|**Sampled CPU total**|**3.462387**|
|Same-capture wall time|3.463541|
|Wall minus sampled CPU periods|0.001154|

3452 CPU samples; 2930 one-frame stacks; 6 unresolved leaves; 0/2658 Haskell STG addresses captured.

## strict-rescan

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.byteMember`|0.426279|
|`Stepladder.Syntax.Slab.tokenEnd`|0.348044|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.200602|
|`Stepladder.Syntax.Slab.walk.scalar`|0.186560|
|`Stepladder.Syntax.Slab.skip`|0.157472|
|`Stepladder.Syntax.Slab.following`|0.145436|
|`__memmove_avx_unaligned_erms`|0.137412|
|`Stepladder.Syntax.Slab.atom`|0.087262|
|`evacuate1`|0.086259|
|`Stepladder.Syntax.Slab.close`|0.077232|
|`do_user_addr_fault`|0.071214|
|`clear_highpages_kasan_tagged`|0.062187|
|`Stepladder.Syntax.Slab.walk.separator`|0.062187|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.061184|
|`Stepladder.Syntax.Slab.problem`|0.058175|
|`Stepladder.Syntax.Slab.walk.after`|0.057172|
|`Stepladder.Syntax.Slab.ensure`|0.057172|
|`Stepladder.Syntax.Slab.walk.value`|0.056169|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.053159|
|`Stepladder.Syntax.Slab.punct`|0.045135|
|Other source operations|0.776329|
|**Sampled CPU total**|**3.212638**|
|Same-capture wall time|3.213487|
|Wall minus sampled CPU periods|0.000849|

3203 CPU samples; 2615 one-frame stacks; 2 unresolved leaves; 0/2390 Haskell STG addresses captured.

## strict-table

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.310933|
|`Stepladder.Syntax.Slab.walk.scalar`|0.261785|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.202608|
|`Stepladder.Syntax.Slab.skip`|0.161484|
|`__memmove_avx_unaligned_erms`|0.156469|
|`Stepladder.Syntax.Slab.following`|0.144433|
|`evacuate1`|0.106319|
|`Stepladder.Syntax.Slab.close`|0.087262|
|`Stepladder.Syntax.Slab.walk.value`|0.075226|
|`Stepladder.Syntax.Slab.atom`|0.071214|
|`Stepladder.Syntax.Slab.byteMember`|0.066199|
|`Stepladder.Syntax.Slab.walk.separator`|0.066199|
|`Stepladder.Syntax.Slab.walk.after`|0.061184|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.060181|
|`do_user_addr_fault`|0.059178|
|`Stepladder.Syntax.Slab.problem`|0.058175|
|`stg_upd_frame_info`|0.057172|
|`Stepladder.Syntax.Slab.punct`|0.057172|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.055165|
|`stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StructuralIndex_zdwquoted_info`|0.049147|
|Other source operations|0.822467|
|**Sampled CPU total**|**2.989970**|
|Same-capture wall time|2.990844|
|Wall minus sampled CPU periods|0.000874|

2981 CPU samples; 2365 one-frame stacks; 4 unresolved leaves; 0/2102 Haskell STG addresses captured.

## strict-arithmetic

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.495486|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.221665|
|`Stepladder.Syntax.Slab.walk.scalar`|0.205617|
|`__memmove_avx_unaligned_erms`|0.155466|
|`Stepladder.Syntax.Slab.skip`|0.146439|
|`Stepladder.Syntax.Slab.following`|0.132397|
|`evacuate1`|0.102307|
|`Stepladder.Syntax.Slab.close`|0.088265|
|`Stepladder.Syntax.Slab.atom`|0.076229|
|`Stepladder.Syntax.Slab.walk.value`|0.072217|
|`do_user_addr_fault`|0.069208|
|`clear_highpages_kasan_tagged`|0.061184|
|`Stepladder.Syntax.Slab.walk.separator`|0.059178|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.059178|
|`Stepladder.Syntax.Slab.punct`|0.058175|
|`Stepladder.Syntax.Slab.problem`|0.053159|
|`stg_upd_frame_info`|0.051153|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.050150|
|`Stepladder.Syntax.Slab.walk.after`|0.047141|
|`stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StructuralIndex_zdwquoted_info`|0.046138|
|Other source operations|0.651956|
|**Sampled CPU total**|**2.902708**|
|Same-capture wall time|2.903732|
|Wall minus sampled CPU periods|0.001024|

2894 CPU samples; 2301 one-frame stacks; 2 unresolved leaves; 0/2091 Haskell STG addresses captured.

## strict-unboxed

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.478435|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.216650|
|`Stepladder.Syntax.Slab.skip`|0.195587|
|`Stepladder.Syntax.Slab.walk.scalar`|0.176530|
|`__memmove_avx_unaligned_erms`|0.147442|
|`Stepladder.Syntax.Slab.packBuildHandoff`|0.125376|
|`Stepladder.Syntax.Slab.close`|0.110331|
|`Stepladder.Syntax.Slab.following`|0.098295|
|`evacuate1`|0.086259|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.079238|
|`Stepladder.Syntax.Slab.atom`|0.077232|
|`do_user_addr_fault`|0.077232|
|`Stepladder.Syntax.Slab.walk.value`|0.066199|
|`clear_highpages_kasan_tagged`|0.061184|
|`Stepladder.Syntax.Slab.problem`|0.060181|
|`stg_upd_frame_info`|0.053159|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.053159|
|`Stepladder.Syntax.Slab.walk.separator`|0.045135|
|`Stepladder.Syntax.Slab.load`|0.043129|
|`Stepladder.Syntax.Slab.reserve`|0.042126|
|Other source operations|0.719157|
|**Sampled CPU total**|**3.012036**|
|Same-capture wall time|3.013140|
|Wall minus sampled CPU periods|0.001104|

3003 CPU samples; 2403 one-frame stacks; 2 unresolved leaves; 0/2199 Haskell STG addresses captured.

## packed-arithmetic

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.504514|
|`Stepladder.Syntax.Slab.skip`|0.172518|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.170512|
|`Stepladder.Syntax.Slab.walk.scalar`|0.155466|
|`__memmove_avx_unaligned_erms`|0.149448|
|`Stepladder.Syntax.Slab.ensure`|0.128385|
|`Stepladder.Syntax.Slab.advance`|0.119358|
|`Stepladder.Syntax.Slab.following`|0.097292|
|`Stepladder.Syntax.Slab.close`|0.079238|
|`do_user_addr_fault`|0.078235|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.072217|
|`Stepladder.Syntax.Slab.walk.value`|0.068205|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.065196|
|`Stepladder.Syntax.Slab.declaration@42`|0.064193|
|`clear_highpages_kasan_tagged`|0.056169|
|`Stepladder.Syntax.Slab.atom`|0.052156|
|`stg_upd_frame_info`|0.046138|
|`Stepladder.Syntax.Slab.walk.after`|0.044132|
|`stg_gc_noregs`|0.040120|
|`folio_zero_user`|0.039117|
|Other source operations|0.584754|
|**Sampled CPU total**|**2.787362**|
|Same-capture wall time|2.800388|
|Wall minus sampled CPU periods|0.013026|

2779 CPU samples; 2306 one-frame stacks; 1 unresolved leaves; 0/2120 Haskell STG addresses captured.

Configuration: [perf record](https://man7.org/linux/man-pages/man1/perf-record.1.html), [GHC 9.14.2 debug info](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html).
Full compact counters/configuration/audits are in each arm's concise-profile.json; exact Op instructions in precise-hot-instructions.json.
