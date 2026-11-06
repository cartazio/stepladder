#!/usr/bin/env bash
# Author: Carter Schonwald
# Snapshot the current working sources and fixtures onto WSL's native filesystem.
set -euo pipefail
export PATH="$HOME/.ghcup/bin:$PATH"
source_root=/mnt/c/Users/carte/Documents/fdm_flotilla_tools/stepladder
destination=$(mktemp -d "$HOME/stepladder-profile-XXXXXXXX")
cd "$source_root"
items=(src bench-core bench app test test-core test-internal tools stepladder.cabal cabal.project)
tar --exclude='*---v*' --exclude='*---draft*' -cf - "${items[@]}" | tar -xf - -C "$destination"
find "${items[@]}" -type f ! -name '*---v*' ! -name '*---draft*' -print0 |
    sort -z | xargs -0 sha256sum > "$destination/source.sha256"
cd "$destination"
sha256sum --check source.sha256 > snapshot-check.log
test "$(stat -f -c %T .)" != 9p
printf 'Verified Linux snapshot: %s\n' "$destination"
ghc --info > ghc-info.txt
perf --version > perf-version.txt
cabal build stepladder-core-measure --enable-optimization=2 --disable-coverage --ghc-options=-g3 --builddir=dist-perf 2>&1 | tee build.log
