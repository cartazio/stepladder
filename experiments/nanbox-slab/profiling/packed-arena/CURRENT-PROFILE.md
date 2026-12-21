# Packed stack and arena: observed native CPU profiles

Author: Carter Schonwald

CPU seconds below are recorded-period-weighted sampled leaf time. The separate randomized stat runs supply workload timings.
Source labels use each frozen Slab.hs snapshot; raw enclosing Enum/renderRecord labels are not treated as actual hot function identities.
No builds, tests, or recordings were run by this analysis script.

## original

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.371113|
|`Stepladder.Syntax.Slab.walk.scalar`|0.273821|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.188566|
|`Stepladder.Syntax.Slab.skip`|0.170512|
|`Stepladder.Syntax.Slab.following`|0.144433|
|`__memmove_avx_unaligned_erms`|0.134403|
|`Stepladder.Syntax.Slab.ensure`|0.129388|
|`Stepladder.Syntax.Slab.logical.control_scan [Cmm+assembly]`|0.126379|
|`Stepladder.Syntax.Slab.close`|0.108325|
|`do_user_addr_fault`|0.099298|
|`Stepladder.Syntax.Slab.advance`|0.099298|
|`Stepladder.Syntax.Slab.walk.value`|0.079238|
|`Stepladder.Syntax.Slab.atom`|0.074223|
|`stg_upd_frame_info`|0.070211|
|`clear_highpages_kasan_tagged`|0.060181|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.059178|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.056169|
|`Stepladder.Syntax.Slab.declaration@41`|0.051153|
|`stg_gc_noregs`|0.046138|
|`Stepladder.Syntax.Slab.punct`|0.042126|
|Other source operations|0.766299|
|**Sampled CPU total**|**3.150451**|
|Same-capture wall time|3.151302|
|Wall minus sampled CPU periods|0.000851|

3141 CPU samples; 2625 one-frame stacks; 6 unresolved leaves; 0/2389 Haskell STG addresses captured.

## current-best

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.268806|
|`Stepladder.Syntax.Slab.walk.scalar`|0.222668|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.190572|
|`Stepladder.Syntax.Slab.skip`|0.164493|
|`__memmove_avx_unaligned_erms`|0.154463|
|`Stepladder.Syntax.Slab.following`|0.152457|
|`evacuate1`|0.090271|
|`do_user_addr_fault`|0.082247|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.081244|
|`Stepladder.Syntax.Slab.close`|0.080241|
|`Stepladder.Syntax.Slab.atom`|0.077232|
|`Stepladder.Syntax.Slab.walk.value`|0.071214|
|`Stepladder.Syntax.Slab.walk.after`|0.071214|
|`Stepladder.Syntax.Slab.problem`|0.063190|
|`Stepladder.Syntax.Slab.byteMember`|0.062187|
|`clear_highpages_kasan_tagged`|0.056169|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.056169|
|`Stepladder.Syntax.Slab.walk.separator`|0.056169|
|`Stepladder.Syntax.Slab.punct`|0.053159|
|`stg_gc_noregs`|0.044132|
|Other source operations|0.697091|
|**Sampled CPU total**|**2.795386**|
|Same-capture wall time|2.796032|
|Wall minus sampled CPU periods|0.000646|

2787 CPU samples; 2175 one-frame stacks; 1 unresolved leaves; 0/1964 Haskell STG addresses captured.

## packed-table

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.337011|
|`Stepladder.Syntax.Slab.walk.scalar`|0.244734|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.221665|
|`Stepladder.Syntax.Slab.skip`|0.183551|
|`Stepladder.Syntax.Slab.following`|0.159478|
|`__memmove_avx_unaligned_erms`|0.158475|
|`do_user_addr_fault`|0.106319|
|`Stepladder.Syntax.Slab.advance`|0.106319|
|`Stepladder.Syntax.Slab.ensure`|0.106319|
|`Stepladder.Syntax.Slab.close`|0.090271|
|`clear_highpages_kasan_tagged`|0.082247|
|`Stepladder.Syntax.Slab.byteMember`|0.075226|
|`Stepladder.Syntax.Slab.atom`|0.075226|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.073220|
|`Stepladder.Syntax.Slab.walk.value`|0.071214|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.064193|
|`Stepladder.Syntax.Slab.walk.separator`|0.063190|
|`Stepladder.Syntax.Slab.declaration@43`|0.054162|
|`stg_gc_noregs`|0.054162|
|`stg_upd_frame_info`|0.052156|
|Other source operations|0.800401|
|**Sampled CPU total**|**3.179539**|
|Same-capture wall time|3.180621|
|Wall minus sampled CPU periods|0.001082|

3170 CPU samples; 2606 one-frame stacks; 2 unresolved leaves; 0/2311 Haskell STG addresses captured.

## half-arena

|Source operation|Sampled CPU seconds|
|---|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.326981|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.213641|
|`Stepladder.Syntax.Slab.skip`|0.180542|
|`Stepladder.Syntax.Slab.walk.scalar`|0.163490|
|`Stepladder.Syntax.Slab.following`|0.139418|
|`__memmove_avx_unaligned_erms`|0.136409|
|`Stepladder.Syntax.Slab.close`|0.125376|
|`Stepladder.Syntax.Slab.ensure`|0.118355|
|`Stepladder.Syntax.Slab.advance`|0.117352|
|`Stepladder.Syntax.Slab.walk.after`|0.084253|
|`Stepladder.Internal.Decimal_decodeRealText_info`|0.080241|
|`do_user_addr_fault`|0.064193|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.064193|
|`clear_highpages_kasan_tagged`|0.063190|
|`Stepladder.Syntax.Slab.byteMember`|0.063190|
|`Stepladder.Syntax.Slab.atom`|0.056169|
|`Stepladder.Syntax.Slab.walk.value`|0.055165|
|`stg_upd_frame_info`|0.054162|
|`Stepladder.Syntax.Slab.punct`|0.051153|
|`stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StructuralIndex_comment_info`|0.044132|
|Other source operations|0.640923|
|**Sampled CPU total**|**2.842528**|
|Same-capture wall time|2.843930|
|Wall minus sampled CPU periods|0.001403|

2834 CPU samples; 2388 one-frame stacks; 2 unresolved leaves; 0/2160 Haskell STG addresses captured.

Configuration: [perf record](https://man7.org/linux/man-pages/man1/perf-record.1.html), [GHC 9.14.2 debug info](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html).
Full compact counters/configuration/audits are in each arm's concise-profile.json; exact Op instructions in precise-hot-instructions.json.
