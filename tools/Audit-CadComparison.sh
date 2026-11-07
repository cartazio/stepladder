#!/usr/bin/env bash
# Author: Carter Schonwald
# Revalidate completed comparison evidence independently of the launch script.
set -euo pipefail
run_dir=${1:?Comparison directory required}
baseline=${2:?Baseline directory containing saved-plain.step and scania-plain.step required}
cd "$run_dir"
sha256sum --check --quiet sources.sha256
count=0
for timing in *.time; do
    name=${timing%.time}
    grep -Eq 'Exit status: 0$' "$timing"
    sha256sum --check --quiet "$name.sha256"
    case "$name" in
        voron-*) reference="$baseline/saved-plain.step" ;;
        scania-*) reference="$baseline/scania-plain.step" ;;
        *) printf 'Unknown workload: %s\n' "$name" >&2; exit 1 ;;
    esac
    cmp "$reference" "$name.step"
    count=$((count + 1))
done
printf 'Verified source manifest and %d successful runs, output hashes and exact output comparisons: %s\n' "$count" "$run_dir"
