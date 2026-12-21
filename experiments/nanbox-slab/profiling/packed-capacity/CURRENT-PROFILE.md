# Packed stack and arena: observed native CPU profiles

Author: Carter Schonwald

CPU seconds below are recorded-period-weighted sampled leaf time. The separate randomized stat runs supply workload timings.
Source labels use each frozen Slab.hs snapshot; raw enclosing Enum/renderRecord labels are not treated as actual hot function identities.
No builds, tests, or recordings were run by this analysis script.

## original

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.364092|
|`Stepladder.Syntax.Slab.walk.scalar`|0.244734|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.212638|
|`Stepladder.Syntax.Slab.skip`|0.169509|
|`__memmove_avx_unaligned_erms`|0.147442|
|`do_user_addr_fault`|0.128385|
|`Stepladder.Syntax.Slab.ensure`|0.117352|
|`Stepladder.Syntax.Slab.following`|0.114343|
|`clear_highpages_kasan_tagged`|0.109328|
|`Stepladder.Syntax.Slab.advance`|0.106319|
|`Stepladder.Syntax.Slab.logical.control_scan [Cmm+assembly]`|0.105316|
|`Stepladder.Syntax.Slab.close`|0.103310|
|`Stepladder.Syntax.Slab.walk.value`|0.066199|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.066199|
|`stg_upd_frame_info`|0.063190|
|`Stepladder.Syntax.Slab.declaration@41`|0.062187|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.055165|
|`Stepladder.Syntax.Slab.atom`|0.053159|
|`Stepladder.Syntax.Slab.walk.after`|0.042126|
|`stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StructuralIndex_zdwquoted_info`|0.039117|
|Other source operations|0.709127|
|**Sampled CPU total**|**3.079238**|
|Same-capture wall time|3.079741|
|Wall minus sampled CPU periods|0.000504|

3070 CPU samples; 2486 one-frame stacks; 4 unresolved leaves; 0/2255 Haskell STG addresses captured.

## packed-half

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.299900|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.219659|
|`Stepladder.Syntax.Slab.skip`|0.186560|
|`Stepladder.Syntax.Slab.walk.scalar`|0.138415|
|`__memmove_avx_unaligned_erms`|0.131394|
|`Stepladder.Syntax.Slab.ensure`|0.126379|
|`Stepladder.Syntax.Slab.close`|0.104313|
|`Stepladder.Syntax.Slab.advance`|0.097292|
|`Stepladder.Syntax.Slab.following`|0.088265|
|`clear_highpages_kasan_tagged`|0.076229|
|`Stepladder.Syntax.Slab.walk.after`|0.074223|
|`Stepladder.Syntax.Slab.byteMember`|0.072217|
|`do_user_addr_fault`|0.067202|
|`Stepladder.Syntax.Slab.atom`|0.060181|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.058175|
|`Stepladder.Syntax.Slab.walk.value`|0.052156|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.051153|
|`stg_upd_frame_info`|0.040120|
|`stg_gc_noregs`|0.038114|
|`stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StructuralIndex_zdwquoted_info`|0.038114|
|Other source operations|0.601805|
|**Sampled CPU total**|**2.621866**|
|Same-capture wall time|2.659741|
|Wall minus sampled CPU periods|0.037875|

2614 CPU samples; 2153 one-frame stacks; 4 unresolved leaves; 0/1948 Haskell STG addresses captured.

