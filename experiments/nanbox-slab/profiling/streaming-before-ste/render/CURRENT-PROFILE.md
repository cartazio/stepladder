# Streaming slab: current bottleneck

Author: Carter Schonwald

**The bottleneck is now the mutator’s repeated token/scalar scans and packed state/arena operations—not GC.** The source module accounts for 60.90% of sampled CPU; numeric conversion another 7.68%. Memory growth/final copies and their page faults are the next concrete costs.

## Randomized comparison

Four balanced paired blocks; order SC,SC,CS,CS sampled using OS seed 17977485441820809980 and Python random.Random. Same full Voron, same admitted valid-input packed-syntax workload; no schema-validation or tests. This baseline is commit aa3d9e4, not the original schema-typed loader.

|Metric|Previous packed slab|Streaming packed slab|
|---|---:|---:|
|Median load seconds|4.1233908785|3.0763041949999996|
|Allocation bytes|15855559424.0|15652884904.0|
|GC-copied bytes|5111942744.0|1136512.0|
|Median GC elapsed milliseconds|1749.5582685|7.5210605|
|Word-array bytes|670101520.0|670101520.0|
|Pool bytes|67954986.0|67954986.0|

Ratio of median times **1.340372×**. GC copy traffic collapses from 5.112GB to 1.137MB while total allocations remain 15.653GB. Allocation traffic is still real work; its byte attribution belongs to the separate ticky result. The saved output uses different object placement/root offset, so matching counts/sizes is not a byte-equality claim.

## Actual hot work, not misleading enclosing labels

The raw perf report’s unresolved offsets were resolved using actual sampled virtual addresses, bounded ELF symbols and DWARF. GHC’s enclosing debug-region names `renderRecord_info` and `EnumFrame.enumFromThen/enumFromTo` span scanner/build code here. **They do not mean rendering or list enumeration is consuming that time.** The following table partitions sampled leaf time by the source definition containing its DWARF line. Raw names and source/IP evidence remain in the detailed data.

CPU-clock capture:3,189 accepted samples,3.198595701 sampled CPU seconds; capture wall3.199387534s. These are period-weighted CPU estimates, not direct per-function timers; timing medians come from the separate unstacked stat runs.

|Source-attributed operation|CPU seconds|Share|
|---|---:|---:|
|`Stepladder.Syntax.Slab.tokenEnd`|0.317954|9.940%|
|`Stepladder.Syntax.Slab.walk.scalar`|0.305918|9.564%|
|`Stepladder.Internal.Decimal_$wdecodeReal_info`|0.198596|6.209%|
|`do_user_addr_fault`|0.165496|5.174%|
|`Stepladder.Syntax.Slab.skip`|0.155466|4.860%|
|`__memmove_avx_unaligned_erms`|0.154463|4.829%|
|`Stepladder.Syntax.Slab.magnitude`|0.146439|4.578%|
|`Stepladder.Syntax.Slab.reserve`|0.140421|4.390%|
|`Stepladder.Syntax.Slab.following`|0.109328|3.418%|
|`clear_highpages_kasan_tagged`|0.100301|3.136%|
|`Stepladder.Syntax.Slab.walk.after`|0.095286|2.979%|
|`Stepladder.Syntax.Slab.close`|0.090271|2.822%|
|`Stepladder.Syntax.Slab.walk.value`|0.084253|2.634%|
|`Stepladder.Syntax.Slab.atom`|0.070211|2.195%|
|`Stepladder.Syntax.Slab.logical`|0.068205|2.132%|
|`Stepladder.Internal.Label_$wdecimalLabel#_info`|0.060181|1.881%|
|`Stepladder.Syntax.Slab.walk.separator`|0.053159|1.662%|
|`Stepladder.Syntax.Slab.box`|0.051153|1.599%|
|`stepladderzm0zi1zi0zi0zminplacezmsyntaxzmslab_StructuralIndex_comment_info`|0.048144|1.505%|
|`stg_upd_frame_info`|0.044132|1.380%|

|Module/bucket|CPU seconds|Share|
|---|---:|---:|
|Stepladder.Syntax.Slab|1.947843|60.897%|
|Native/unclassified in [kernel.kallsyms]|0.424273|13.264%|
|Stepladder.Internal.Decimal|0.245737|7.683%|
|Native/unclassified in libc.so.6|0.178536|5.582%|
|Native/unclassified in step-slab|0.147442|4.610%|
|StructuralIndex|0.073220|2.289%|
|GHC.Internal.Bignum.Integer|0.065196|2.038%|
|Stepladder.Internal.Label|0.060181|1.881%|
|Native/unclassified in libgmp.so.10.5.0|0.022066|0.690%|
|GHC.Internal.Bignum.BigNat|0.012036|0.376%|

Definitions in the captured `Slab-profiled.hs`:

