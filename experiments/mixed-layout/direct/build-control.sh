#!/usr/bin/env bash
# Identical Cabal component, separate plans, no runtime construction switch.
set -euo pipefail
cd "$(dirname "$0")/../../.."
case ${1-} in
    mapped|pooled|empty|shared) selection=(-fnative-shared -f-native-stock -fnative-saturated -f-native-immutable) ;;
    stock) selection=(-fnative-stock -f-native-shared -f-native-saturated -f-native-immutable) ;;
    immutable) selection=(-fnative-immutable -f-native-saturated -f-native-stock -f-native-shared) ;;
    saturated) selection=(-fnative-saturated -f-native-immutable -f-native-stock -f-native-shared) ;;
    incremental) selection=(-f-native-immutable -f-native-saturated -f-native-stock -f-native-shared) ;;
    *) echo "usage: $0 stock|incremental|immutable|saturated|shared|empty|pooled|mapped [ticky|g2]" >&2; exit 2 ;;
esac
case $1 in
    mapped) selection+=(-f-pooled-strings -fshare-empty-strings -fmapped-input) ;;
    pooled) selection+=(-fpooled-strings -fshare-empty-strings -f-mapped-input) ;;
    empty) selection+=(-f-pooled-strings -fshare-empty-strings -f-mapped-input) ;;
    *) selection+=(-f-pooled-strings -f-share-empty-strings -f-mapped-input) ;;
esac
build="dist-$1"
extra=()
case ${2-} in
    ticky) build="dist-ticky-$1"; ghc=-ticky ;;
    g2) build="dist-g2-$1"; ghc="-O2 -g2"
        extra=(-O2 --enable-debug-info=2 --disable-profiling --disable-library-profiling -v2) ;;
    "") mkdir -p "$build/dumps"
        ghc="-ddump-to-file -dumpdir $PWD/$build/dumps/ -ddump-stg-final -ddump-stg-cg -ddump-cmm -dsuppress-ticks -dsuppress-type-signatures" ;;
    *) echo "unexpected build mode $2" >&2; exit 2 ;;
esac
opts=(--builddir="$build" "${selection[@]}" --disable-shared --disable-executable-dynamic "${extra[@]}" "--ghc-options=$ghc")
tests=()
if [[ ${2-} != ticky ]]; then
    tests=(test:ap214-native-generation test:ap214-native-laws)
    if [[ $1 != stock ]]; then tests+=(test:ap214-native-stress); fi
    if [[ $1 = shared || $1 = empty || $1 = pooled || $1 = mapped ]]; then tests+=(test:ap214-shared-handoffs test:ap214-string-pool-laws); fi
    if [[ $1 = mapped ]]; then tests+=(test:mapped-input-laws); fi
fi
cabal build -j3 "${opts[@]}" exe:ap214-native "${tests[@]}"
if (( ${#tests[@]} )); then
    cabal test -j3 "${opts[@]}" "${tests[@]}" --test-show-details=direct
fi
cabal list-bin "${opts[@]}" -v0 exe:ap214-native > "$build/loader.path"
