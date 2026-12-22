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

#ifndef AVX2_TOKEN_SCAN
#define AVX2_TOKEN_SCAN 0
#endif
#ifndef AVX2_NUMERIC_SCAN
#define AVX2_NUMERIC_SCAN 0
#endif
#if AVX2_TOKEN_SCAN
#include "delimiter-avx2.h"
#else
#define AVX2_TARGET
#endif
#if AVX2_NUMERIC_SCAN && !AVX2_TOKEN_SCAN
#error numeric scan requires AVX2 token scanning
#endif

/* Counting counterpart of scanSizingSTE. No values, numeric conversions,
   pending value slots, or per-token allocations. The frame vector contains
   only grammar tags and the virtual packed-stack depths. */
typedef enum { AGGREGATE, TYPED, NAMED, COMPLEX, HEADER, EXCHANGE,
               SECTION, ASSIGNMENT } Tag;
typedef struct { Tag tag; size_t depth; } Frame;
typedef struct { size_t final_words, peak_words; } SlabSizing;
typedef struct {
    const unsigned char *input;
    size_t length, cursor, frontier, depth, peak, entities;
    Frame *frames;
    size_t frame_count, frame_capacity, max_frames;
} Scan;

#define WORD_LIMIT UINT64_C(0x1000000000000)

static _Noreturn void fail(const Scan *s, const char *reason) {
    fprintf(stderr, "byte %zu: %s\n", s->cursor, reason);
    exit(EXIT_FAILURE);
}

static bool line_break(unsigned char c) { return c == 10 || c == 13; }

static bool delimiter(unsigned char c) {
#if DELIMITER_TABLE
    static const uint64_t bits[4] = {
        UINT64_C(0x2800930100000000), UINT64_C(0x0000000010000000), 0, 0
    };
    return ((bits[c >> 6] >> (c & 63)) & 1) != 0;
#else
    return c == ' ' || c == '/' || c == '\\' || c == '(' || c == ')' ||
           c == ',' || c == ';' || c == '=';
#endif
}

static unsigned char peek(const Scan *s) {
    return s->cursor == s->length ? 0 : s->input[s->cursor];
}

/* Match the existing shared quote/comment boundary scanner. These controls
   affect boundary recognition only: raw atom byte spans remain untouched. */
static size_t physical_next(const Scan *s, size_t p) {
    while (p < s->length && (s->input[p] < 32 || s->input[p] == 127)) ++p;
    return p < s->length ? p : s->length;
}

static size_t comment_end(Scan *s, size_t p) {
    for (;;) {
        p = physical_next(s, p);
        if (p == s->length) fail(s, "unterminated comment");
        size_t q = physical_next(s, p + 1);
        if (s->input[p] == '*' && q < s->length && s->input[q] == '/') return q + 1;
        ++p;
    }
}

static size_t quote_end(Scan *s, size_t start) {
    unsigned char quote = s->input[start];
    size_t p = start + 1;
    for (;;) {
        p = physical_next(s, p);
        if (p == s->length) fail(s, "unterminated quoted literal");
        size_t q = physical_next(s, p + 1);
        if (quote == '\'' && s->input[p] == '\\') {
            size_t r = physical_next(s, q + 1), t = physical_next(s, r + 1);
            unsigned width = 1;
            if (q < s->length && s->input[q] == '\\') width = 2;
            else if (t < s->length && s->input[q] == 'S' && s->input[r] == '\\') width = 4;
            else if (t < s->length && s->input[t] == '\\' &&
                     ((s->input[q] == 'P' && s->input[r] >= 'A' && s->input[r] <= 'I') ||
                      (s->input[q] == 'X' && (s->input[r] == '0' || s->input[r] == '2' || s->input[r] == '4')))) width = 4;
            else if (r < s->length && s->input[r] == '\\' &&
                     (s->input[q] == 'N' || s->input[q] == 'F' || s->input[q] == 'X')) width = 3;
            while (width--) {
                p = physical_next(s, p);
                if (p == s->length) break;
                ++p;
            }
        } else if (s->input[p] == quote) {
            if (quote == '\'' && q < s->length && s->input[q] == '\'') p = q + 1;
            else return p + 1;
        } else ++p;
    }
}

static void following(Scan *s, size_t p) {
    for (;;) {
        while (p < s->length && line_break(s->input[p])) ++p;
        if (p == s->length) break;
        unsigned char c = s->input[p];
        if (c == ' ') { ++p; continue; }
        if (c == '/' || c == '\\') {
            size_t q = p + 1;
            while (q < s->length && line_break(s->input[q])) ++q;
            if (c == '/' && q < s->length && s->input[q] == '*') {
                p = comment_end(s, q + 1); continue;
            }
            if (c == '\\' && q < s->length && (s->input[q] == 'N' || s->input[q] == 'F')) {
                size_t r = q + 1;
                while (r < s->length && line_break(s->input[r])) ++r;
                if (r < s->length && s->input[r] == '\\') { p = r + 1; continue; }
            }
        }
        break;
    }
    s->cursor = p;
}

