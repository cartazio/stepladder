#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
variant=${1:?native|small|bytes|cmm}
case $variant in native|small|bytes|cmm) ;; *) exit 2;; esac
test "$(ghc --numeric-version)" = 9.14.2
test "$(ghc --print-target-platform)" = x86_64-unknown-linux
ghc --info | grep -F '("Tables next to code","YES")' >/dev/null
out="dist-probes/$variant"
mkdir -p "$out"
flags=(-O2 -fmax-inline-alloc-size=184 -dcore-lint -dstg-lint -dcmm-lint -rtsopts -i./common -i./tables "-i./$variant" -outputdir "$out")
objs=()
if [[ $variant != native ]]; then
  ghc -O2 -dcmm-lint -c tables/ShapeInfo.cmm -o "$out/ShapeInfo.o"
  objs+=("$out/ShapeInfo.o")
fi
if [[ $variant == cmm ]]; then
  ghc -O2 -dcmm-lint -ddump-cmm -c cmm/Alloc.cmm -o "$out/Alloc.o" > "$out/alloc.dump"
  objs+=("$out/Alloc.o")
else
  python3 "$variant/generate.py" | cmp - "$variant/Probe.hs"
fi
ghc --make "${flags[@]}" -fforce-recomp -ddump-cmm -ddump-stg-final common/Main.hs common/Inspect.c "${objs[@]}" -o "$out/probe" > "$out/compile.log"
size "$out"/{Main,Probe}.o "${objs[@]}"
"$out/probe" check +RTS -A64k -T
"$out/probe" check +RTS -A128k -G3 -T
# Same objects linked against the debug RTS: force heap sanity checks.
extra=()
if [[ $variant != native ]]; then extra+=("$out/Tables.o"); fi
ghc -debug -rtsopts -package bytestring "$out"/{Main,Probe,Types}.o "$out/common/Inspect.o" "${extra[@]}" "${objs[@]}" -o "$out/debug-probe"
"$out/debug-probe" check +RTS -DS -A128k -T
if [[ $variant != native ]]; then
  mkdir -p "$out/fixture"
  ghc -O2 -itables -outputdir "$out/fixture" tables/CheckTables.hs "$out/ShapeInfo.o" -o "$out/check-tables"
  (cd tables; "../$out/check-tables")
fi
