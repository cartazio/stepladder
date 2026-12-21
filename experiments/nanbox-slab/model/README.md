# NaN-boxed slab: checked model and runtime precedents

Author: Carter Schonwald

This directory contains a **representation and occupancy proof**, not a proved STEP parser. The checked sources are [NanBoxModel.agda](NanBoxModel.agda) and [Bits.agda](Bits.agda); results and full commands are in [evidence/proof-results.json](evidence/proof-results.json). The current single-pass growable builder lives in [Slab.hs](../Stepladder/Syntax/Slab.hs); its scope is described below.

## Actual encoding

The current model has **one 64-bit object-header word**, not the earlier two-word proposal. Bits are represented least-significant-bit first:

```agda
Word64 = Bits 64
Offset = Bits 48

record Header : Set where
  constructor header
  field
    kind      : Bits 8
    slotCount : Bits 56

packHeader : Header → Word64
packHeader (header k n) = k ++ n
```

Thus header bits 0–7 are object kind; bits 8–63 are the number of local payload words, **excluding the header**. This is a slot/word count, not a byte width. Every object has one header followed by exactly that many words. Raw-object payload words need not be encoded slots; their object kind determines interpretation. A long aggregate uses the same header, without a per-slot mask or a short-header escape. `CountWitness n` requires proof that a 56-bit count represents the actual local length; there is no truncating conversion.

References are **48-bit slab-relative word offsets**, not host pointers or byte offsets. Byte position is eight times word position. The model does not establish that arbitrary references point to allocated objects.

### Slots and numbers

```agda
record NumericDouble : Set where
  constructor numeric
  field
    bits      : Word64
    not-a-NaN : isNaN bits ≡ false

data Slot : Set where
  real      : NumericDouble → Slot
  integer   : Word64 → Slot
  reference : Offset → Slot
  missing   : Slot
  derived   : Slot
```

`NumericDouble` includes all **non-NaN binary64 bit patterns**: signed zeros, subnormals, finite numbers and infinities. It does not admit any NaN. Infinity being representable here is **not** a claim that infinity is a STEP literal. Decimal conversion and lexical policy are outside this model.

| High 16 bits | Tag | Low 48 bits / meaning |
|---|---|---|
| `0x7ff9` | `refTag` | Slab-relative word offset |
| `0x7ffa` | `smallIntTag` | Signed 48-bit integer payload, sign-extended on decode |
| `0x7ffb` | `missingTag` | Zero payload; `$` |
| `0x7ffc` | `derivedTag` | Zero payload; `*` |
| `0x7ffd` | `intBoxTag` | Word offset of boxed full-width integer |

Every tagged encoding is a NaN bit pattern and therefore disjoint from `NumericDouble`. `$` and `*` remain distinct, allocation-free values; nonzero payloads for these two tags decode as `invalid`. Unrecognized NaN encodings also decode as `invalid`.

Integers are supplied as full 64-bit two's-complement patterns. Values in `[-2^47, 2^47 - 1]` are immediate. Others use **two extra words**: header `0x0000000000000105` (kind 5, one payload word), then the unchanged 64-bit integer. The referring slot is counted separately. There is **no boxed-NaN-float escape** in this checked version.

Constructor names are ordinary references in positional slot zero, inserted by `named`. They are not duplicated in the object-kind byte. `external-step-id` is modeled as raw kind 6 with one unchanged 64-bit payload word: two words including its header. The referenced name/string object is not automatically counted by `named`; it must be included/accounted for by the surrounding object construction.

## Occupancy records and traversal

These are the actual record signatures:

```agda
record Occupancy (capacityWords : Nat) : Set where
  constructor occupied
  field
    usedWords : Nat
    inBounds : usedWords ≤ capacityWords

record Reservation (capacityWords startWords requestedWords : Nat) : Set where
  constructor reserved
  field
    endWords : Nat
    exact : endWords ≡ startWords + requestedWords
    forwardOnly : startWords ≤ endWords
    inBounds : endWords ≤ capacityWords
```

`forwardOnly` is precisely the displayed frontier-monotonicity proposition; it is not a general pairwise-disjointness theorem over every written object.

