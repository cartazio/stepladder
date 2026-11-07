#!/usr/bin/env bash
# Author: Carter Schonwald
# Inspect optimized code from an existing Linux-local source snapshot.
set -euo pipefail
run_dir=${1:?Linux-local source snapshot required}
cd "$run_dir"
cabal build exe:stepladder --disable-tests --builddir=dist-inspect -O2 \
    --ghc-options='-g2 -ddump-simpl -ddump-cmm -ddump-to-file' \
    > inspect-build.log 2>&1
printf 'Compiler dumps: %s/dist-inspect\n' "$run_dir"
