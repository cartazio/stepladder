# Mixed-layout allocation experiment

Author: Carter Schonwald

Question: can the AP214/AP242 decoder collapse entity-specific construction code into small shared layouts without paying for another heap object? These are allocation probes, not a replacement for the semantic STEP loader or writer.

The sorted rows in shapes.txt are (unboxed words, heap slots), indexed from zero. entities.txt records schema, entity and layout index from the corrected EXPRESS audit (policy_delta_v1_20261219T092935NYC_e299ec37a0fc.json). The singleton tag is an additional pointer, never a word. All optionals occupy heap slots. Each call returns a fully initialized immutable object. No mutation after publication; no claim about an incremental builder crossing safepoints. Use only with the tested ABI (GHC 9.14.2, Linux x86-64, tables next to code, nonprofiling).

From experiments/mixed-layout on a variant branch run ./build.sh VARIANT (native, bytes, small, cmm). The test observes physical tags, closure class, counts, ordinal, singleton info identity, every retained child and each word via the RTS headers. Test fixtures use one child repeated in all reference fields, and one word pattern repeated in all unboxed fields. It does not test permutations among same-kind fields or guarantee optimizer behavior on another GHC. The three Haskell generators must reproduce Probe.hs. Tables can be regenerated with python3 tables/generate.py.

To measure, use sibling worktrees ROOT/layout-{native,bytes,small,cmm}. Build each, then run python3 trace.py INPUT.step /tmp/voron.trace on the Voron 2.4r2 AP214 assembly. Supply a fresh trace path. Run python3 compare.py ROOT /tmp/voron.trace /tmp/new-results.json with PERF and PROBE_CPU set as needed. Timings are in-memory replay of the simple record order only; the input extractor does not interpret complex records. The ring forces escape while bounding retention. Do not infer an end-to-end speedup; compare semantic load/save and canonical reread before adoption.

## Actual typed loader

The newer [direct incremental loader](direct/direct_loader_v2_20261219T170326NYC_26c5a9e4456b.md) is a separate,
reproducible end-to-end experiment. Its generator, input and output sources,
semantic/GC tests, benchmark driver and measured results are checked in.