static void punct(Scan *s, unsigned char c) {
    if (peek(s) != c) fail(s, "unexpected punctuation");
    following(s, s->cursor + 1);
}

AVX2_TARGET static size_t token_end(Scan *s) {
    size_t start = s->cursor, end = start;
    if (start == s->length) fail(s, "unexpected end of input");
    if (s->input[start] == '\'' || s->input[start] == '"') return quote_end(s, start);
#if AVX2_TOKEN_SCAN
    size_t p = start;
    while (s->length - p >= 32) {
        uint32_t mask = delimiter_mask(_mm256_loadu_si256((const __m256i *)(s->input + p)));
        if (mask) { p += _tzcnt_u32(mask); goto boundary; }
        p += 32;
    }
    while (p < s->length && !delimiter(s->input[p])) ++p;
boundary:
    end = p;
    while (end > start && line_break(s->input[end - 1])) --end;
#else
    for (size_t p = start; p < s->length; ++p) {
        unsigned char c = s->input[p];
        if (line_break(c)) continue;
        if (delimiter(c)) break;
        end = p + 1;
    }
#endif
    if (end == start) fail(s, "expected token");
    return end;
}

static bool token_is(const Scan *s, size_t start, size_t end, const char *name) {
    size_t n = strlen(name);
    return end - start == n && memcmp(s->input + start, name, n) == 0;
}

static void keyword(Scan *s, const char *name) {
    size_t end = token_end(s);
    if (!token_is(s, s->cursor, end, name)) fail(s, "unexpected section keyword");
    following(s, end);
    punct(s, ';');
}

static void peak(Scan *s) {
    size_t used = s->frontier + s->depth;
    if (used > s->peak) s->peak = used;
}

static void storage(Scan *s, size_t words) {
    if (words > WORD_LIMIT - s->frontier || s->depth == WORD_LIMIT) fail(s, "slab size overflow");
    s->frontier += words;
    ++s->depth;
    peak(s);
}

static size_t atom_words(Scan *s, size_t bytes) {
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
    peak(s);                 /* reserve before popping children */
    s->depth = f.depth - 1;   /* pop frame and children, push one reference */
}

static void named_body(Scan *s, Tag tag, size_t length) {
    open_frame(s, tag);
    storage(s, atom_words(s, length));
    punct(s, '(');
}

static void named(Scan *s, Tag tag) {
    size_t start = s->cursor, end = token_end(s);
    following(s, end);
    named_body(s, tag, end - start);
}

#if AVX2_NUMERIC_SCAN
/* Sizing does not decode real values: dot membership and a token boundary
   suffice. Only integer tokens need the existing significant-digit/bound
   comparison that decides between an immediate slot and a full-width box. */
AVX2_TARGET static size_t numeric_end(Scan *s, bool *real) {
    size_t p = s->cursor;
    *real = false;
    while (s->length - p >= 32) {
        __m256i bytes = _mm256_loadu_si256((const __m256i *)(s->input + p));
        uint32_t mask = delimiter_mask(bytes);
        unsigned n = mask ? _tzcnt_u32(mask) : 32;
        uint32_t dots = (uint32_t)_mm256_movemask_epi8(
            _mm256_cmpeq_epi8(bytes, _mm256_set1_epi8('.')));
        *real |= (dots & (uint32_t)((UINT64_C(1) << n) - 1)) != 0;
        p += n;
        if (mask) goto boundary;
    }
    while (p < s->length && !delimiter(s->input[p])) {
        *real |= s->input[p] == '.';
        ++p;
    }
boundary:
    while (p > s->cursor && line_break(s->input[p - 1])) --p;
    return p;
}
#endif