`Object` is a mixed syntax tree: `node kind Fields` or `raw kind n words`; each positional field is an existing `Slot` or a child `Object`. `scanWords` counts one header plus local fields, recursively adding children and integer escapes. The **separate** `reserve` traversal reserves the parent first, then children/boxes in field order. `reserveReverse` also reserves the parent first, then visits child/escape allocations in reverse field order. Both traversals have the same proved final frontier. This establishes **reverse occupancy**, not correctness of positional writes or a reverse-builder implementation.

`Heap = Nat → Word64` is a mathematical memory function, not a runtime reference-store proposal. `FreshBox` ties a bounded offset to the current bump frontier and requires room for two words. The standalone `encode`/roundtrip theorem does not take `FreshBox`; its caller must establish freshness for safe composition.

## What was checked

Agda **2.9.0**, with `--safe --without-K --ignore-interfaces`, accepted the recorded positive run. The current source hashes match that report:

- `NanBoxModel.agda`: `73765fbeada10d95913d22a0baeab0bcf58978cb216fbb69e37f9f355b8199d9`
- `Bits.agda`: `a6c9885f8f866fbbe0aa3d50a29bb649ba7c8d1a6ce21bd8659410d2c086d911`

| Checked theorem | Scope |
|---|---|
| `header-roundtrip`, `header-word-roundtrip` | Header packing/unpacking are inverse in both directions. |
| `slot-roundtrip` | Encoding then decoding preserves full integer bits, non-NaN double bits, reference payloads and the distinct `$`/`*` cases. Equality is of `Decoded` observations, not proof objects. |
| `numeric-never-tagged` | Admitted numeric bits cannot collide with any tagged payload. |
| `encoding-occupancy` | The encoder's extra-word count equals the integer-escape count. |
| `local-header-occupancy` | A supplied count witness makes the header agree with the local payload length. |
| `scan-matches-reservation`, `reservation-frontier` | The independent reservation traversal ends at `start + scanWords`; the capacity-checked reservation has that same endpoint. |
| `reverse-scan-matches-reservation`, `reverse-same-occupancy` | Reverse-order reservation also ends at `start + scanWords`, hence agrees with forward reservation. No positional writes are modeled by these theorems. |
| `reservation-aligned`, `scan-matches-reservation-bytes` | Word-addressed frontiers translate to aligned byte positions with the same total extent. |
| `putInt-preserves-other` | A box write preserves addresses explicitly proved different from both box words. |

Concrete reductions include both signed small-int boundaries, escapes on either side, Int64 extrema, minus one, signed zero, infinity, a mixed tree of ten words, an empty object and a 1,000-reference aggregate of 1,001 words.

The five deliberate mutations were rejected with Agda exit code 42 and type errors: erased header kind, colliding `$`/`*` tags, truncated boxed integer, reservation off-by-one and admitting a tagged NaN as `NumericDouble`. The current reverse-inclusive run has positive exit 0 and all five negative exits 42. Recorded compiler output is in `evidence/mutation-checks.log`; `verify.py` reproduces the mutated sources and diffs in its requested output directory. These are dependency checks, not exhaustive mutation coverage; the truncated-integer mutation is rejected at an existing helper proof before the final roundtrip theorem.

**Not proved:** STEP lexing/parsing, correspondence between a real delimiter scan and `Object`, decimal-to-binary conversion, NaN payload preservation, arbitrary-precision integers, whole-tree serialization/deserialization, reference validity, all allocations' freshness/disjointness, machine arithmetic overflow behavior, concurrent construction, positional write correctness, reverse-builder implementation correctness, or Haskell/C implementation refinement. Capacity and count witnesses are caller obligations. Nothing here claims an end-to-end parser proof.

The repository copy under `experiments/nanbox-slab/model` packages results as `evidence/proof-results.json`, `evidence/agda-typecheck.log`, `evidence/mutation-checks.log`, `evidence/integer-results.json` and `evidence/cabal-slot-laws.log`. The last file is codec-test evidence, not a full slab-loader or performance result.

### Reproduce

From this directory, the following commands work as written in fish or bash:

```sh
$HOME/.cabal/bin/agda --version
$HOME/.cabal/bin/agda --safe --without-K --ignore-interfaces -i . NanBoxModel.agda
python3 verify.py --output-dir verification-rerun-1
```

