#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#include "mark-avx2.h"

#ifndef WHOLE_FILE
#define WHOLE_FILE 1
#endif
#ifndef FLAT_LOOP
#define FLAT_LOOP 0
#endif
#ifndef SL_CHUNK_BLOCKS
#define SL_CHUNK_BLOCKS 64
#endif
#define SL_RING_BLOCKS (SL_CHUNK_BLOCKS * 2)
#define SL_RING_MASK   (SL_RING_BLOCKS - 1)
_Static_assert((SL_CHUNK_BLOCKS & (SL_CHUNK_BLOCKS - 1)) == 0, "SL_CHUNK_BLOCKS must be power of 2");

typedef enum { AGGREGATE, TYPED, NAMED, COMPLEX, HEADER, EXCHANGE,
               SECTION, ASSIGNMENT } Tag;
typedef struct { Tag tag; size_t depth; } Frame;
typedef struct { size_t final_words, peak_words; } SlabSizing;

typedef struct {
    const unsigned char *input;
    size_t length, frontier, depth, peak, entities;
    Frame *frames;
    size_t frame_count, frame_capacity, max_frames;

    /* Bitmask cursor */
    size_t nwords;
    size_t filled;
    size_t sb, eb;
    uint64_t sw, ew;
    size_t cur_pos;
    unsigned char cur_byte;
    bool has_cur;

    SlMarkState mark;
#if WHOLE_FILE
    uint64_t *starts;
    uint64_t *ends;
    uint64_t *dots;
#else
    uint64_t starts[SL_RING_BLOCKS];
    uint64_t ends[SL_RING_BLOCKS];
    uint64_t dots[SL_RING_BLOCKS];
#endif
} Scan;

#define WORD_LIMIT UINT64_C(0x1000000000000)

static _Noreturn void fail(const Scan *s, const char *reason) {
    fprintf(stderr, "byte %zu: %s\n", s->cur_pos, reason);
    exit(EXIT_FAILURE);
}

static inline size_t slot(size_t b) {
#if WHOLE_FILE
    return b;
#else
    return b & SL_RING_MASK;
#endif
}

SL_MARK_TARGET static bool refill_chunk(Scan *s) {
#if WHOLE_FILE
    (void)s;
    return false;
#else
    if (s->filled >= s->nwords) return false;
    size_t base = s->filled;
    size_t cnt = s->nwords - base < SL_CHUNK_BLOCKS ? s->nwords - base : SL_CHUNK_BLOCKS;
    size_t off = base & SL_RING_MASK;
    if (!sl_mark_blocks(&s->mark, s->input, s->length, base, cnt,
                        s->starts + off, s->ends + off, s->dots + off)) {
        fprintf(stderr, "byte %zu: %s\n", s->mark.error_pos, s->mark.error);
        exit(EXIT_FAILURE);
    }
    s->filled += cnt;
    if (s->filled == s->nwords) {
        if (!sl_mark_finish(&s->mark, s->length, base, s->ends + off)) {
            fprintf(stderr, "byte %zu: %s\n", s->mark.error_pos, s->mark.error);
            exit(EXIT_FAILURE);
        }
    }
    return true;
#endif
}

SL_MARK_TARGET static inline void advance_start(Scan *s) {
    uint64_t w = s->sw;
    while (!w) {
        if (++s->sb >= s->filled) {
            if (!refill_chunk(s)) {
                s->has_cur = false;
                s->cur_byte = 0;
                s->cur_pos = s->length;
                return;
            }
        }
        w = s->starts[slot(s->sb)];
    }
    size_t pos = (s->sb << 6) + (size_t)_tzcnt_u64(w);
    s->sw = _blsr_u64(w);
    s->cur_pos = pos;
    s->cur_byte = s->input[pos];
    s->has_cur = true;
}

