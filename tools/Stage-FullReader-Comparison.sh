#!/usr/bin/env bash
# Author: Carter Schonwald
set -euo pipefail
export PATH="$HOME/.ghcup/bin:$PATH"
source_root=/mnt/c/Users/carte/Documents/fdm_flotilla_tools/stepladder
destination=$(mktemp -d "$HOME/stepladder-full-readers-XXXXXXXX")
cd "$source_root"
items=(src app bench bench-core bench-lexer test test-core test-internal
       test-geometry test-numeric test-express vendor stepladder.cabal cabal.project)
tar --exclude='dist*' --exclude='test/large' -cf - "${items[@]}" | tar -xf - -C "$destination"
fixtures=(test/large/Voron_2.4r2_Assembly.step test/large/Scania-Engine-V8-XT-Turbo.step)
tar -cf - "${fixtures[@]}" | tar -xf - -C "$destination"
sha256sum "${fixtures[@]}" > "$destination/input.sha256"
cd "$destination"
sha256sum --check input.sha256
test "$(stat -f -c %T .)" != 9p
printf 'Linux full reader snapshot: %s\n' "$destination"
cabal build stepladder-core-measure --offline -O2 --ghc-options=-g3 --builddir=dist-perf
binary=$(cabal list-bin stepladder-core-measure --offline -O2 --ghc-options=-g3 --builddir=dist-perf)
mkdir measurements
for fixture in "${fixtures[@]}"; do
    label=$(basename "$fixture")
    for reader in direct stream; do
        /usr/bin/time -v -o "measurements/$label-$reader-time.log" \
            perf stat -o "measurements/$label-$reader-perf.log" \
            -e task-clock,context-switches,page-faults -- \
            "$binary" "$reader" "$fixture" +RTS -T -s \
            > "measurements/$label-$reader-load.log" 2>&1
        cat "measurements/$label-$reader-load.log"
    done
done
printf 'Completed Linux full loads: %s\n' "$destination"
