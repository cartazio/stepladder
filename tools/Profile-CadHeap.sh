#!/usr/bin/env bash
# Author: Carter Schonwald
# Run complete STEP load/save with distinct GHC time/allocation and heap views.
set -euo pipefail
run_dir=${1:?Linux-local build directory required}
scania_source=${2:?Scania STEP source required}
cd "$run_dir"
cp "$scania_source" scania.step
sha256sum input.step scania.step > heap-inputs.sha256
executable=$(cabal list-bin exe:stepladder --disable-tests --builddir=dist-cost-top -O2 --enable-profiling --profiling-detail=toplevel-functions --ghc-options=-rtsopts)
mkdir heap-profiles-top
cp "$0" heap-profiles-top/profile.sh
for mode in time type source closure retainer; do
    for model in voron scania; do
        input=input.step
        if [[ $model == scania ]]; then input=scania.step; fi
        directory="heap-profiles-top/$model-$mode"
        mkdir "$directory"
        case $mode in
            time) flags=(-p) ;;
            type) flags=(-hy -i0.1) ;;
            source) flags=(-hc -i0.1) ;;
            closure) flags=(-hT -i0.1) ;;
            retainer) flags=(-hr -i0.1) ;;
        esac
        printf 'Starting %s %s\n' "$model" "$mode"
        /usr/bin/time -v -o "$directory/timing.txt" "$executable" "$input" "$directory/saved.step" +RTS "${flags[@]}" -L80 -s "-po$directory/profile" > "$directory/command.log" 2>&1
        sha256sum "$directory/saved.step" > "$directory/output.sha256"
        printf 'Completed %s %s\n' "$model" "$mode"
    done
done
sha256sum -c heap-inputs.sha256 > heap-profiles-top/input-verification.txt