SL_MARK_TARGET static inline void consume_token(Scan *s, size_t *out_start, size_t *out_end) {
    if (!s->has_cur) fail(s, "unexpected end of input");
    if (sl_mark_punct(s->cur_byte)) fail(s, "expected token");
    *out_start = s->cur_pos;

    uint64_t w = s->ew;
    while (!w) {
        if (++s->eb >= s->filled) {
            if (!refill_chunk(s)) fail(s, "missing token end");
        }
        w = s->ends[slot(s->eb)];
    }
    size_t end = (s->eb << 6) + (size_t)_tzcnt_u64(w);
    s->ew = _blsr_u64(w);
    *out_end = end;

    /* Keep sb synchronized with eb across multi-block tokens: guarantees zero
     * skipped empty start words AND prevents ring wraparound on huge tokens. */
    if (s->eb > s->sb) {
        s->sb = s->eb;
        s->sw = s->starts[slot(s->eb)] & (~UINT64_C(0) << (end & 63));
    }
    advance_start(s);
}

static inline unsigned char peek(const Scan *s) {
    return s->cur_byte;
}

SL_MARK_TARGET static inline void punct(Scan *s, unsigned char c) {
    if (!s->has_cur || s->cur_byte != c) fail(s, "unexpected punctuation");
    advance_start(s);
}

static inline bool token_is(const Scan *s, size_t start, size_t end, const char *name) {
    size_t n = strlen(name);
    return end - start == n && memcmp(s->input + start, name, n) == 0;
}

SL_MARK_TARGET static void keyword(Scan *s, const char *name) {
    size_t start, end;
    consume_token(s, &start, &end);
    if (!token_is(s, start, end, name)) fail(s, "unexpected section keyword");
    punct(s, ';');
}

static inline void peak(Scan *s) {
    size_t used = s->frontier + s->depth;
    if (used > s->peak) s->peak = used;
}

static inline void storage(Scan *s, size_t words) {
    if (words > WORD_LIMIT - s->frontier || s->depth == WORD_LIMIT) fail(s, "slab size overflow");
    s->frontier += words;
    ++s->depth;
    peak(s);
}

static inline size_t atom_words(Scan *s, size_t bytes) {
    if (bytes > SIZE_MAX - 7) fail(s, "atom size overflow");
    return 1 + (bytes + 7) / 8;
}

static void open_frame(Scan *s, Tag tag) {
    if (s->depth > WORD_LIMIT - 2) fail(s, "stack size overflow");
    if (s->frame_count == s->frame_capacity) {
        size_t cap = s->frame_capacity ? s->frame_capacity * 2 : 16;
        if (cap < s->frame_capacity || cap > SIZE_MAX / sizeof(Frame)) fail(s, "frame size overflow");
        Frame *p = realloc(s->frames, cap * sizeof(Frame));
        if (!p) fail(s, "frame allocation failed");
        s->frames = p; s->frame_capacity = cap;
    }
    s->depth += 2;
    s->frames[s->frame_count++] = (Frame){tag, s->depth};
    if (s->frame_count > s->max_frames) s->max_frames = s->frame_count;
    peak(s);
}

static void close_frame(Scan *s) {
    if (!s->frame_count) fail(s, "empty frame stack");
    Frame f = s->frames[--s->frame_count];
    size_t n = s->depth - f.depth;
    if (f.tag == TYPED && n != 2) fail(s, "typed value needs one argument");
    if (f.tag == EXCHANGE && n < 2) fail(s, "missing DATA section");
    if (n >= WORD_LIMIT - s->frontier) fail(s, "slab size overflow");
    s->frontier += 1 + n;
    peak(s);
    s->depth = f.depth - 1;
}

SL_MARK_TARGET static inline void named_body(Scan *s, Tag tag, size_t length) {
    open_frame(s, tag);
    storage(s, atom_words(s, length));
    punct(s, '(');
}

SL_MARK_TARGET static inline void named(Scan *s, Tag tag) {
    size_t start, end;
    consume_token(s, &start, &end);
    named_body(s, tag, end - start);
}