## packed-1x

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.321966|
|`Stepladder.Syntax.Slab.skip`|0.193581|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.179539|
|`Stepladder.Syntax.Slab.walk.scalar`|0.151454|
|`__memmove_avx_unaligned_erms`|0.128385|
|`Stepladder.Syntax.Slab.following`|0.115346|
|`Stepladder.Syntax.Slab.close`|0.111334|
|`Stepladder.Syntax.Slab.ensure`|0.104313|
|`Stepladder.Syntax.Slab.advance`|0.098295|
|`clear_highpages_kasan_tagged`|0.081244|
|`do_user_addr_fault`|0.074223|
|`Stepladder.Syntax.Slab.walk.after`|0.071214|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.062187|
|`Stepladder.Syntax.Slab.atom`|0.060181|
|`Stepladder.Syntax.Slab.walk.value`|0.056169|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.055165|
|`Stepladder.Syntax.Slab.byteMember`|0.051153|
|`stg_upd_frame_info`|0.047141|
|`stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StructuralIndex_comment_info`|0.042126|
|`Stepladder.Syntax.Slab.magnitude`|0.040120|
|Other source operations|0.604814|
|**Sampled CPU total**|**2.649950**|
|Same-capture wall time|2.651276|
|Wall minus sampled CPU periods|0.001326|

2642 CPU samples; 2187 one-frame stacks; 3 unresolved leaves; 0/1938 Haskell STG addresses captured.

## packed-2x

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.305918|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.182548|
|`Stepladder.Syntax.Slab.skip`|0.181545|
|`Stepladder.Syntax.Slab.walk.scalar`|0.158475|
|`__memmove_avx_unaligned_erms`|0.129388|
|`Stepladder.Syntax.Slab.ensure`|0.127382|
|`do_user_addr_fault`|0.124373|
|`Stepladder.Syntax.Slab.following`|0.119358|
|`clear_highpages_kasan_tagged`|0.101304|
|`Stepladder.Syntax.Slab.advance`|0.090271|
|`Stepladder.Syntax.Slab.close`|0.089268|
|`Stepladder.Syntax.Slab.walk.after`|0.067202|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.062187|
|`Stepladder.Syntax.Slab.byteMember`|0.060181|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.052156|
|`Stepladder.Syntax.Slab.atom`|0.052156|
|`stg_upd_frame_info`|0.050150|
|`Stepladder.Syntax.Slab.walk.value`|0.047141|
|`stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StructuralIndex_zdwquoted_info`|0.041123|
|`stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StructuralIndex_comment_info`|0.040120|
|Other source operations|0.646941|
|**Sampled CPU total**|**2.729187**|
|Same-capture wall time|2.729834|
|Wall minus sampled CPU periods|0.000646|

2721 CPU samples; 2164 one-frame stacks; 4 unresolved leaves; 0/1930 Haskell STG addresses captured.

## packed-3x

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.315948|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.199599|
|`Stepladder.Syntax.Slab.skip`|0.190572|
|`Stepladder.Syntax.Slab.walk.scalar`|0.186560|
|`Stepladder.Syntax.Slab.following`|0.137412|
|`Stepladder.Syntax.Slab.ensure`|0.124373|
|`Stepladder.Syntax.Slab.close`|0.107322|
|`Stepladder.Syntax.Slab.advance`|0.101304|
|`Stepladder.Syntax.Slab.walk.after`|0.099298|
|`do_user_addr_fault`|0.087262|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.076229|
|`Stepladder.Syntax.Slab.atom`|0.073220|
|`__memmove_avx_unaligned_erms`|0.061184|
|`clear_highpages_kasan_tagged`|0.060181|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.059178|
|`stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StructuralIndex_zdwquoted_info`|0.053159|
|`Stepladder.Syntax.Slab.byteMember`|0.053159|
|`Stepladder.Syntax.Slab.walk.value`|0.051153|
|`stg_upd_frame_info`|0.043129|
|`Stepladder.Syntax.Slab.magnitude`|0.039117|
|Other source operations|0.660983|
|**Sampled CPU total**|**2.780341**|
|Same-capture wall time|2.781435|
|Wall minus sampled CPU periods|0.001094|

2772 CPU samples; 2365 one-frame stacks; 2 unresolved leaves; 0/2134 Haskell STG addresses captured.

Configuration: [perf record](https://man7.org/linux/man-pages/man1/perf-record.1.html), [GHC 9.14.2 debug info](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html).
Full compact counters/configuration/audits are in each arm's concise-profile.json; exact Op instructions in precise-hot-instructions.json.
