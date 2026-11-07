#!/usr/bin/env bash
# Author: Carter Schonwald
# Optimized readers, native Linux filesystem, software CPU samples and DWARF.
set -euo pipefail
export PATH="$HOME/.ghcup/bin:$PATH"
source_root=/mnt/c/Users/carte/Documents/fdm_flotilla_tools/stepladder
destination=$(mktemp -d "$HOME/stepladder-dwarf-XXXXXXXX")
cd "$source_root"
items=(src app bench bench-core bench-lexer test test-core test-internal
       test-geometry test-numeric test-express vendor stepladder.cabal cabal.project)
tar --exclude='dist*' --exclude='test/large' -cf "$destination/sources.tar" "${items[@]}"
tar -xf "$destination/sources.tar" -C "$destination"
fixture=test/large/Voron_2.4r2_Assembly.step
tar -cf - "$fixture" | tar -xf - -C "$destination"
sha256sum "$fixture" > "$destination/input.sha256"
cd "$destination"
sha256sum --check input.sha256
filesystem=$(stat -f -c %T .)
test "$filesystem" != 9p
mkdir measurements
{
    printf 'strategy=whole-file/tape/direct Core versus chunks/spans/events/Core\n'
    printf 'output=fully forced generic Core\nfilesystem=%s\n' "$filesystem"
    printf 'sampling=cpu-clock:u,199Hz,DWARF,32768-byte stack dump\n'
    printf 'scope=whole process including final retention GC; not load-only timing\n'
    uname -a
    ghc --version
    cabal --version
    perf version --build-options
    sha256sum sources.tar
} > measurements/environment.log
printf 'Linux DWARF snapshot: %s\n' "$destination"
cabal build stepladder-core-measure --offline -O2 --ghc-options=-g3 --builddir=dist-perf
binary=$(cabal list-bin stepladder-core-measure --offline -O2 --ghc-options=-g3 --builddir=dist-perf)
sha256sum "$binary" > measurements/binary.sha256
readelf -S "$binary" > measurements/elf-sections.log
for reader in direct stream; do
    perf record -e cpu-clock:u -F 199 --call-graph dwarf,32768 \
        -o "measurements/$reader.perf.data" -- \
        "$binary" "$reader" "$fixture" +RTS -T -s \
        > "measurements/$reader.load.log" 2> "measurements/$reader.record.log"
    perf report -i "measurements/$reader.perf.data" --stdio --no-children \
        > "measurements/$reader.flat.txt" 2> "measurements/$reader.report-errors.log"
    perf script -i "measurements/$reader.perf.data" \
        > "measurements/$reader.stacks.txt" 2> "measurements/$reader.unwind-errors.log"
    cat "measurements/$reader.load.log"
done
sha256sum --check measurements/binary.sha256
printf 'Completed DWARF profiles: %s\n' "$destination"