static inline bool has_dot_range(const Scan *s, size_t start, size_t end) {
    size_t sb = start >> 6;
    size_t eb = (end - 1) >> 6;
    uint64_t lo_mask = ~UINT64_C(0) << (start & 63);
    uint64_t hi_mask = ~UINT64_C(0) >> (63 - ((end - 1) & 63));
    if (sb == eb) return (s->dots[slot(sb)] & lo_mask & hi_mask) != 0;
#if !WHOLE_FILE
    if (eb - sb >= SL_RING_BLOCKS - SL_CHUNK_BLOCKS) {
        for (size_t p = start; p < end; ++p)
            if (s->input[p] == '.') return true;
        return false;
    }
#endif
    if (s->dots[slot(sb)] & lo_mask) return true;
    for (size_t b = sb + 1; b < eb; ++b)
        if (s->dots[slot(b)]) return true;
    return (s->dots[slot(eb)] & hi_mask) != 0;
}

SL_MARK_TARGET static inline void numeric(Scan *s) {
    size_t start, end;
    consume_token(s, &start, &end);
    bool real = has_dot_range(s, start, end);
    bool boxed = false;
    if (!real && end - start >= 15) {
        const unsigned char *bound = (const unsigned char *)
            (s->input[start] == '-' ? "140737488355328" : "140737488355327");
        size_t p = start;
        if (s->input[start] == '+' || s->input[start] == '-') ++p;
        unsigned digits = 0;
        int order = 0;
        for (; p < end; ++p) {
            unsigned char c = s->input[p];
            if (c >= '0' && c <= '9' && (digits || c != '0')) {
                if (digits < 15 && !order) order = (c > bound[digits]) - (c < bound[digits]);
                if (digits < 16) ++digits;
            }
        }
        boxed = digits > 15 || (digits == 15 && order > 0);
    }
    storage(s, boxed ? 2 : 0);
}

SL_MARK_TARGET static inline void scalar(Scan *s) {
    unsigned char c = peek(s);
    if (!c) fail(s, "unexpected end of input");
    if (c != '$' && c != '*' && c != '#' && c != '\'' && c != '"' && c != '.') {
        numeric(s);
        return;
    }
    size_t start, end;
    consume_token(s, &start, &end);
    size_t words = 0;
    if (c == '#') words = 2;
    else if (c == '\'' || c == '"' || (c == '.' && end - start >= 3 && s->input[end - 1] == '.'))
        words = atom_words(s, end - start);
    storage(s, words);
}

#if FLAT_LOOP
SL_MARK_TARGET static void parse_arg_tree(Scan *s, size_t target_frames) {
    if (peek(s) == ')') goto close_top;
    for (;;) {
        unsigned char c = peek(s);
        if (c == '(') {
            open_frame(s, AGGREGATE);
            advance_start(s);
            if (peek(s) == ')') goto close_top;
            continue;
        }
        if (c == '!' || c == '_' || (c >= 'A' && c <= 'Z')) {
            named(s, TYPED);
            if (peek(s) == ')') goto close_top;
            continue;
        }
        scalar(s);
        if (peek(s) == ',') { advance_start(s); continue; }
    close_top:
        for (;;) {
            punct(s, ')');
            close_frame(s);
            if (s->frame_count == target_frames) return;
            if (peek(s) == ',') { advance_start(s); break; }
        }
    }
}
#endif

