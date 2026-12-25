ROOT := $(abspath $(dir $(lastword $(MAKEFILE_LIST)))/../../..)
OUT ?= /tmp/stepladder-c-sizing
CC = gcc
CFLAGS = -std=c11 -O2 -g2 -Wall -Wextra -Werror
CLASSIFIER_HEADER := $(ROOT)/experiments/nanbox-slab/c/delimiter-avx2.h
SOURCES := $(ROOT)/experiments/nanbox-slab/c/scan.c \
           $(ROOT)/experiments/mixed-layout/direct/mapped-file.c \
           $(ROOT)/experiments/mixed-layout/direct/gate.c

.PHONY: all
all: $(OUT)/step-size-c-table \
     $(OUT)/step-size-c-bools \
     $(OUT)/step-size-c-avx2-token \
     $(OUT)/step-size-c-avx2-numeric \
     $(OUT)/step-produce-c-slab \
     $(OUT)/step-produce-c-malloc \
     $(OUT)/step-produce-c-populate-arena \
     $(OUT)/step-produce-c-populate-copy \
     $(OUT)/step-produce-c-avx2-token \
     $(OUT)/step-produce-c-avx2-cache \
     $(OUT)/step-produce-c-avx2-fused \
     $(OUT)/step-produce-c-avx2-cached-fused \
     $(OUT)/step-produce-c-simd-digits \
     $(OUT)/step-produce-c-fast-decimal \
     $(OUT)/step-mark-c \
     $(OUT)/step-size-c-mark-whole \
     $(OUT)/step-size-c-mark-l1 \
     $(OUT)/step-produce-c-mark-whole \
     $(OUT)/step-produce-c-mark-l1 \
     $(OUT)/step-produce-c-mark-whole-fast \
     $(OUT)/step-produce-c-mark-l1-fast \
     $(OUT)/step-size-c-mark-l1-flat \
     $(OUT)/step-produce-c-mark-l1-flat-fast \
     $(OUT)/step-size-c-mark-rev \
     $(OUT)/step-produce-c-mark-rev \
     $(OUT)/step-produce-c-dragon \
     $(OUT)/step-presyntax-test \
     $(OUT)/step-produce-c-nway

$(OUT):
	mkdir -p $@