`verify.py` requires a **new** output directory; change the suffix for another run rather than overwriting evidence. It copies the sources, checks the positive and five negative variants, records compiler output and SHA3-256 hashes, and asserts the expected accept/reject outcomes. Direct Agda checking writes interface-cache files; no loader is built by these commands.

## Where schemas use integers

The source census is `constructor_shape_fields_v1_20261221T075813NYC_6d96236a686a.tsv`, SHA3-256 `6d96236a686a35cc1bdaf7617789cf9870d9f92a21daf82bda3ce78f0fef6d1d`. [evidence/integer-results.json](evidence/integer-results.json) records the selected rows and input path; the repository package places this report in `evidence/integer-results.json`.

| Schema | Scalar integer field occurrences | Of those, optional | Integer-containing aggregate field occurrences |
|---|---:|---:|---:|
| AP203 | 33 | 3 | 3 |
| AP214e3 | 33 | 2 | 3 |
| AP238 | 38 | 3 | 3 |
| AP242 | 147 | 3 | 48 |

These are **supplied, alias-resolved fields per entity constructor**, including inherited occurrences. Optional scalars are a **subset**, not additional occurrences. Aggregate counts count fields, not elements. The census excludes integers hidden behind `SELECT` or `NUMBER`; it is neither a value-frequency measurement nor a complete count of all possible integer-valued inputs.

Representative AP242 uses present in the audited rows:

| Purpose | Entity / field examples |
|---|---|
| Spline degree and knot repetition | `B_SPLINE_CURVE.DEGREE`; `B_SPLINE_CURVE_WITH_KNOTS.KNOT_MULTIPLICITIES` |
| Tessellation indices and connectivity | `TESSELLATED_VERTEX.POINT_INDEX`; `TRIANGULATED_FACE.PNINDEX`, `.TRIANGLES` (nested integer lists) and `.PNMAX` |
| Calendar/time components | `CALENDAR_DATE.YEAR_COMPONENT`, `.MONTH_COMPONENT`, `.DAY_COMPONENT`; `LOCAL_TIME.HOUR_COMPONENT` and optional `.MINUTE_COMPONENT` |
| Protocol edition metadata | `APPLICATION_PROTOCOL_DEFINITION.APPLICATION_PROTOCOL_YEAR` |
| General integer-valued representation data | `INTEGER_REPRESENTATION_ITEM.THE_VALUE` |
| Integer interval boundaries | `INTEGER_INTERVAL_FROM_MIN.MIN` |

These fields are not all entity identifiers. External STEP `#id` references remain distinct from numerical fields in the slab model. Schema use does not prove all observed or future values fit the signed 48-bit immediate range; the full-width integer escape is retained.

To repeat the census, supply the archived TSV explicitly and choose a new output filename:

```sh
python3 integer_census.py /path/to/constructor_shape_fields_v1_20261221T075813NYC_6d96236a686a.tsv integer-results-rerun-1.json
```

## Runtime tricks: relevant precedents, not one universal format

Per-value tags, object-header kinds and GC layout metadata are separate mechanisms. NaN-tagged slots can classify references without a slot mask; objects still require size/interpretation metadata. Relative slab offsets are separate from whether a runtime uses NaN boxing.

