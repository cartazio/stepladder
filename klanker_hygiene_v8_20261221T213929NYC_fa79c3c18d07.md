# Klanker hygiene — authorized design choices

Author: Carter Schonwald

## Authority and scope

These are Carter's directions, not authority inferred from existing code.
Review new core types and material representation choices with Carter first.
No unrelated changes. Keep work in the visible checkout and Git branches.
Keep source, generators, and build inputs; discard reproducible profiling
outputs, replay scripts, build trees, and archives. Use short commit messages.
Do not run tests or performance reruns for this cleanup.

## Authorized representation and work

- Preserve the Haskell pre-syntax loader and the C WIP.
- One packed arena; slab-relative word references; numeric Int64/binary64
  values rather than numeric spellings.
- DATA and exchange objects are intentional STEP syntax, restored at Carter's
  request. Do not replace them with the earlier root-coordinate design.
- Keep the packed parsing-stack variant and exact-size final copy. The 3×
  reservation Haskell control remains on
  `experiment/nanbox-data-packed-table-arena-3x`.
- Keep the separate C malloc-per-object experiment and compile-time scanner/
  producer variants. Do not silently change allocation or lexical policy.
- Haskell internal errors use STE. No new INLINE/INLINABLE pragmas without
  explicit approval; see AGENTS.md.
- Performance goal is loading/saving semantic CAD models. Pre-syntax and
  scanner measurements isolate components, not schema validation. The slab
  does not yet have a bridge to the separate validation work.

## Files and build flows

- Haskell: `experiments/nanbox-slab/Stepladder/Syntax/{Slab,Slot}.hs`;
  drivers in `experiments/nanbox-slab/app/`.
- Build: `cabal build exe:step-slab exe:step-size -O2 --enable-debug-info=2
  --disable-profiling --disable-library-profiling --disable-tests`.
- C: `experiments/nanbox-slab/c/{scan,produce}.c`, `delimiter-avx2.h`,
  `fast-decimal.{c,h}`, and the licensed `vendor/ffc.h`.
- Build all retained C variants: `make -f experiments/nanbox-slab/c/Makefile
  OUT=/tmp/stepladder-c`; defaults are `-O2 -g2 -Wall -Wextra -Werror`.
- Shared C support: `experiments/mixed-layout/direct/{mapped-file,gate}.c`.
- Native generator entry: `experiments/mixed-layout/direct/regenerate.py`;
  retain its inputs, generators, and Cabal-referenced generated source.
- Current optional profiling runner: `experiments/nanbox-slab/c/profile.py`,
  using `experiments/mixed-layout/direct/perf-phase.sh`. No stored captures.
- Source-package inventory: `cabal sdist --list-only` (no archive).
