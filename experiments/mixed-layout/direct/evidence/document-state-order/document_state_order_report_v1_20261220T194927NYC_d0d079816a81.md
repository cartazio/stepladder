# Document constructor-priority experiment

Author: Carter Schonwald

Branch: `experiment/document-state-order`; parent: `f49933c`.

## Change and actual binary check

Only the declaration order of the 21 `Document` constructors changed, in the source and the generator's exact copied source. Constructor fields, case-arm bodies, effects and immutable entity representation are unchanged. No INLINE or INLINABLE pragmas were added.

This is an importance-first ordering, not a claimed exact census of all states. Existing ticky data showed 36,169,423 Structure.transition entries versus 54,462,665 recognize entries; that informed prioritizing parameter dispatch but does not rank every state.

The binary checker reads all 21 constructor info-table ordinals and actual entry instructions in both non-PIE x86-64 executables. The new direct pointer tags are:

| Constructor | Old pointer tag | New pointer tag |
|---|---:|---:|
| SimpleParameters | 7 | 1 |
| ComplexParameters | 7 | 2 |
| RecordOpen | 7 | 3 |
| Entities | 6 | 4 |
| EntityEquals | 7 | 5 |
| EntityBody | 7 | 6 |

The actual recognize jump table dispatches these six directly. Tag 7 still untags the closure, reads the info-table constructor ordinal and takes the secondary jump table. The exported tags and dispatch JSON contain machine-code evidence.

## Full Voron results

241,522,213 input bytes; 3,645,173 entities. Before/after are normal `-O2 -g2`, no `-prof` (`rts_v`). Historical original is the retained normal `-O2 -g1` executable, explicitly not rebuilt. Original uses the original generated entity datatypes; before and after use the same immutable native mixed word/reference constructors and shared saturated handoffs.

Six blocked repetitions per arm, eighteen loads total. Only the loader is pinned to CPU 2. Four user-mode hardware counters run together at 100%; zero CPU migrations and zero major faults. Separate preflights load, save, reread and reproduce identical canonical output hashes for every arm.

| Metric (median) | Original | Before | Ordered |
|---|---:|---:|---:|
| Load seconds | 5.911346 | 5.276612 | 5.266626 |
| Instructions | 62,087,020,872 | 55,633,567,484 | 55,252,865,666 |
| Branches | 14,386,865,035 | 13,041,395,954 | 12,990,623,406 |
| Branch misses | 53,967,664 | 43,213,570 | 42,601,930 |
| Allocated bytes | 14,289,342,896 | 13,410,057,024 | 13,410,057,024 |
| GC copied bytes | 2,426,439,440 | 1,591,168,464 | 1,591,168,464 |
| Live bytes after GC | 720,901,288 | 662,730,128 | 662,730,128 |

Ordered/before ratio-of-medians: time -0.189%; instructions -0.684%; branch misses -1.415%.
**Elapsed time is not a demonstrated improvement:** three faster paired blocks and three slower; paired median time difference 0.494%. Instruction counts decrease in all six pairs, as do branch misses. Allocation, copied bytes and final residency are unchanged. The ordered/original median time difference (-10.906%) mostly predates this change and must not be credited to constructor order.

## Randomization and sampling

The order seed is 269373182831637293778902553803768298677, sampled from OS randomness using secrets.randbits(128), replayed through Python random.Random (MT19937). A shuffled base permutation and randomized rotations of it and its reversal give every arm two occurrences at each position. The manifest records exact order and binary/input/output hashes.

Separate randomized IBS captures were completed for all three arms: Op `ibs_op/cnt_ctl=1/ -c 4194304`; Fetch `ibs_fetch/rand_en=1/ -c 262144`. The audits check raw hardware randomization evidence and phase bounds, excluding invalid Op RIPs. Accepted samples: original 13,960 Op / 53,837 Fetch; before 12,299 / 50,660; ordered 12,199 / 50,805. No lost or throttled records, no accepted samples outside the load phase. These samples are not used as instruction time or state-entry counts.

## Verification

Full cabal build with actual command lines checked for final `-O2 -g2`, no profiling. Suites PASS: ap214-native-generation, ap214-native-laws, ap214-native-stress, ap214-shared-handoffs, internal-laws. Internal laws include chunk partitions, escaped strings, malformed inputs and 65,793 exhaustive short-byte inputs. Regeneration check and git diff --check passed.

All raw timing rows, IBS audits, constructor/dispatch proofs, build commands and test logs are exported alongside the source files. Large raw IBS files and the measured ordered executable are in the external artifact bundle, not Git. Canonical STEP outputs are represented by verified hashes rather than duplicated in the archive.
