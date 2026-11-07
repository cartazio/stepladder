#!/usr/bin/env bash
# Author: Carter Schonwald
# Stage current source and real input on Linux storage, then sample full load/save.
set -euo pipefail
source_dir=${1:?repository directory required}
input_file=${2:?STEP input required}
ralist_dir=${3:?local ralist directory required}
run_dir=$(mktemp -d "$HOME/stepladder-cad-perf-XXXXXXXX")
printf 'Run directory: %s\n' "$run_dir"
cp -a "$source_dir/src" "$source_dir/app" "$source_dir/vendor" "$run_dir/"
cp "$source_dir/stepladder.cabal" "$run_dir/"
mkdir "$run_dir/ralist"
cp -a "$ralist_dir/src" "$ralist_dir/ralist.cabal" "$ralist_dir/Setup.hs" "$ralist_dir/LICENSE" "$run_dir/ralist/"
printf 'packages: . ralist\ntests: False\n' > "$run_dir/cabal.project"
cp "$input_file" "$run_dir/input.step"
cp "$0" "$run_dir/profile.sh"
cd "$run_dir"
find src app vendor ralist -type f -print0 | sort -z | xargs -0 sha256sum > sources.sha256
sha256sum input.step stepladder.cabal profile.sh > inputs.sha256
ghc --version > toolchain.txt
cabal --version >> toolchain.txt
perf --version >> toolchain.txt
printf '%s\n' 'Whole-file ByteString; direct generic STEP Core construction; Builder save. Not full semantic CAD loading.' > strategy.txt
cabal build exe:stepladder --disable-tests --builddir=dist-perf -O2 --ghc-options=-g2 > build.log 2>&1
executable=$(cabal list-bin exe:stepladder --disable-tests --builddir=dist-perf -O2 --ghc-options=-g2)
# Timer sampling works on WSL without virtualized hardware performance counters.
/usr/bin/time -v -o timing.txt perf record -e cpu-clock:u -F 499 --call-graph dwarf,16384 -o load-save.data -- "$executable" input.step saved.step > command.log 2>&1
perf report -i load-save.data --stdio --no-children --percent-limit 0.5 > profile.txt 2>&1
perf report -i load-save.data --stdio --no-children -g none --percent-limit 0.5 > flat-profile.txt 2>&1
/usr/bin/time -v -o plain-timing.txt "$executable" input.step saved-plain.step +RTS -s > plain-command.log 2>&1
cmp saved.step saved-plain.step
sha256sum -c sources.sha256 > source-verification.txt
sha256sum -c inputs.sha256 > input-verification.txt
printf 'Completed: %s\n' "$run_dir"
