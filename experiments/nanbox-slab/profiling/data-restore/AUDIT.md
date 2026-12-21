# Capture and resource audit

Author: Carter Schonwald

All 77 full-file executions exited 0: 49 timing/counter runs and four additional captures per executable. All observed outputs reported 3,645,173 entities and a 639,858,192-byte slab. Timing runs reported 639,899,840 live bytes after the accounting GC. These are observed output metrics, not a semantic correctness proof; no tests were run.

| Variant | CPU samples | Haskell-position samples | Haskell stack word captured | Accepted Op | Rejected Op | Accepted Fetch | Out-of-phase samples |
|---|---:|---:|---:|---:|---:|---:|---:|
| original | 2919 | 2246 | 0 | 8075 | 1 | 31078 | 0 |
| packed-table-rescan | 3452 | 2658 | 0 | 9641 | 0 | 29596 | 0 |
| strict-rescan | 3203 | 2390 | 0 | 9661 | 0 | 29799 | 0 |
| strict-table | 2981 | 2102 | 0 | 8115 | 0 | 24968 | 0 |
| strict-arithmetic | 2894 | 2091 | 0 | 8314 | 0 | 26532 | 0 |
| strict-unboxed | 3003 | 2199 | 0 | 8535 | 0 | 25904 | 0 |
| packed-arithmetic | 2779 | 2120 | 0 | 8303 | 0 | 27200 | 0 |

The original Op capture had one invalid/inexact sample, which was excluded. No lost or throttled sample records were observed. All accepted samples were on CPU 2. The Haskell stack-pointer address was outside the captured native-stack memory in every Haskell-position sample. The flame graphs therefore show observed native segments, not full Haskell stacks.

## Cache counters — one separate whole-file run per variant

These are not medians of the seven timing repetitions. Generic cache events are reported by their perf names, not relabelled as L3 events.

| Variant | L1 data loads | L1 data-load misses | Generic cache references | Generic cache misses |
|---|---:|---:|---:|---:|
| original | 8,590,351,117 | 184,526,746 | 630,609,411 | 26,976,878 |
| packed-table-rescan | 10,379,800,850 | 191,137,360 | 598,130,857 | 34,074,335 |
| strict-rescan | 11,272,061,459 | 223,836,779 | 669,875,359 | 42,114,134 |
| strict-table | 9,521,957,175 | 226,089,264 | 617,311,194 | 39,905,711 |
| strict-arithmetic | 9,114,934,929 | 229,113,674 | 662,284,932 | 37,019,285 |
| strict-unboxed | 9,237,272,688 | 150,797,524 | 478,024,302 | 32,734,939 |
| packed-arithmetic | 8,283,155,114 | 186,665,115 | 576,662,299 | 26,588,122 |

## Build and compiler evidence

Five changed-source variants built with Cabal and passed separate Core/STG lint recompiles using the exact library command plus dump/lint flags. No INLINE/INLINABLE pragmas were added. The selected ordinary/table variant was rebuilt after restoring the branch; its .text, .rodata, .data and .debug_line bytes match the measured executable. The full file hashes differ in debug information; the exact measured executables are retained for symbolization. See final-build.json.

| Source variant | Static BuildState allocation sites |
|---|---:|
| strict-rescan | 39 |
| strict-table | 39 |
| strict-arithmetic | 39 |
| strict-unboxed | 17 |
| packed-arithmetic | 51 |

These are static STG sites, not an execution census. On the strict arithmetic comparison, the ordinary ensure/box/atom/close workers contain 1/2/1/1 BuildState allocation sites; unboxed workers contain zero. Seventeen sites remain in the unboxed loader. The measured allocated-byte change is in TIMINGS.md.
