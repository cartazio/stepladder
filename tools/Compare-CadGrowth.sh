#!/usr/bin/env bash
# Author: Carter Schonwald
# Controlled growth-policy experiment: file -> generic Core -> saved file.
set -euo pipefail
baseline=${1:?Baseline Linux-local directory required}
repository=${2:?Current repository required}
sweep=${3:-wide}
case "$sweep" in
    wide) variants=(double phi-floor phi-ceiling e-floor e-ceiling triple) ;;
    sub2) variants=(double 1.25 1.5 1.6 1.7 1.8 1.9) ;;
    *) printf 'Unknown sweep: %s\n' "$sweep" >&2; exit 2 ;;
esac
run_dir=$(mktemp -d "$HOME/stepladder-growth-XXXXXXXX")
printf 'Growth comparison directory: %s\n' "$run_dir"
cp -a "$baseline/app" "$baseline/vendor" "$baseline/ralist" "$run_dir/"
cp -a "$repository/src" "$run_dir/"
cp "$repository/stepladder.cabal" "$baseline/cabal.project" "$run_dir/"
cp "$0" "$run_dir/experiment.sh"
cd "$run_dir"
mkdir binaries policies
arena=src/Stepladder/Internal/Arena.hs
cp "$arena" policies/original.hs
find src app vendor ralist -type f -print0 | sort -z | xargs -0 sha256sum > sources.sha256
sha256sum "$baseline/input.step" "$baseline/scania.step" > inputs.sha256
for variant in "${variants[@]}"; do
    case "$variant" in
        double) expression='2 * MV.length old' ;;
        triple) expression='3 * MV.length old' ;;
        phi-floor) expression='floor (((1 + sqrt 5) / 2 :: Double) * fromIntegral (MV.length old))' ;;
        phi-ceiling) expression='ceiling (((1 + sqrt 5) / 2 :: Double) * fromIntegral (MV.length old))' ;;
        e-floor) expression='floor ((exp 1 :: Double) * fromIntegral (MV.length old))' ;;
        e-ceiling) expression='ceiling ((exp 1 :: Double) * fromIntegral (MV.length old))' ;;
        1.25|1.5|1.6|1.7|1.8|1.9) expression="floor (($variant :: Double) * fromIntegral (MV.length old))" ;;
    esac
    # Only the growth expression changes; starting capacity, copy, freeze and IO agree.
    test "$(grep -Fc 'grown <- MV.unsafeNew (2 * MV.length old)' policies/original.hs)" = 1
    sed "s@2 \* MV.length old@$expression@" policies/original.hs > "$arena"
    cp "$arena" "policies/$variant.hs"
    printf 'Building %s\n' "$variant"
    cabal build exe:stepladder --disable-tests --builddir=dist-perf -O2 --ghc-options=-g2 > "$variant-build.log" 2>&1
    executable=$(cabal list-bin exe:stepladder --disable-tests --builddir=dist-perf -O2 --ghc-options=-g2)
    cp "$executable" "binaries/$variant"
done
cp policies/original.hs "$arena"
sha256sum -c sources.sha256 > source-verification.txt
sha256sum binaries/* policies/* > candidates.sha256
for model in voron scania; do
    input="$baseline/input.step"
    reference="$baseline/saved-plain.step"
    if [[ $model == scania ]]; then
        input="$baseline/scania.step"
        reference="$baseline/scania-plain.step"
    fi
    # One untimed warmup, then forward/reverse orders to reduce drift bias.
    binaries/double "$input" warmup.step > "$model-warmup.log" 2>&1
    cmp "$reference" warmup.step
    for round in 1 2; do
        for ((slot=0; slot<${#variants[@]}; slot++)); do
            index=$slot
            if [[ $round == 2 ]]; then index=$((${#variants[@]} - 1 - slot)); fi
            variant=${variants[$index]}
            label="$model-$round-$variant"
            printf 'Running %s\n' "$label"
            /usr/bin/time -v -o "$label.time" "binaries/$variant" "$input" result.step +RTS -s > "$label.log" 2>&1
            cmp "$reference" result.step
            sha256sum result.step > "$label.sha256"
        done
    done
done
sha256sum -c inputs.sha256 > input-verification.txt
sha256sum -c candidates.sha256 > candidate-verification.txt
printf 'Completed: %s\n' "$run_dir"
