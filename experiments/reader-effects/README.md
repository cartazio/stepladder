# Reader effects and suspension experiments

Author: Carter Schonwald

Both comparisons load the real radial-engine STEP file into the complete typed
AP214 source-ID model using the evented reader. Each run includes disk saving
and canonical reread/write verification. They are not syntax-only benchmarks.

* `arena-prim.toml`, `arena-prim-radial.json`, `arena-prim.patch`: generalizing
  six packed-buffer operations while retaining their bodies. The source was
  restored to isolate the next experiment. The regression remains unexplained.
* `progress-cps-radial.json`, `progress-cps.patch`: replace the suspension sum
  with its rank-2 eliminator. Four alternating measured pairs follow one warmup
  per executable. This does not add monadic composition to Progress or generalize
  the underlying effect. This intermediate representation was superseded.
* `integrated-cps.toml`: suspension handled inside Decoder; no Progress wrapper.
  Source and measured binary are identified explicitly. Includes a full Voron
  typed load/save/reread, not just the smaller radial model.
* `voron-working-set-*.json`: native Windows process high-water measurements for
  full typed Voron loading at `3bd6072`, excluding save and verification reload.
  Direct uses a whole-file token tape; evented uses whole-file bytes; chunked
  uses lazy handle chunks. Each builds all 3,645,173 typed entities. These are
  process-memory measurements, distinct from the older live-heap profiles.

JSON includes input/executable hashes, individual timings, allocation, live bytes,
entity counts, and output hashes. Patches are relative to main at `27bb47f`.
Build trees and binaries were removed at Carter's request. Rebuild the source
variants for further attribution; no matched compiler-dump pair was retained.
