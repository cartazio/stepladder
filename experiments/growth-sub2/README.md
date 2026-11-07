# Sub-two geometric growth comparison, 2026-11-07

Author: Carter Schonwald

Workload: whole STEP file -> token tape -> generic Core -> saved STEP.
These are combined elapsed times, not semantic CAD-model loading or separate
save times. GHC 9.14.1 -O2 -g2, RTS -s, WSL Ubuntu-26.04 Linux-local files.
Same storable buffers, initial capacity 16, chunked copies, and finalization
as the wide sweep. Noninteger factors use floor (factor * capacity), with
Double arithmetic. One warmup per file, forward/reverse candidate orders.

| Factor | Voron seconds | Scania seconds |
|---|---|---|
| 1.25 | 11.19, 11.36 | 16.99, 17.73 |
| 1.5 | 11.21, 11.59 | 17.97, 17.26 |
| 1.6 | 11.54, 11.43 | 17.53, 18.02 |
| 1.7 | 11.34, 11.08 | 17.23, 17.36 |
| 1.8 | 11.55, 11.69 | 18.75, 18.03 |
| 1.9 | 11.77, 11.30 | 17.11, 17.48 |
| 2 | 11.07, 11.76 | 18.00, 17.33 |

Voron input: 241,522,213 bytes; Scania: 374,345,560 bytes. Raw logs retain
allocation, sampled maximum live heap, peak RSS, and GC pauses. The lowest
observed Voron mean was 1.7; Scania means tie at 1.7 and 1.9. Two runs do not
establish a statistically reliable speed winner. Memory effects depend on
the capacity sequence and input size, not monotonically on the multiplier.
No production growth-policy change is selected from these timings.

Harness c44a713, production source 5d25799. Full run directory:
/home/carter/stepladder-growth-ryIgworv. Process exited 0; each of 28 saved
outputs compared byte-for-byte to its reference. Input, source, and candidate
checksums passed. Output manifests refer to the reused result.step; historical
outputs are not individually retained. Candidate executables remain in the
full Linux run directory. See tools/Compare-CadGrowth.sh, third argument sub2.