SL_MARK_TARGET static SlabSizing scan(Scan *s) {
#if !FLAT_LOOP
    enum { HEADERS, SECTIONS, ASSIGNMENTS, RECORD, VALUE, ARGUMENTS, AFTER, DONE } phase = HEADERS;
#endif
    s->nwords = (s->length >> 6) + 1;
    sl_mark_init(&s->mark);
#if WHOLE_FILE
    s->starts = malloc(s->nwords * sizeof(uint64_t));
    s->ends   = malloc(s->nwords * sizeof(uint64_t));
    s->dots   = malloc(s->nwords * sizeof(uint64_t));
    if (!s->starts || !s->ends || !s->dots) { perror("malloc"); exit(EXIT_FAILURE); }
    if (!sl_mark_blocks(&s->mark, s->input, s->length, 0, s->nwords,
                        s->starts, s->ends, s->dots) ||
        !sl_mark_finish(&s->mark, s->length, 0, s->ends)) {
        fprintf(stderr, "byte %zu: %s\n", s->mark.error_pos, s->mark.error);
        exit(EXIT_FAILURE);
    }
    s->filled = s->nwords;
#else
    s->filled = 0;
    refill_chunk(s);
#endif
    s->sb = 0;
    s->eb = 0;
    s->sw = s->starts[0];
    s->ew = s->ends[0];
    advance_start(s);

    keyword(s, "ISO-10303-21");
    keyword(s, "HEADER");
    open_frame(s, EXCHANGE);
    open_frame(s, HEADER);
#if FLAT_LOOP
    /* HEADER entities */
    for (;;) {
        size_t start, end;
        consume_token(s, &start, &end);
        bool last = token_is(s, start, end, "ENDSEC");
        if (last && peek(s) == ';') { punct(s, ';'); close_frame(s); break; }
        size_t saved = s->frame_count;
        named_body(s, NAMED, end - start);
        parse_arg_tree(s, saved);
        punct(s, ';');
    }
    /* DATA sections */
    for (;;) {
        size_t start, end;
        consume_token(s, &start, &end);
        bool data = token_is(s, start, end, "DATA");
        bool last = token_is(s, start, end, "END-ISO-10303-21");
        if (data) {
            open_frame(s, SECTION);
            if (peek(s) == '(') {
                size_t saved = s->frame_count;
                open_frame(s, AGGREGATE);
                advance_start(s);
                parse_arg_tree(s, saved);
                punct(s, ';');
            } else {
                storage(s, 0);
                punct(s, ';');
            }
            while (peek(s) == '#') {
                open_frame(s, ASSIGNMENT);
                size_t astart, aend;
                consume_token(s, &astart, &aend);
                storage(s, 2);
                punct(s, '=');
                if (peek(s) == '(') {
                    advance_start(s);
                    open_frame(s, COMPLEX);
                    do {
                        size_t saved = s->frame_count;
                        named(s, NAMED);
                        parse_arg_tree(s, saved);
                    } while (peek(s) != ')');
                    advance_start(s);
                    close_frame(s);
                } else {
                    size_t saved = s->frame_count;
                    named(s, NAMED);
                    parse_arg_tree(s, saved);
                }
                punct(s, ';');
                close_frame(s);
                ++s->entities;
            }
            keyword(s, "ENDSEC");
            close_frame(s);
        } else if (last) {
            punct(s, ';');
            close_frame(s);
            break;
        } else {
            fail(s, "unsupported exchange section");
        }
    }
    if (s->has_cur || s->frame_count || s->depth != 1) fail(s, "incomplete scan");
    return (SlabSizing){s->frontier, s->peak};
#else
    for (;;) switch (phase) {
    case HEADERS: {
        size_t start, end;
        consume_token(s, &start, &end);
        bool last = token_is(s, start, end, "ENDSEC");
        if (last && peek(s) == ';') { punct(s, ';'); close_frame(s); phase = SECTIONS; }
        else { named_body(s, NAMED, end - start); phase = ARGUMENTS; }
        break;
    }
    case SECTIONS: {
        size_t start, end;
        consume_token(s, &start, &end);
        bool data = token_is(s, start, end, "DATA");
        bool last = token_is(s, start, end, "END-ISO-10303-21");
        if (data) {
            open_frame(s, SECTION);
            if (peek(s) == '(') { open_frame(s, AGGREGATE); punct(s, '('); phase = ARGUMENTS; }
            else { storage(s, 0); punct(s, ';'); phase = ASSIGNMENTS; }
        } else if (last) { punct(s, ';'); close_frame(s); phase = DONE; }
        else fail(s, "unsupported exchange section");
        break;
    }
    case ASSIGNMENTS:
        if (peek(s) == '#') {
            open_frame(s, ASSIGNMENT);
            size_t start, end;
            consume_token(s, &start, &end);
            storage(s, 2);
            punct(s, '=');
            phase = RECORD;
        } else { keyword(s, "ENDSEC"); close_frame(s); phase = SECTIONS; }
        break;
    case RECORD:
        if (peek(s) == '(') { punct(s, '('); open_frame(s, COMPLEX); }
        named(s, NAMED);
        phase = ARGUMENTS;
        break;
    case VALUE: {
        unsigned char c = peek(s);
        if (c == '(') { open_frame(s, AGGREGATE); punct(s, '('); phase = ARGUMENTS; }
        else if (c == '!' || c == '_' || (c >= 'A' && c <= 'Z')) { named(s, TYPED); phase = ARGUMENTS; }
        else { scalar(s); phase = AFTER; }
        break;
    }
    case ARGUMENTS:
        if (peek(s) == ')') { punct(s, ')'); close_frame(s); phase = AFTER; }
        else phase = VALUE;
        break;
    case AFTER:
        if (!s->frame_count) { phase = DONE; break; }
        switch (s->frames[s->frame_count - 1].tag) {
        case AGGREGATE: case TYPED: case NAMED:
            if (peek(s) == ',') { punct(s, ','); phase = VALUE; }
            else { punct(s, ')'); close_frame(s); }
            break;
        case COMPLEX:
            if (peek(s) == ')') { punct(s, ')'); close_frame(s); }
            else { named(s, NAMED); phase = ARGUMENTS; }
            break;
        case HEADER: punct(s, ';'); phase = HEADERS; break;
        case EXCHANGE: phase = SECTIONS; break;
        case SECTION: punct(s, ';'); phase = ASSIGNMENTS; break;
        case ASSIGNMENT:
            punct(s, ';'); close_frame(s); ++s->entities; phase = ASSIGNMENTS; break;
        }
        break;
    case DONE:
        if (s->has_cur || s->frame_count || s->depth != 1) fail(s, "incomplete scan");
        return (SlabSizing){s->frontier, s->peak};
    }
#endif
}

