# Mixed-layout source

Author: Carter Schonwald

`shapes.txt` contains `(unboxed words, heap slots)` rows; `entities.txt` maps
schema/entity names to those rows. Optionals occupy heap slots. The singleton
tag is an additional pointer. These are inputs to the retained generators.

`direct/Generate.hs` invokes `direct/regenerate.py`, which uses `generate.py`,
`laws.py`, and `stress.py`. Keep those together with `direct/input/` and the
committed generated sources used by the Cabal native-loader targets.
`native/` and `tables/` retain their source generators.

The Haskell pre-syntax loader lives in `../nanbox-slab/Stepladder/Syntax/`;
its Cabal targets are `step-slab` and `step-size`. The C WIP lives in
`../nanbox-slab/c/`. Historical build/replay scripts and captured results are
not distributed.