-106–125 `tokenEnd`: byte-at-a-time scan with physical-control/delimiter tests.
-60–85 `skip`,96–104 `following/punct`: trivia scanning and new strict BuildState cursor.
-127–150 `logical/magnitude`: slice/control scan and integer-bound/label handling.
-268–295 `walk.scalar`: token-end, source-span classification, numeric conversion, then append.
-198–205 `reserve`: header/offset checks, capacity check/growth and array write.
-209–232 `close`: packed frame read, live pending-suffix copy into words and push reference.
-344–364 `walk.after`: grammar-frame dispatch.

## Growth/final copy and page-fault attribution

Total libc memmove leaf time is**0.154463s**. Its recovered native caller identifies these actual copy sites. The kernel column charges separate kernel-leaf samples whose recovered user caller is that same copy site; it does not double-count the user leaf column.

|Copy site|Recorded caller PC|User memcpy CPU s|Kernel CPU under same copy caller|
|---|---|---:|---:|
|Word arena growth, reserve/ensure|0x41b7bb|0.078235|0.199599|
|Final word-array freeze prefix|0x424460|0.049147|0.122367|
|Final byte-pool freeze prefix|0x4244e6|0.004012|0 observed samples|
|Close pending slots into word arena|0x41bd2d|0.010030|0.037111|

Thus growth copy+its kernel work is about**0.277833s (8.69%)**; final word+pool copies plus their observed kernel work about**0.175527s (5.49%)**. These are attributed CPU sample totals, not a separately instrumented growth/freeze phase. Atom copies and small pending-stack growth account for the remaining memcpy samples.

All kernel leaf time is**0.424273s/13.26%**, including `do_user_addr_fault`0.165496s, page clearing0.100301s, spin-unlock0.040120s, and other VM paths. An additional0.031093s of kernel samples returns directly to the reserve store rather than memcpy. The evidence says first-touch/VM cost, not major disk faults.

Perf records adjusted caller PCs at return-address minus1. Every listed memcpy call was checked by disassembling the5-byte direct call at recorded-PC minus4; all target`memcpy@plt`. See `copy-callsite-disassembly.txt`.

## Precise current instruction sites

Use `instructions/hot-instructions-anchored.json`, not the initial plain-objdump artifact. Actual Op samples:

|Instruction/site|IP|Accepted Op samples|
|---|---|---:|
|tokenEnd byte load|0x413b3b|111|
|tokenEnd heap-limit comparison|0x413b17|73|
|tokenEnd end/bounds comparison|0x413b20|64|
|tokenEnd next-position arithmetic|0x413c74|58|
|tokenEnd byte expansion|0x413c53|55|
|tokenEnd physical-control comparison|0x413b3f|52|

These are precise operation sample counts, not time or exact execution counts. The token loop reserves16bytes for a potential result and rolls that reservation back along the continuation path; a per-iteration heap check is not16retained bytes per byte scanned.

## Audits and actual stacks

-CPU-clock997Hz; DWARF32KiB requested; CLOCK_MONOTONIC.3,189 samples;none outside load;no loss/throttle records.
-IBS Op:9,098/9,098 accepted;PMU13/config0x80000;period4,194,304;`cnt_ctl=1`;all 128 low-7 counter values observed.
-IBS Fetch:31,970/31,970 accepted;PMU12/config0x200000000000000;period262,144;`rand_en=1`.
-All samples CPU2. IBS includes kernel+user; stat hardware events are user-only.
-2,534/3,189 stacks have one frame;only 3 unresolved leaf symbols.
-**0/2,320 source-attributed Haskell samples captured STG RBP-addressed memory.** No complete Haskell logical stack claim. Native memcpy callers and kernel/user fault transitions were recovered and provide the limited attribution above.

## Compact files to track

-`concise-profile.json` — module/source-operation table, caller attribution, exact instruction points, compact audits and stack evidence.
-`source-operation-times.csv`, `module-times.csv`.
-`streaming-source-flame.svg`, `source-time.speedscope.json` — corrected source-labeled observed stacks.
-`Slab-profiled.hs` — exact source snapshot; hash in concise-profile.json.
-`instructions/hot-instructions-anchored.json`.
-`copy-callsite-disassembly.txt`.

Raw-name output in`time/`is retained for audit, but its enclosing Enum/renderRecord names must not be presented as real workload function identities. Full raw data/capture exports are separate from the compact Git-tracked report.

[perf-record configuration](https://man7.org/linux/man-pages/man1/perf-record.1.html), [perf-stat gating/accounting](https://man7.org/linux/man-pages/man1/perf-stat.1.html), [GHC9.14.2 debugging levels](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html). Current binary SHA3-256:`e338b81b2fc66455f1509378e0edf48c59e434c038748d5510fed86c9cc8541f`. No tests, source edits, or extra recordings were performed by this analysis pass.
