#!/usr/bin/env bash
# Identical Cabal component, separate plans, no runtime construction switch.
set -euo pipefail
cd "$(dirname "$0")/../../.."
case ${1-} in
    immutable) selection=(-fnative-immutable -f-native-saturated) ;;
    saturated) selection=(-fnative-saturated -f-native-immutable) ;;
    incremental) selection=(-f-native-immutable -f-native-saturated) ;;
    *) echo "usage: $0 incremental|immutable|saturated [ticky]" >&2; exit 2 ;;
esac
build="dist-$1"
case ${2-} in
    ticky) build="dist-ticky-$1"; ghc=-ticky ;;
    "") mkdir -p "$build/dumps"
        ghc="-ddump-to-file -dumpdir $PWD/$build/dumps/ -ddump-stg-final -ddump-stg-cg -ddump-cmm -dsuppress-ticks -dsuppress-type-signatures" ;;
    *) echo "unexpected build mode $2" >&2; exit 2 ;;
esac
opts=(--builddir="$build" "${selection[@]}" --disable-shared --disable-executable-dynamic "--ghc-options=$ghc")
tests=()
if [[ ${2-} != ticky ]]; then
    tests=(test:ap214-native-generation test:ap214-native-laws test:ap214-native-stress)
fi
cabal build -j3 "${opts[@]}" exe:ap214-native "${tests[@]}"
if (( ${#tests[@]} )); then
    cabal test -j3 "${opts[@]}" "${tests[@]}" --test-show-details=direct
fi
cabal list-bin "${opts[@]}" exe:ap214-native > "$build/loader.path"
