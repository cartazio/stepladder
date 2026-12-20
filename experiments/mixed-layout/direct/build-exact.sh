#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
mkdir -p dist-pap-exact
clang -O2 -g -target bpf -D__x86_64__ -Wall -Wextra -Werror \
  -c experiments/mixed-layout/direct/pap-exact.bpf.c -o dist-pap-exact/pap-exact.bpf.o
cc -O2 -g -Wall -Wextra -Werror experiments/mixed-layout/direct/pap-exact.c \
  -Wl,-l:libbpf.so.1 -o dist-pap-exact/pap-exact
cc -O2 -g -no-pie -Wall -Wextra -Werror experiments/mixed-layout/direct/pap-exact-test.c \
  -o dist-pap-exact/pap-exact-test
