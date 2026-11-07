#!/usr/bin/env bash
# Author: Carter Schonwald
# Copy current reader sources and the two measured inputs onto native Linux FS.
set -euo pipefail
export PATH="$HOME/.ghcup/bin:$PATH"
source_root=/mnt/c/Users/carte/Documents/fdm_flotilla_tools/stepladder
destination=$(mktemp -d "$HOME/stepladder-readers-XXXXXXXX")
cd "$source_root"
items=(src app bench bench-core bench-lexer test test-core test-internal
       test-geometry test-numeric test-express vendor experiments/point-storage
       stepladder.cabal cabal.project tools)
tar --exclude='dist*' --exclude='test/large' --exclude='*.prof' --exclude='*.hp' \
    --exclude='*.dump-*' -cf - "${items[@]}" | tar -xf - -C "$destination"
fixtures=(test/large/Voron_2.4r2_Assembly.step test/large/Scania-Engine-V8-XT-Turbo.step)
tar -cf - "${fixtures[@]}" | tar -xf - -C "$destination"
sha256sum "${fixtures[@]}" > "$destination/input.sha256"
cd "$destination"
sha256sum --check input.sha256
test "$(stat -f -c %T .)" != 9p
printf 'Linux reader snapshot: %s\n' "$destination"
ghc --numeric-version
cabal --numeric-version
perf --version
cabal build stepladder-lexer-measure --offline -O2 --ghc-options=-g3 --builddir=dist-perf
printf 'Ready: %s\n' "$destination"
