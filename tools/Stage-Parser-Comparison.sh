#!/usr/bin/env bash
# Author: Carter Schonwald
set -euo pipefail
export PATH="$HOME/.ghcup/bin:$PATH"
source_root=/mnt/c/Users/carte/Documents/fdm_flotilla_tools/stepladder/experiments/parsers
variant=${1:-parsers}
[[ "$variant" =~ ^parsers(-[a-z0-9]+)*$ ]] || { printf 'Invalid variant name\n' >&2; exit 1; }
target_root=/home/carter/stepladder-profile-KoAOmWcI/experiments/$variant
test ! -e "$target_root"
mkdir -p "$target_root"
cd "$source_root"
files=(Main.hs Mega.hs Atto.hs cabal.project parser-comparison.cabal)
tar -cf - "${files[@]}" | tar -xf - -C "$target_root"
sha256sum "${files[@]}" > "$target_root/source.sha256"
cd "$target_root"
sha256sum -c source.sha256
cabal update
cabal build 2>&1 | tee build.log
