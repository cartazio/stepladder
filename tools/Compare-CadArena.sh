#!/usr/bin/env bash
# Author: Carter Schonwald
# Same Linux-local input and complete Core load/save, varying only Arena.hs.
set -euo pipefail
baseline=${1:?Baseline source/build directory required}
arena_source=${2:?Candidate Arena.hs required}
run_dir=$(mktemp -d "$HOME/stepladder-arena-XXXXXXXX")
printf 'Comparison directory: %s\n' "$run_dir"
cp -a "$baseline/src" "$baseline/app" "$baseline/vendor" "$baseline/ralist" "$run_dir/"
cp "$baseline/stepladder.cabal" "$baseline/cabal.project" "$run_dir/"
cp "$arena_source" "$run_dir/src/Stepladder/Internal/Arena.hs"
cp "$0" "$run_dir/compare.sh"
cd "$run_dir"
find src app vendor ralist -type f -print0 | sort -z | xargs -0 sha256sum > sources.sha256
cabal build exe:stepladder --disable-tests --builddir=dist-perf -O2 --ghc-options=-g2 > build.log 2>&1
candidate=$(cabal list-bin exe:stepladder --disable-tests --builddir=dist-perf -O2 --ghc-options=-g2)
original=$(cd "$baseline" && cabal list-bin exe:stepladder --disable-tests --builddir=dist-perf -O2 --ghc-options=-g2)
for model in voron scania; do
    input="$baseline/input.step"
    if [[ $model == scania ]]; then input="$baseline/scania.step"; fi
    for variant in baseline skew skew baseline; do
        index=${index:-0}
        index=$((index + 1))
        output="$model-$index-$variant"
        executable=$original
        if [[ $variant == skew ]]; then executable=$candidate; fi
        printf 'Running %s\n' "$output"
        /usr/bin/time -v -o "$output.time" "$executable" "$input" "$output.step" +RTS -s > "$output.log" 2>&1
        reference="$baseline/saved-plain.step"
        if [[ $model == scania ]]; then reference="$baseline/scania-plain.step"; fi
        cmp "$reference" "$output.step"
        sha256sum "$output.step" > "$output.sha256"
    done
done
sha256sum -c sources.sha256 > source-verification.txt
printf 'Completed: %s\n' "$run_dir"
