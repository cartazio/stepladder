# Geometric growth comparison, 2026-11-07

Author: Carter Schonwald

Workload: whole STEP file read, token tape, generic Core construction, and
Builder save to disk. **Not semantic CAD-model load/save.** Combined process
elapsed time includes reading, parsing, construction, writing, and GC.
Normal GHC 9.14.1 -O2 -g2 executable with RTS -s; WSL Ubuntu-26.04,
Linux-local files. One warmup per input, then forward/reverse candidate order.
Two observations per candidate are not confidence intervals.

Source base: 5d25799; harness: c8524c5, tools/Compare-CadGrowth.sh.
All candidates use storable buffers starting at 16, 32 KiB chunked copies,
and ownership-transfer finalization retaining spare capacity. Only the growth
expression differs. Phi and e use Double constants with floor/ceiling.

| Growth | Voron seconds (two runs) | Scania seconds (two runs) |
|---|---|---|
| 2 | 11.33, 11.16 | 17.24, 18.04 |
| phi floor | 11.22, 11.48 | 17.79, 17.72 |
| phi ceiling | 11.19, 11.63 | 17.62, 18.27 |
| e floor | 11.21, 11.55 | 17.09, 17.23 |
| e ceiling | 11.81, 12.10 | 17.87, 17.34 |
| 3 | 12.18, 11.37 | 17.96, 18.22 |

Raw .time and .log files retain elapsed time, peak RSS, allocations, sampled
maximum live heap, and GC statistics. Sampled live heap is not peak RSS.
Voron input: 241,522,213 bytes. Scania input: 374,345,560 bytes.

The harness completed with exit 0: every output compared byte-for-byte with
its baseline save; source, input, and candidate checksums passed. The full
run remains at /home/carter/stepladder-growth-bmAl9sZ1 in Ubuntu-26.04.
Output checksums name result.step, which the harness reuses after checking
each run; historical output files are not separately retained. Binary hashes
refer to the binaries retained in that full run directory.

No policy selected from this sweep. A denser sub-2 sweep was requested next.
