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

## Native construction control

One component, two source choices. The default (`-f-native-immutable`) allocates
before parsing, writes one field at a time and seals. With
`-fnative-immutable`, the same decoder actions finish with
`pure (Domain.X field1 ... fieldN)`. These are the existing strict bidirectional
pattern builders over Native records, **not** stock domain types. This compares
the two generated programs including GHC's treatment of their continuations,
not the isolated cost of a store.

Only `Stepladder.AP214.Events` varies. Its incremental file moved unchanged from
the previous snapshot to `direct/generated/incremental/Stepladder/AP214/Events.hs`;
the immutable file is the pinned `direct/input/Stepladder/AP214/Events.hs`.
Both use the common `direct/generated` tree *first*. The generator test rejects
an old shared Events file that would mask this switch. The tag reader and
stress-test primitives are still linked; the immutable parser never calls the
initialization primitives.

From the repository root, with GHC 9.14.2, Cabal, Python 3.11+, GNU binutils
and Linux perf on x86-64 (nonprofiling RTS, tables next to code):

```sh
# Ordinary Cabal usage; omit the flag to get incremental initialization.
cabal run exe:ap214-native-generate
cabal build -fnative-immutable exe:ap214-native
cabal test -fnative-immutable test:ap214-native-laws test:ap214-native-generation test:ap214-native-stress

# Reproduce the comparison. Keep both builds; use new output directories.
# Set VORON to the full Voron_2.4r2_Assembly.step path in your environment.
experiments/mixed-layout/direct/build-control.sh incremental
experiments/mixed-layout/direct/build-control.sh immutable
python3 experiments/mixed-layout/direct/audit-native.py dist-native-audit
python3 experiments/mixed-layout/direct/compare-native.py "$VORON" dist-voron-control

# Diagnostics only. Never time the hardware-breakpoint or ticky processes.
experiments/mixed-layout/direct/build-control.sh incremental ticky
experiments/mixed-layout/direct/build-control.sh immutable ticky
python3 experiments/mixed-layout/direct/pap-native.py ticky "$VORON" dist-ticky-results
python3 experiments/mixed-layout/direct/pap-native.py sample "$VORON" dist-voron-paps
```

`CPU` defaults to 2 and `PERF` to perf on PATH. The comparison checks the
input digest and both canonical outputs, then runs eight alternating-order
pairs on a single CPU. Phase counters cover the strict file read and full
semantic load, excluding the post-load accounting collection. All trials
are retained. The stress suite tests the shared low-level initialization
primitives in both plans; the semantic suite exercises the selected parser.

### Voron 2.4r2 assembly: Native vs Native

Incremental saved **250,000,712 allocated bytes** on every load, but won
only five of eight timed pairs. Median paired time (immutable − incremental)
was +30 ms, ranging from −255 to +244 ms. This is not convincing evidence
that mutation makes the loader faster. Retained size was identical.

Ryzen 9 5950X, CPU 2, GHC 9.14.2, perf 7.3.8, default RTS sizing. The
[16 loads](direct/evidence/native-control/perf/comparison.json) read
241,522,213 bytes and built 3,645,173 typed entities each. Both writers
produced identical bytes matching the stock canonical output; each passed
the separate canonical reread/write check. Medians by build:

| Load metric | Incremental | Immutable |
|---|---:|---:|
| Elapsed (s) | 5.413 | 5.472 |
| GC elapsed (s) | 0.783 | 0.808 |
| Allocated (bytes) | 14,057,901,472 | 14,307,902,184 |
| Copied during load (bytes) | 1,592,696,040 | 1,593,252,720 |
| Live after GC (bytes) | 662,730,128 | 662,730,128 |
| Collections (major) | 3,229 (2) | 3,286 (2) |
| User cycles (billions) | 23.947 | 24.245 |
| User instructions (billions) | 58.126 | 58.463 |
| User branches (billions) | 13.591 | 13.666 |
| User branch misses (millions) | 43.387 | 42.855 |
| Minor / major faults | 108,479 / 0 | 108,479 / 0 |

The [object and Cmm audit](direct/evidence/native-control/static/static.json)
found byte-identical unlinked `.text` for Layout, Slots, AP214, Encode,
EventDecoder and Stream. Immutable Events has no ticket, store or seal
calls. Its `.text` is 22% smaller (1,305,658 vs 1,677,202 bytes) but has
5,353 vs 3,673 static heap bumps. Those are sites, not execution counts.

**Why count PAPs separately?** The actual dispatch continuation takes
`[value remaining void]`. In the [immutable STG](direct/evidence/native-control/static/immutable.point.stg),
the last CartesianPoint continuation builds one `S2` from the stamp, label
and raw array, then calls `next point input` (`stg_ap_pp_fast`). The
[incremental STG](direct/evidence/native-control/static/incremental.point.stg)
opens one `S2` first and ends with `next point input void#`
(`stg_ap_ppv_fast`). Both have two field continuations. The state token
takes no payload space but counts towards saturation. The point decoder's
own Cmm reserves 80 bytes immutable vs 88 incremental, **excluding** the
PAP allocated by the RTS on underapplication.

* [Hardware execute breakpoints](direct/evidence/native-control/pap) on
  the normal loaders counted 16,253,460 incremental vs 19,604,935 immutable
  entries into `stg_PAP_apply` during load. Sampling the target info pointer
  every 4,001 hits mapped 0/4,061 vs 901/4,899 to `Dispatch.hs:2777`.
  That line covers the shared event dispatch, not one particular entity.
* [Separate ticky builds](direct/evidence/native-control/ticky) counted
  16,287,175 vs 20,175,811 PAP **allocations** over the whole process.
  Extra bytes by class: PAP 159,842,728; thunk 49,645,576; function
  37,924,520; constructor 2,587,872. The sum is within 16 bytes of the
  normal load delta. It is not a per-site attribution.

The next isolation test is to keep immutable construction and explicitly
saturate the terminal state-token handoff. The current comparison changes
both construction order and the compiled calling convention.