$(OUT)/step-size-c-table: $(SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=1 $(SOURCES) -o $@

$(OUT)/step-size-c-bools: $(SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 $(SOURCES) -o $@

$(OUT)/step-size-c-avx2-token: $(SOURCES) $(CLASSIFIER_HEADER) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 -DAVX2_TOKEN_SCAN=1 $(SOURCES) -o $@

$(OUT)/step-size-c-avx2-numeric: $(SOURCES) $(CLASSIFIER_HEADER) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 -DAVX2_TOKEN_SCAN=1 -DAVX2_NUMERIC_SCAN=1 $(SOURCES) -o $@

PRODUCER_SOURCES := $(ROOT)/experiments/nanbox-slab/c/produce.c \
                    $(ROOT)/experiments/mixed-layout/direct/mapped-file.c \
                    $(ROOT)/experiments/mixed-layout/direct/gate.c

# AVX2 is confined to the annotated token scanner; other functions retain
# the baseline compiler target. Run on AVX2/BMI1 hosts (the measured 5950X).
$(OUT)/step-produce-c-avx2-token: $(PRODUCER_SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 -DOBJECT_MALLOC=0 -DAVX2_TOKEN_SCAN=1 $(PRODUCER_SOURCES) -o $@

$(OUT)/step-produce-c-avx2-cache: $(PRODUCER_SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 -DOBJECT_MALLOC=0 -DAVX2_TOKEN_SCAN=1 -DAVX2_MASK_CACHE=1 $(PRODUCER_SOURCES) -o $@

$(OUT)/step-produce-c-avx2-fused: $(PRODUCER_SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 -DOBJECT_MALLOC=0 -DAVX2_TOKEN_SCAN=1 -DFUSED_NUMBER_CLASSIFY=1 $(PRODUCER_SOURCES) -o $@

$(OUT)/step-produce-c-avx2-cached-fused: $(PRODUCER_SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 -DOBJECT_MALLOC=0 -DAVX2_TOKEN_SCAN=1 -DAVX2_MASK_CACHE=1 -DFUSED_NUMBER_CLASSIFY=1 $(PRODUCER_SOURCES) -o $@

$(OUT)/step-produce-c-simd-digits: $(PRODUCER_SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 -DOBJECT_MALLOC=0 -DAVX2_TOKEN_SCAN=1 -DSIMD_INTEGER_DIGITS=1 $(PRODUCER_SOURCES) -o $@

FAST_DECIMAL_SOURCE := $(ROOT)/experiments/nanbox-slab/c/fast-decimal.c
FAST_DECIMAL_HEADERS := $(ROOT)/experiments/nanbox-slab/c/fast-decimal.h \
                        $(ROOT)/experiments/nanbox-slab/c/vendor/ffc.h

$(OUT)/step-produce-c-fast-decimal: $(PRODUCER_SOURCES) $(FAST_DECIMAL_SOURCE) $(FAST_DECIMAL_HEADERS) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 -DOBJECT_MALLOC=0 -DAVX2_TOKEN_SCAN=1 -DFAST_DECIMAL=1 $(PRODUCER_SOURCES) $(FAST_DECIMAL_SOURCE) -o $@

$(OUT)/step-produce-c-slab: $(PRODUCER_SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 -DOBJECT_MALLOC=0 $(PRODUCER_SOURCES) -o $@

$(OUT)/step-produce-c-malloc: $(PRODUCER_SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 -DOBJECT_MALLOC=1 $(PRODUCER_SOURCES) -o $@

$(OUT)/step-produce-c-populate-arena: $(PRODUCER_SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 -DOBJECT_MALLOC=0 -DPOPULATE_ARENA=1 $(PRODUCER_SOURCES) -o $@

$(OUT)/step-produce-c-populate-copy: $(PRODUCER_SOURCES) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DDELIMITER_TABLE=0 -DOBJECT_MALLOC=0 -DPOPULATE_COPY=1 $(PRODUCER_SOURCES) -o $@

$(OUT)/step-produce-c-avx2-token $(OUT)/step-produce-c-avx2-cache \
$(OUT)/step-produce-c-avx2-fused $(OUT)/step-produce-c-avx2-cached-fused \
$(OUT)/step-produce-c-simd-digits $(OUT)/step-produce-c-fast-decimal: $(CLASSIFIER_HEADER)


MARK_HEADER := $(ROOT)/experiments/nanbox-slab/c/mark-avx2.h
SHARED_SUPPORT := $(ROOT)/experiments/mixed-layout/direct/mapped-file.c \
                  $(ROOT)/experiments/mixed-layout/direct/gate.c

$(OUT)/step-mark-c: $(ROOT)/experiments/nanbox-slab/c/mark.c $(MARK_HEADER) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE $(ROOT)/experiments/nanbox-slab/c/mark.c $(SHARED_SUPPORT) -o $@

$(OUT)/step-size-c-mark-whole: $(ROOT)/experiments/nanbox-slab/c/scan-marked.c $(MARK_HEADER) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DWHOLE_FILE=1 $(ROOT)/experiments/nanbox-slab/c/scan-marked.c $(SHARED_SUPPORT) -o $@

$(OUT)/step-size-c-mark-l1: $(ROOT)/experiments/nanbox-slab/c/scan-marked.c $(MARK_HEADER) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DWHOLE_FILE=0 $(ROOT)/experiments/nanbox-slab/c/scan-marked.c $(SHARED_SUPPORT) -o $@

$(OUT)/step-produce-c-mark-whole: $(ROOT)/experiments/nanbox-slab/c/produce-marked.c $(MARK_HEADER) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DWHOLE_FILE=1 $(ROOT)/experiments/nanbox-slab/c/produce-marked.c $(SHARED_SUPPORT) -o $@

$(OUT)/step-produce-c-mark-l1: $(ROOT)/experiments/nanbox-slab/c/produce-marked.c $(MARK_HEADER) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DWHOLE_FILE=0 $(ROOT)/experiments/nanbox-slab/c/produce-marked.c $(SHARED_SUPPORT) -o $@

$(OUT)/step-produce-c-mark-whole-fast: $(ROOT)/experiments/nanbox-slab/c/produce-marked.c $(MARK_HEADER) $(FAST_DECIMAL_SOURCE) $(FAST_DECIMAL_HEADERS) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DWHOLE_FILE=1 -DSIMD_INTEGER_DIGITS=1 -DFAST_DECIMAL=1 $(ROOT)/experiments/nanbox-slab/c/produce-marked.c $(FAST_DECIMAL_SOURCE) $(SHARED_SUPPORT) -o $@

$(OUT)/step-produce-c-mark-l1-fast: $(ROOT)/experiments/nanbox-slab/c/produce-marked.c $(MARK_HEADER) $(FAST_DECIMAL_SOURCE) $(FAST_DECIMAL_HEADERS) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DWHOLE_FILE=0 -DSIMD_INTEGER_DIGITS=1 -DFAST_DECIMAL=1 $(ROOT)/experiments/nanbox-slab/c/produce-marked.c $(FAST_DECIMAL_SOURCE) $(SHARED_SUPPORT) -o $@


REV_MARK_HEADER := $(ROOT)/experiments/nanbox-slab/c/mark-rev-avx2.h

$(OUT)/step-size-c-mark-l1-flat: $(ROOT)/experiments/nanbox-slab/c/scan-marked.c $(MARK_HEADER) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DWHOLE_FILE=0 -DFLAT_LOOP=1 -DSL_CHUNK_BLOCKS=512 $(ROOT)/experiments/nanbox-slab/c/scan-marked.c $(SHARED_SUPPORT) -o $@

$(OUT)/step-produce-c-mark-l1-flat-fast: $(ROOT)/experiments/nanbox-slab/c/produce-marked.c $(MARK_HEADER) $(FAST_DECIMAL_SOURCE) $(FAST_DECIMAL_HEADERS) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DWHOLE_FILE=0 -DFLAT_LOOP=1 -DFAST_UINT=1 -DSL_CHUNK_BLOCKS=256 -DSIMD_INTEGER_DIGITS=1 -DFAST_DECIMAL=1 $(ROOT)/experiments/nanbox-slab/c/produce-marked.c $(FAST_DECIMAL_SOURCE) $(SHARED_SUPPORT) -o $@

$(OUT)/step-size-c-mark-rev: $(ROOT)/experiments/nanbox-slab/c/scan-marked-rev.c $(REV_MARK_HEADER) $(MARK_HEADER) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DWHOLE_FILE=0 -DSL_CHUNK_BLOCKS=256 $(ROOT)/experiments/nanbox-slab/c/scan-marked-rev.c $(SHARED_SUPPORT) -o $@

$(OUT)/step-produce-c-mark-rev: $(ROOT)/experiments/nanbox-slab/c/produce-marked-rev.c $(REV_MARK_HEADER) $(MARK_HEADER) $(FAST_DECIMAL_SOURCE) $(FAST_DECIMAL_HEADERS) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -D_GNU_SOURCE -DWHOLE_FILE=0 -DSL_CHUNK_BLOCKS=256 $(ROOT)/experiments/nanbox-slab/c/produce-marked-rev.c $(FAST_DECIMAL_SOURCE) $(SHARED_SUPPORT) -o $@

$(OUT)/step-produce-c-dragon: $(ROOT)/experiments/nanbox-slab/c/produce-dragon.c $(REV_MARK_HEADER) $(MARK_HEADER) $(FAST_DECIMAL_SOURCE) $(FAST_DECIMAL_HEADERS) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -pthread -D_GNU_SOURCE $(ROOT)/experiments/nanbox-slab/c/produce-dragon.c $(FAST_DECIMAL_SOURCE) $(SHARED_SUPPORT) -o $@

$(OUT)/step-presyntax-test: $(ROOT)/experiments/nanbox-slab/c/test_presyntax.c $(ROOT)/experiments/nanbox-slab/c/sl_presyntax.c $(ROOT)/experiments/nanbox-slab/c/sl_presyntax.h $(REV_MARK_HEADER) $(MARK_HEADER) $(FAST_DECIMAL_SOURCE) $(FAST_DECIMAL_HEADERS) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -pthread -D_GNU_SOURCE $(ROOT)/experiments/nanbox-slab/c/test_presyntax.c $(ROOT)/experiments/nanbox-slab/c/sl_presyntax.c $(FAST_DECIMAL_SOURCE) $(SHARED_SUPPORT) -o $@

$(OUT)/step-produce-c-nway: $(ROOT)/experiments/nanbox-slab/c/produce-nway.c $(MARK_HEADER) $(FAST_DECIMAL_SOURCE) $(FAST_DECIMAL_HEADERS) $(SHARED_SUPPORT) | $(OUT)
	$(CC) $(CFLAGS) -pthread -D_GNU_SOURCE $(ROOT)/experiments/nanbox-slab/c/produce-nway.c $(FAST_DECIMAL_SOURCE) $(SHARED_SUPPORT) -o $@