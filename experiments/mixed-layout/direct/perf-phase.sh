#!/usr/bin/env bash
# Run inside a fresh measurement directory. PERF may name an unpacked perf binary;
# provide its LD_LIBRARY_PATH in the caller's environment when necessary.
set -euo pipefail
mode=${1:?stat, cache-stat, record, cpu-time, ibs-op, ibs-fetch or pap-count}; dst=${2:?new output prefix}; shift 2
case "$mode" in stat|cache-stat|record|cpu-time|ibs-op|ibs-fetch|pap-count) ;; *) echo 'unknown perf mode' >&2; exit 2;; esac
p=${PERF:-perf}
export SL_PERF_CTL="$PWD/$dst.control" SL_PERF_ACK="$PWD/$dst.ack"
for suffix in control ack stat data out err report; do
    test ! -e "$dst.$suffix" || { echo "output exists: $dst.$suffix" >&2; exit 2; }
done
mkfifo "$SL_PERF_CTL" "$SL_PERF_ACK"
trap 'unlink "$SL_PERF_CTL"; unlink "$SL_PERF_ACK"' EXIT
opts=(-D -1 --control "fifo:$SL_PERF_CTL,$SL_PERF_ACK")
command=$mode
case "$mode" in
cache-stat) command=stat; opts+=(-x ';' -e '{L1-dcache-loads:u,L1-dcache-load-misses:u,cache-references:u,cache-misses:u}' -o "$dst.stat");;
pap-count) command=stat; opts+=(-x ';' -e "mem:${PAP_IP:?}:x:u" -o "$dst.stat");;
cpu-time) command=record; opts+=(-k mono -T -P --sample-cpu -m 64M -e cpu-clock -F 997 --call-graph dwarf,32768 -o "$dst.data");;
ibs-op) command=record; opts+=(-k mono -T -P --sample-cpu --raw-samples -m 64M -e ibs_op/cnt_ctl=1/ -c 4194304 -o "$dst.data");;
ibs-fetch) command=record; opts+=(-k mono -T -P --sample-cpu --raw-samples -m 64M -e ibs_fetch/rand_en=1/ -c 262144 -o "$dst.data");;
stat) opts+=(-x ';' -e '{cycles:u,instructions:u,branches:u,branch-misses:u}' -e minor-faults,major-faults,task-clock,context-switches,cpu-migrations -o "$dst.stat");;
record) opts+=(-k mono -e cycles:u -c 500009 -o "$dst.data");;
esac
timeout 240 "$p" "$command" "${opts[@]}" -- taskset -c "${SL_CPU:-2}" "$@" >"$dst.out" 2>"$dst.err"
if [[ $command = record ]]; then
    "$p" evlist -v -i "$dst.data" >"$dst.evlist"
    "$p" report --stdio --no-children --sort symbol -i "$dst.data" --percent-limit 0.1 >"$dst.report"
fi
