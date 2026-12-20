#!/usr/bin/env bash
# Argument 1 is the checked-in input/ directory (or an equivalent AP214 schema).
# Argument 2 must be a new directory, outside the worktree or named dist-*.
# $3: Cabal builddir/packagedb/ghc-9.14.2; $4: Cabal store's package.db.
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
stock=$(realpath "$1"); out=$(realpath -m "$2")
db=$(realpath "$3"); store=$(realpath "$4")
test "$(ghc --numeric-version)" = 9.14.2
test "$(ghc --print-target-platform)" = x86_64-unknown-linux
ghc --info | grep -F '("Tables next to code","YES")' >/dev/null
conf="$db/stepladder-0.1.0.0-inplace.conf"
test -s "$conf"
mkdir "$out"
cd "$out"
python3 "$here/generate.py" "$stock" schema
diff -r "$here/generated" schema
python3 "$here/laws.py" "$root/test-ap203/Main.hs" > Laws.hs
cmp "$here/tests/Laws.hs" Laws.hs
sed -e '/^load ::/i foreign import ccall unsafe "gate" gate :: Int -> IO ()\n' \
    -e '/^  start <- getMonotonicTimeNSec/i\  gate 1' \
    -e '/^  stop <- getMonotonicTimeNSec/a\  gate 0' \
    -e '/^  completed <- getRTSStats/a\  putStrLn (name ++ "_start_ns=" ++ show start)\n  putStrLn (name ++ "_stop_ns=" ++ show stop)' \
    "$root/app-ap203-measure/Main.hs" > Timed.hs
cmp "$here/Timed.hs" Timed.hs
python3 "$here/stress.py" > Stress.hs
cmp "$here/tests/Stress.hs" Stress.hs
flags=(-O2 -g1 -XGHC2024 -rtsopts -fmax-inline-alloc-size=184
       -package-db "$store" -package-db "$db" -hide-all-packages -package directory
       -DUSE_AP214 -DSPECIALIZE_BYTE_SCANS -DUNBOX_BYTE_CURSOR -i -ischema -ischema/incremental
       "-i$here" "-i$root/src" "-i$here/../tables" -outputdir obj)
while read -r pkg; do flags+=(-package-id "$pkg"); done < <(
  awk '/^depends:/{d=1;next} d && /^$/{exit} d{for(i=1;i<=NF;i++)print $i}' "$conf")
# GHC puts C/Cmm objects beside their source, even with -outputdir.
# Compile local copies so a build never writes into the worktree.
mkdir obj runtime
cp "$here/Direct.cmm" "$here/gate.c" runtime/
extra=(runtime/Direct.cmm)
if [[ ! -d "$here/../native" ]]; then
    cp "$here/../tables/ShapeInfo.cmm" runtime/
    extra+=(runtime/ShapeInfo.cmm)
fi
if [[ -e schema/Alloc.cmm ]]; then extra+=(schema/Alloc.cmm); fi
ghc --make -j4 "${flags[@]}" Timed.hs runtime/gate.c "${extra[@]}" -o load +RTS -A16m -RTS
python3 "$here/check-emission.py" obj schema
ghc --make -j4 "${flags[@]}" Laws.hs "${extra[@]}" -o laws +RTS -A16m -RTS
./laws "$root/test/corpus/voron-manta.step" +RTS -A64k -G3 -T
ghc --make -j1 "${flags[@]}" Stress.hs "${extra[@]}" -o stress +RTS -A16m -RTS
./stress +RTS -A64k -G3 -s
# These deliberately accepted misuse examples document the current raw API.
# Typecheck only. Do not execute them or describe them as safety proofs.
ghc -c -fno-code "${flags[@]}" -i -iobj "$here/tests/UncheckedAPI.hs"