extern int sl_map_file(const char *, unsigned char **, size_t *);
extern void sl_unmap_file(unsigned char *, size_t);
extern void gate(int);

static uint64_t now(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) { perror("clock_gettime"); exit(EXIT_FAILURE); }
    return (uint64_t)t.tv_sec * UINT64_C(1000000000) + (uint64_t)t.tv_nsec;
}

int main(int argc, char **argv) {
    if (argc != 3 || strcmp(argv[1], "--scan-only")) {
        fprintf(stderr, "usage: %s --scan-only INPUT\n", argv[0]);
        return EXIT_FAILURE;
    }
    unsigned char *input;
    size_t length;
    gate(1); uint64_t start = now();
    if (sl_map_file(argv[2], &input, &length)) { perror("mmap"); return EXIT_FAILURE; }
    uint64_t mapped = now();
    Scan s = {.input = input, .length = length};
    SlabSizing result = scan(&s);
    uint64_t stop = now(); gate(0);
    printf("kernel=C-sizing-marked; mode=%s\n", WHOLE_FILE ? "whole-file" : "l1-chunk");
    printf("load_start_ns=%" PRIu64 "\nload_stop_ns=%" PRIu64 "\n", start, stop);
    printf("load_seconds=%.9f\nmmap_seconds=%.9f\nscan_seconds=%.9f\n",
           (stop - start) / 1e9, (mapped - start) / 1e9, (stop - mapped) / 1e9);
    printf("input_bytes=%zu\nscan_MB_per_second=%.9f\nentities=%zu\n", length,
           (double)length * 1000.0 / (double)(stop - mapped), s.entities);
    printf("sized_slab_words=%zu\nsized_peak_arena_words=%zu\n", result.final_words, result.peak_words);
    printf("frame_stack_peak_bytes=%zu\nframe_stack_capacity_bytes=%zu\n",
           s.max_frames * sizeof(Frame), s.frame_capacity * sizeof(Frame));
#if WHOLE_FILE
    free(s.starts); free(s.ends); free(s.dots);
#endif
    free(s.frames);
    sl_unmap_file(input, length);
    return EXIT_SUCCESS;
}
