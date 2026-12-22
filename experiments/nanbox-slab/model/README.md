# NaN-boxed representation model

Author: Carter Schonwald

`Bits.agda` and `NanBoxModel.agda` model header packing, slot encoding, and
occupancy. They do not prove the STEP parser or a refinement of the Haskell/C
implementation. The runtime implementations remain separate source.

The model uses a 64-bit header (8-bit kind, 56-bit payload-word count),
48-bit slab-relative word references, non-NaN binary64 values, full-width
integer escapes, and distinct missing (`$`) and derived (`*`) slots.

Core propositions include `header-roundtrip`, `header-word-roundtrip`,
`slot-roundtrip`, `numeric-never-tagged`, `encoding-occupancy`,
`scan-matches-reservation`, and `reverse-same-occupancy`.

To typecheck the model, from this directory:

```sh
agda --safe --without-K --ignore-interfaces -i . NanBoxModel.agda
```

`verify.py` is the source-level mutation-check driver; `integer_census.py`
examines schema integer uses. Historical proof logs and census outputs are
not distributed.