static void numeric(Scan *s) {
    size_t start = s->cursor, p = start, end = start;
    const unsigned char *bound = (const unsigned char *)
        (s->input[start] == '-' ? "140737488355328" : "140737488355327");
    if (s->input[start] == '+' || s->input[start] == '-') end = ++p;
    unsigned digits = 0;
    int order = 0;
    bool real = false;
#if AVX2_NUMERIC_SCAN
    end = numeric_end(s, &real);
    if (!real) for (; p < end; ++p) {
        unsigned char c = s->input[p];
        if (c >= '0' && c <= '9' && (digits || c != '0')) {
            if (digits < 15 && !order) order = (c > bound[digits]) - (c < bound[digits]);
            if (digits < 16) ++digits;
        }
    }
#else
    for (; p < s->length; ++p) {
        unsigned char c = s->input[p];
        if (line_break(c)) continue;
        if (delimiter(c)) break;
        end = p + 1;
        if (c == '.') real = true;
        else if (!real && c >= '0' && c <= '9' && (digits || c != '0')) {
            if (digits < 15 && !order) order = (c > bound[digits]) - (c < bound[digits]);
            if (digits < 16) ++digits;
        }
    }
#endif
    if (end == start) fail(s, "expected numeric token");
    bool boxed = !real && (digits > 15 || (digits == 15 && order > 0));
    following(s, end);
    storage(s, boxed ? 2 : 0);
}

static void scalar(Scan *s) {
    unsigned char c = peek(s);
    if (!c) fail(s, "unexpected end of input");
    if (c != '$' && c != '*' && c != '#' && c != '\'' && c != '"' && c != '.') {
        numeric(s); return;
    }
    size_t start = s->cursor, end = token_end(s), words = 0;
    if (c == '#') words = 2;
    else if (c == '\'' || c == '"' || (c == '.' && end-start >= 3 && s->input[end-1] == '.'))
        words = atom_words(s, end-start);
    following(s, end);
    storage(s, words);
}

static SlabSizing scan(Scan *s) {
    enum { HEADERS, SECTIONS, ASSIGNMENTS, RECORD, VALUE, ARGUMENTS, AFTER, DONE } phase = HEADERS;
    following(s, 0);
    keyword(s, "ISO-10303-21"); keyword(s, "HEADER");
    open_frame(s, EXCHANGE); open_frame(s, HEADER);
    for (;;) switch (phase) {
    case HEADERS: {
        size_t start = s->cursor, end = token_end(s);
        bool last = token_is(s, start, end, "ENDSEC");
        following(s, end);
        if (last && peek(s) == ';') { punct(s, ';'); close_frame(s); phase = SECTIONS; }
        else { named_body(s, NAMED, end-start); phase = ARGUMENTS; }
        break;
    }
    case SECTIONS: {
        size_t start = s->cursor, end = token_end(s);
        bool data = token_is(s, start, end, "DATA");
        bool last = token_is(s, start, end, "END-ISO-10303-21");
        following(s, end);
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
            open_frame(s, ASSIGNMENT); size_t end = token_end(s);
            following(s, end); storage(s, 2); punct(s, '='); phase = RECORD;
        } else { keyword(s, "ENDSEC"); close_frame(s); phase = SECTIONS; }
        break;
    case RECORD:
        if (peek(s) == '(') { punct(s, '('); open_frame(s, COMPLEX); }
        named(s, NAMED); phase = ARGUMENTS; break;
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
        switch (s->frames[s->frame_count-1].tag) {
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
        if (s->cursor != s->length || s->frame_count || s->depth != 1) fail(s, "incomplete scan");
        return (SlabSizing){s->frontier, s->peak};
    }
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
        fprintf(stderr, "usage: %s --scan-only INPUT\n", argv[0]); return EXIT_FAILURE;
    }
    unsigned char *input;
    size_t length;
    gate(1); uint64_t start = now();
    if (sl_map_file(argv[2], &input, &length)) { perror("mmap"); return EXIT_FAILURE; }
    uint64_t mapped = now();
    Scan s = {.input = input, .length = length};
    SlabSizing result = scan(&s);
    uint64_t stop = now(); gate(0);
    printf("kernel=C-sizing; delimiter=%s\n", DELIMITER_TABLE ? "table" : "boolean");
    printf("avx2_token_scan=%d\navx2_numeric_scan=%d\n", AVX2_TOKEN_SCAN, AVX2_NUMERIC_SCAN);
    printf("load_start_ns=%" PRIu64 "\nload_stop_ns=%" PRIu64 "\n", start, stop);
    printf("load_seconds=%.9f\nmmap_seconds=%.9f\nscan_seconds=%.9f\n",
           (stop-start)/1e9, (mapped-start)/1e9, (stop-mapped)/1e9);
    printf("input_bytes=%zu\nscan_MB_per_second=%.9f\nentities=%zu\n", length,
           (double)length * 1000.0 / (double)(stop-mapped), s.entities);
    printf("sized_slab_words=%zu\nsized_peak_arena_words=%zu\n", result.final_words, result.peak_words);
    printf("frame_stack_peak_bytes=%zu\nframe_stack_capacity_bytes=%zu\n",
           s.max_frames * sizeof(Frame), s.frame_capacity * sizeof(Frame));
    free(s.frames); sl_unmap_file(input, length);
    return EXIT_SUCCESS;
}
