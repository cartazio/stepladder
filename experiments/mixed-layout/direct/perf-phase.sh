#!/usr/bin/env bash
# Run inside a fresh measurement directory. PERF may name an unpacked perf binary;
# provide its LD_LIBRARY_PATH in the caller's environment when necessary.
set -euo pipefail
mode=${1:?stat, record, pap-count or pap-targets}; dst=${2:?new output prefix}; shift 2
case "$mode" in stat|record|pap-count|pap-targets) ;; *) echo 'unknown perf mode' >&2; exit 2;; esac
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
pap-count) command=stat; opts+=(-x ';' -e "mem:${PAP_IP:?}:x:u" -o "$dst.stat");;
pap-targets) command=record; opts+=(-k mono --user-regs=AX -e "mem:${PAP_IP:?}:x:u" -c 4001 -o "$dst.data");;
stat) opts+=(-x ';' -e '{cycles:u,instructions:u,branches:u,branch-misses:u}' -e minor-faults,major-faults,task-clock,context-switches,cpu-migrations -o "$dst.stat");;
record) opts+=(-k mono -e cycles:u -c 500009 -o "$dst.data");;
esac
timeout 120 taskset -c "${CPU:-2}" "$p" "$command" "${opts[@]}" -- "$@" >"$dst.out" 2>"$dst.err"
if [[ $mode = record ]]; then
    "$p" report --stdio --no-children --sort symbol -i "$dst.data" --percent-limit 0.1 >"$dst.report"
fi
