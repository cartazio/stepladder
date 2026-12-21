ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST)))/../../..)
OUT ?= /tmp/stepladder-c-sizing
CC = gcc
CFLAGS = -std=c11 -O2 -g2 -Wall -Wextra -Werror
SOURCES := $(ROOT)/experiments/nanbox-slab/c/scan.c \
           $(ROOT)/experiments/mixed-layout/direct/mapped-file.c \
           $(ROOT)/experiments/mixed-layout/direct/gate.c

.PHONY: all
all: $(OUT)/step-size-c-table $(OUT)/step-size-c-bools

$(OUT):
	mkdir -p $@

$(OUT)/step-size-c-table: $(SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=1 $(SOURCES) -o $@

$(OUT)/step-size-c-bools: $(SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 $(SOURCES) -o $@