| Runtime and inspected scope | Concrete technique | Relevance / difference |
|---|---|---|
| **OCaml 5.3, 64-bit** | Low-bit immediate integers; one-word size/tag/GC header; scanned versus opaque blocks. Full Int64 is a custom block; doubles boxed except specialized flat representations. | Boxing escape, compact header and raw arrays are precedents; this is **not NaN boxing**. [Value/header source](https://github.com/ocaml/ocaml/blob/5.3/runtime/caml/mlvalues.h), [Int64 allocation](https://github.com/ocaml/ocaml/blob/5.3/runtime/ints.c#L427). |
| **OpenSmalltalk Spur64** | Three low tag bits; 61-bit SmallInteger; immediate SmallFloat with full double mantissa but narrower exponent; boxed fallback. One 64-bit header holds class, format, identity hash, short size and flags; size 255 escapes to a preceding word. | Separates tagged slots from format-based tracing. Unlike our header, spends substantial bits on identity/class/GC metadata. [Pinned generated source](https://github.com/OpenSmalltalk/opensmalltalk-vm/blob/f51c20e0a9198ab1725dff0a846b5a14622eef2e/src/spur64.cog/cointerp.c), [implementor's float explanation](https://clementbera.wordpress.com/2018/11/09/64-bits-immediate-floats/). |
| **Self, historical 32-bit format in inspected source** | Two-bit integer/pointer/float/mark tags; ordinary objects have mark plus shared map pointer. Reduced floating encoding sacrifices exponent range or, under `FAST_FLOATS`, mantissa bits. | Shared layout descriptions, not a lossless binary64 precedent. [Tags](https://github.com/russellallen/self/blob/5f4c59c346e1617974b66ff6bdc034e6e957ed0c/vm/src/any/objects/tag.hh), [object layout](https://github.com/russellallen/self/blob/5f4c59c346e1617974b66ff6bdc034e6e957ed0c/vm/src/any/objects/memOop.hh), [float implementation](https://github.com/russellallen/self/blob/5f4c59c346e1617974b66ff6bdc034e6e957ed0c/vm/src/any/objects/floatOop.cpp). |
| **SpiderMonkey, `JS_PUNBOX64`** | NaN boxing with 47-bit payload; Int32 and sentinel tags; GC-tag range test. `setDouble` canonicalizes NaNs. | Strong slot-encoding precedent, but its NaN policy differs: our admitted numeric domain excludes NaNs. [Pinned `Value.h`](https://github.com/mozilla-firefox/firefox/blob/b939e73496e2026018d430e0a2f0a06819ab25b7/js/public/Value.h). |
| **V8, documented pointer-compressed configuration** | 32-bit tagged slots; references are offsets in a 4-GiB cage; signed 31-bit Smi payload. | Demonstrates base-relative compression, **not** NaN boxing. Our offset is word-relative and 48-bit. [Official design article](https://v8.dev/blog/pointer-compression). |
| **Lua 5.4.9, default numeric configuration** | Separate tag byte plus union containing full integer/double/pointer; typically 16-byte `TValue` on a conventional 64-bit ABI. | Control design: spend extra bytes instead of stealing numeric payload patterns. [Value structures](https://www.lua.org/source/5.4/lobject.h.html), [numeric configuration](https://www.lua.org/source/5.4/luaconf.h.html). |
| **LuaJIT 2.1, `LJ_GC64`** | NaN boxing: reserved 13-bit prefix, 4-bit tag, 47-bit payload; optional Int32 dual-number representation; separate GC object header. | Direct compact-slot precedent; ordinary integer payload is not full Int64. Non-GC64 has a different layout. [Pinned `lj_obj.h`](https://github.com/LuaJIT/LuaJIT/blob/b82d612fe6d4d9901e63cb9fb9d7ddd201b03180/src/lj_obj.h). |
| **Chez Scheme, 64-bit** | Three primary tag bits, 61-bit fixnums; pointer-tagged kinds plus secondary type/length headers; boxed flonums/bignums and dense flvectors. | Header/length packing and specialized raw payloads without NaN boxing. [Pinned representation constants](https://github.com/cisco/ChezScheme/blob/fe3c64384d5da7b509cc0d2da2c6f3f0367c999f/s/cmacros.ss), [aligned object sizing](https://github.com/cisco/ChezScheme/blob/fe3c64384d5da7b509cc0d2da2c6f3f0367c999f/c/types.h). |

The slab's tags are **not GHC GC pointer metadata**. When backing storage contains only relative slab references, native GHC does not traverse them as ordinary Haskell pointers. This is a representative source-backed comparison, not an exhaustive survey of runtimes.

## Current Haskell implementation

`../Stepladder/Syntax/Slot.hs` implements the bit-level encoding.
`../Stepladder/Syntax/Slab.hs` implements `loadValue`, `loadRecord`,
`renderValue`, `renderRecord`, `loadFile`, `encodeFile` and `renderFile`.
The single-pass token machine converts numeric words once and copies atom spans
inline into **one growable unpinned byte array**. Completed objects occupy its
word-aligned prefix. The arena begins at 4 KiB and doubles until the requested
object fits, copying only that completed prefix. Final `freezeByteArray` copies
exactly the used prefix to one immutable array. There is no packed scratch tail,
separate string pool, pending array, frame array, sizing pass, or retained plan.

Open arguments use the strict `Slots` list. The strict `Frames` list saves the
production, parent's argument count/list, entry entity count, and parent frame.
Closing a value walks reverse-consed arguments directly into descending payload
positions; there is no reversal allocation. Constructor names remain positional
slot zero. Child objects are complete before their references are pushed.

The strict `Roots` list contains word coordinates of completed top-level objects,
newest first. A completed assignment is removed from the parser argument stack
immediately and published there. HEADER and explicit DATA parameters are also
roots. `Sections` stores only parameters and per-section entity counts, not a
second entity-reference collection. This retains the existing file writer and
section boundaries without allocating DATA/exchange objects in the arena.

Runtime atom kinds 2/3/4/7 now have `[header, inline bytes, zero alignment padding]`.
For these kinds the header's 56-bit count is **bytes**, and their payload extent
is `(count + 7) quot 8` words. Other kinds still count payload words. This changes
the runtime placement/occupancy model from the earlier two-word descriptors:
the archived Agda occupancy proof above is not a proof of this new builder.
Header bit packing and numeric slot encodings are unchanged. No compatibility
with persisted experimental slabs is promised.

Strict StateT exposes the named machine record at the boundary; saturated
STE workers drive transitions. Lexer/integer helpers `skip`, `tokenEnd`,
`magnitude`, `integer` and `advance` return directly in STE rather than building
an internal Either result for immediate elimination. Existing numeric/slot-codec
APIs are still handled at their call boundaries; the public loader uses
`handleSTE`. The machine's effects have not been reordered.

The renderer follows forward positional slots and stored offsets. Inline atoms
are copied by exact byte range for Builder output, never by copying a slab
suffix per atom. The writer has been compiled but not run in this profiling
experiment; no serialization performance claim is made.

Historical streaming profiling is tracked in
[streaming-before-ste](../profiling/streaming-before-ste/render/CURRENT-PROFILE.md).
That is the four-array control, not this single-arena representation. The
subsequent comparison and STG evidence are tracked in `../profiling/single-arena/`.

INTEGER values are Int64; REAL values are non-NaN binary64, preserving signed
zero rather than decimal spelling. External STEP IDs remain positive Word64
values of their own object kind. Whole-file loading supports HEADER and one or
more DATA sections, with optional parameters and simple or complex records.
Kind 11 retains the existing assignment `[external ID, record]`. Kinds 9 and 10
are no longer emitted: the exchange and DATA wrappers have been removed.
`rootSlot` is the HEADER aggregate for a loaded file, or the returned value/record
for standalone loaders. `rootCoordinates` supplies the distinguished roots;
`fileSections` supplies the writer's section parameters and counts. Public
loader/render function signatures remain unchanged. Unsupported sections are
rejected rather than discarded. This constructs syntax, not a schema-validated
or resolved semantic CAD model.

Literal contents are assumed valid, as requested by Carter. Quoted/binary spans
are preserved without UTF-8 decoding or calling the reference parser. The slab
target has no Parsec dependency. Structural quote/escape handling is still
required to find boundaries. Valid UTF-8 is the edition-3 encoding; arbitrary
8-bit extended-ASCII text is not interchangeable with UTF-8. Earlier editions'
ASCII-plus-escape representation can also be retained as source spans.

`exe:step-slab --load-only INPUT +RTS -T -s` loads the actual file through mmap
and reports the packed sizes, entity count, elapsed time and RTS allocation/GC
counters. The existing perf FIFO gate brackets the load, excluding the final
accounting GC. `INPUT NEW_OUTPUT` also saves syntax; the writer currently retains
its checked Builder graph rather than streaming. Use `-O2 -g2` without `-prof`.

The experiment test directories and their Cabal targets were removed at
Carter's request. Earlier checked results in `evidence/` are historical, not
commands for currently available test suites. No Haskell-to-Agda refinement
is claimed. Full Voron profiling is recorded separately from the historical
model evidence; the earlier test results do not establish this new implementation.
