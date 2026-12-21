# Klanker hygiene — authorized design choices

Author: Carter Schonwald

## Authority

This is the set of authorized design choices and working directions from Carter.
It is not a catalogue of assistant proposals or a description of whatever the
current code happens to implement. Implementation does not establish approval.
Do not silently extend this set. Show new core types and material representation
choices for Carter's review before implementing them.

## Authorized design choices

- **One arena** holds completed packed values/entities.
- **A distinguished list of root object coordinates** supplies the slab heap's
  GC roots.
- **An ordinary strict data stack** holds parsing state for open syntax.
  Completed root coordinates are distinct from pending parser arguments.
- **Monad STE**, rather than an Either-based internal pipeline.

## Authorized work and measurement

- Remove unauthorized design choices from the implementation.
- Evaluate branch-free bitset character classification by measurement.
- Build and profile the actual full Voron loader, before/after and against the
  original baseline: **`-O2 -g2`, no `-prof`**.
- **No tests.** Profiling is the requested evaluation; no testing side quests.
- Version-track the work and profiling evidence; keep experimental controls
  separate.

## Reading and collaboration hygiene

- Be strategic in reads: orientation, current Git state, then the precise diff,
  definitions, or evidence needed for the next action.
- Do not restart with a whole-history, whole-repository, or whole-log reread.
- Keep provenance explicit: Carter's authorization is not an assistant's
  inference, a prior implementation, or a subagent's recommendation.
- Do not make Carter repeat established choices. Do not quietly introduce
  replacement architecture when removing an unauthorized choice.
- Report actual changes and measurements; do not claim work that was not done.

## Targeted entry points

Worktree, relative to the workspace: `measure/layout-native-state-order`.
Paths below are relative to that worktree; inspect only what the task needs.

- Parser/arena: `experiments/nanbox-slab/Stepladder/Syntax/Slab.hs`.
- Loader driver: `experiments/nanbox-slab/app/Main.hs`.
- Bitset comparison: `dist-bitset-profile-work/comparison/results.json`.
- Bitset profiles: `dist-bitset-profile-work/render/`.
- Prior comparison evidence: `experiments/nanbox-slab/profiling/single-arena/`.

Full Voron input:
`/home/carter/Downloads/stepladder-monsters/Voron_2.4r2_Assembly.step`.
