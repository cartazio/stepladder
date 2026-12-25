#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <inttypes.h>
#include <locale.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <time.h>

#include "mark-avx2.h"

#ifndef WHOLE_FILE
#define WHOLE_FILE 1
#endif
#ifndef FLAT_LOOP
#define FLAT_LOOP 0
#endif
#ifndef FAST_UINT
#define FAST_UINT 0
#endif
#ifndef SIMD_INTEGER_DIGITS
#define SIMD_INTEGER_DIGITS 0
#endif
#ifndef FAST_DECIMAL
#define FAST_DECIMAL 0
#endif
#if FAST_DECIMAL
#include "fast-decimal.h"
#endif

/* Standalone STEP pre-syntax NaN-boxed slab producer driven by mark-avx2.h.
 * Produces bit-for-bit identical slabs to produce.c (step-produce-c-slab).
 * WHOLE_FILE=1: full non-incremental Stage-1 bitmask sweep -> Stage-2 build.
 * WHOLE_FILE=0: L1-resident ring-buffered Stage-1 -> Stage-2 build.
 */

#ifndef SL_CHUNK_BLOCKS
#define SL_CHUNK_BLOCKS 64
#endif
#define SL_RING_BLOCKS (SL_CHUNK_BLOCKS * 2)
#define SL_RING_MASK   (SL_RING_BLOCKS - 1)
_Static_assert((SL_CHUNK_BLOCKS & (SL_CHUNK_BLOCKS - 1)) == 0, "SL_CHUNK_BLOCKS must be power of 2");

typedef enum { AGGREGATE, TYPED, NAMED, COMPLEX, HEADER, EXCHANGE,
               SECTION, ASSIGNMENT } Tag;

typedef struct {
    const unsigned char *input;
    size_t length, frontier, depth, entities;
    uint64_t *arena;
    size_t capacity, frame_depth, objects, growths;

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
#define PAYLOAD    UINT64_C(0x0000ffffffffffff)
#define REF        UINT64_C(0x7ff9000000000000)
#define SMALL_INT  UINT64_C(0x7ffa000000000000)
#define INT_BOX    UINT64_C(0x7ffd000000000000)
#define MISSING    UINT64_C(0x7ffb000000000000)
#define DERIVED    UINT64_C(0x7ffc000000000000)

_Static_assert(sizeof(double) == 8 && sizeof(uintptr_t) == 8, "64-bit host required");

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

static inline void ensure(Scan *s, size_t words) {
    if (words >= WORD_LIMIT || s->depth >= WORD_LIMIT - words)
        fail(s, "arena size overflow");
    size_t prefix = s->frontier;
    if (prefix >= WORD_LIMIT - words - s->depth) fail(s, "arena size overflow");
    size_t needed = prefix + s->depth + words;
    if (__builtin_expect(needed <= s->capacity, 1)) return;
    size_t cap = s->capacity;
    while (cap < needed) {
        if (cap >= WORD_LIMIT / 2) fail(s, "arena capacity overflow");
        cap *= 2;
    }
    uint64_t *p = malloc(cap * 8);
    if (!p) fail(s, "arena allocation failed");
    memcpy(p, s->arena, prefix * 8);
    memcpy(p + cap - s->depth, s->arena + s->capacity - s->depth, s->depth * 8);
    free(s->arena); s->arena = p; s->capacity = cap; ++s->growths;
}

static inline void push(Scan *s, uint64_t slot_val) {
    ensure(s, 1);
    s->arena[s->capacity - ++s->depth] = slot_val;
}

static inline uint64_t *object(Scan *s, unsigned kind, size_t count, size_t words,
                               uint64_t *reference) {
    if (count > UINT64_C(0x00ffffffffffffff) || words >= WORD_LIMIT - s->frontier)
        fail(s, "object size overflow");
    ensure(s, words);
    uint64_t *p = s->arena + s->frontier;
    *reference = REF | s->frontier;
    s->frontier += words; ++s->objects;
    p[0] = ((uint64_t)count << 8) | kind;
    return p;
}

static inline void atom(Scan *s, unsigned kind, size_t start, size_t end) {
    size_t bytes = end - start, words = 1 + (bytes + 7) / 8;
    uint64_t ref;
    uint64_t *p = object(s, kind, bytes, words, &ref);
    if (words > 1) p[words - 1] = 0;
    memcpy(p + 1, s->input + start, bytes);
    push(s, ref);
}

static inline void box(Scan *s, unsigned kind, uint64_t payload) {
    uint64_t ref;
    uint64_t *p = object(s, kind, 1, 2, &ref);
    p[1] = payload;
    push(s, kind == 5 ? INT_BOX | (ref & PAYLOAD) : ref);
}

static inline void open_frame(Scan *s, Tag tag) {
    ensure(s, 2);
    s->depth += 2;
    size_t at = s->capacity - s->depth;
    s->arena[at] = s->frame_depth;
    s->arena[at + 1] = tag;
    s->frame_depth = s->depth;
}

static inline Tag frame_tag(const Scan *s) {
    return (Tag)s->arena[s->capacity - s->frame_depth + 1];
}

static inline void close_frame(Scan *s) {
    if (!s->frame_depth) fail(s, "empty frame stack");
    size_t depth = s->frame_depth, previous = s->arena[s->capacity - depth];
    size_t n = s->depth - depth;
    Tag tag = frame_tag(s);
    if (tag == TYPED && n != 2) fail(s, "typed value needs one argument");
    if (tag == EXCHANGE && n < 2) fail(s, "missing DATA section");
    static const unsigned kinds[] = {0, 1, 1, 8, 0, 9, 10, 11};
    uint64_t ref;
    uint64_t *p = object(s, kinds[tag], n, n + 1, &ref);
    size_t first = s->capacity - depth - 1;
    for (size_t i = 0; i < n; ++i) p[i + 1] = s->arena[first - i];
    s->depth = depth - 2; s->frame_depth = previous;
    push(s, ref);
}

SL_MARK_TARGET static inline void named_body(Scan *s, Tag tag, size_t start, size_t end) {
    open_frame(s, tag);
    atom(s, 2, start, end);
    punct(s, '(');
}

SL_MARK_TARGET static inline void named(Scan *s, Tag tag) {
    size_t start, end;
    consume_token(s, &start, &end);
    named_body(s, tag, start, end);
}

#if SIMD_INTEGER_DIGITS
#define DIGIT_TARGET __attribute__((target("ssse3")))
DIGIT_TARGET static inline bool decimal_group(const unsigned char *p,
        unsigned count, uint32_t *value) {
    uint64_t raw = 0;
    memcpy(&raw, p, count);
    __m128i digits = _mm_sub_epi8(_mm_cvtsi64_si128((long long)raw), _mm_set1_epi8('0'));
    __m128i valid = _mm_cmpeq_epi8(digits, _mm_min_epu8(digits, _mm_set1_epi8(9)));
    unsigned wanted = (1u << count) - 1;
    if (((unsigned)_mm_movemask_epi8(valid) & wanted) != wanted) return false;
    __m128i pairs = _mm_maddubs_epi16(digits,
        _mm_setr_epi8(10,1,10,1,10,1,10,1,0,0,0,0,0,0,0,0));
    __m128i fours = _mm_madd_epi16(pairs, _mm_setr_epi16(100,1,100,1,0,0,0,0));
    uint32_t first = (uint32_t)_mm_cvtsi128_si32(fours);
    *value = count == 4 ? first : first * 10000 +
        (uint32_t)_mm_cvtsi128_si32(_mm_srli_si128(fours, 4));
    return true;
}
#else
#define DIGIT_TARGET
#endif

DIGIT_TARGET static inline uint64_t unsigned_decimal(Scan *s, size_t start, size_t end, uint64_t limit) {
#if FAST_UINT
    /* When Stage 1 proved zero interior CR/LF and length is 1..18 digits with
     * limit >= 10^18-1 (true for all #id refs and signed ints), overflow is
     * mathematically impossible: no division, no overflow check, no CR/LF check. */
    size_t len = end - start;
    if (__builtin_expect(!s->mark.any_interior_break && len >= 1 && len <= 18 &&
                         limit >= UINT64_C(999999999999999999), 1)) {
        const unsigned char *p = s->input + start;
        uint64_t value = 0;
        size_t i = 0;
#if SIMD_INTEGER_DIGITS
        uint32_t chunk;
        while (len - i >= 8 && decimal_group(p + i, 8, &chunk)) {
            value = value * UINT64_C(100000000) + chunk;
            i += 8;
        }
        if (len - i >= 4 && decimal_group(p + i, 4, &chunk)) {
            value = value * UINT64_C(10000) + chunk;
            i += 4;
        }
#endif
        for (; i < len; ++i) {
            unsigned d = (unsigned)(p[i] - '0');
            if (__builtin_expect(d > 9, 0)) fail(s, "invalid decimal integer");
            value = value * 10 + d;
        }
        return value;
    }
#endif
    uint64_t value = 0;
    bool any = false;
    for (size_t p = start; p < end; ++p) {
#if SIMD_INTEGER_DIGITS
        uint32_t chunk;
        if (end - p >= 8 && decimal_group(s->input + p, 8, &chunk)) {
            if (chunk > limit || value > (limit - chunk) / UINT64_C(100000000))
                fail(s, "decimal integer overflow");
            value = value * UINT64_C(100000000) + chunk;
            p += 7; any = true; continue;
        }
        if (end - p >= 4 && decimal_group(s->input + p, 4, &chunk)) {
            if (chunk > limit || value > (limit - chunk) / UINT64_C(10000))
                fail(s, "decimal integer overflow");
            value = value * UINT64_C(10000) + chunk;
            p += 3; any = true; continue;
        }
#endif
        unsigned char c = s->input[p];
        if (sl_mark_line_break(c)) continue;
        if (c < '0' || c > '9') fail(s, "invalid decimal integer");
        unsigned digit = c - '0';
        if (value > limit / 10 || (value == limit / 10 && digit > limit % 10))
            fail(s, "decimal integer overflow");
        value = value * 10 + digit; any = true;
    }
    if (!any) fail(s, "empty decimal integer");
    return value;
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

static inline void number(Scan *s, size_t start, size_t end) {
    bool real = has_dot_range(s, start, end);
    if (real) {
        char local[256], *allocated = NULL;
        const char *text = (const char *)s->input + start;
        size_t n = end - start;
        bool breaks = false;
        if (__builtin_expect(s->mark.any_interior_break, 0)) {
            for (size_t p = start; p < end; ++p)
                if (sl_mark_line_break(s->input[p])) { breaks = true; break; }
        }
        if (__builtin_expect(breaks || end == s->length, 0)) {
            char *dst = local;
            if (n >= sizeof(local)) {
                allocated = malloc(n + 1); dst = allocated;
                if (!dst) fail(s, "numeric temporary allocation failed");
            }
            n = 0;
            for (size_t p = start; p < end; ++p)
                if (!sl_mark_line_break(s->input[p])) dst[n++] = (char)s->input[p];
            dst[n] = 0; text = dst;
        }
        double value;
#if FAST_DECIMAL
        if (!sl_fast_double(text, n, &value)) {
#endif
            char *tail;
            value = strtod(text, &tail);
            if (tail != text + n) fail(s, "invalid real token");
#if FAST_DECIMAL
        }
#endif
        uint64_t bits;
        memcpy(&bits, &value, 8);
        free(allocated);
        if ((bits & UINT64_C(0x7fffffffffffffff)) > UINT64_C(0x7ff0000000000000))
            fail(s, "NaN is not a numeric slot");
        push(s, bits);
    } else {
        bool negative = s->input[start] == '-';
        if (negative || s->input[start] == '+') ++start;
        uint64_t limit = negative ? UINT64_C(0x8000000000000000) : INT64_MAX;
        uint64_t magnitude = unsigned_decimal(s, start, end, limit);
        uint64_t bits = negative ? UINT64_C(0) - magnitude : magnitude;
        if (magnitude <= (negative ? UINT64_C(140737488355328) : UINT64_C(140737488355327)))
            push(s, SMALL_INT | (bits & PAYLOAD));
        else box(s, 5, bits);
    }
}

SL_MARK_TARGET static inline void scalar(Scan *s) {
    unsigned char c = peek(s);
    size_t start, end;
    consume_token(s, &start, &end);
    if (c == '$') push(s, MISSING);
    else if (c == '*') push(s, DERIVED);
    else if (c == '#') {
        uint64_t id = unsigned_decimal(s, start + 1, end, UINT64_MAX);
        if (!id) fail(s, "zero STEP reference");
        box(s, 6, id);
    } else if (c == '\'') atom(s, 3, start, end);
    else if (c == '"') atom(s, 7, start, end);
    else if (c == '.' && end - start >= 3 && s->input[end - 1] == '.') atom(s, 4, start, end);
    else number(s, start, end);
}

#if FLAT_LOOP
SL_MARK_TARGET static void parse_arg_tree(Scan *s, size_t target_frame_depth) {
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
            if (s->frame_depth == target_frame_depth) return;
            if (peek(s) == ',') { advance_start(s); break; }
        }
    }
}
#endif

SL_MARK_TARGET static uint64_t produce(Scan *s, uint64_t *mark_ns_out) {
#if !FLAT_LOOP
    enum { HEADERS, SECTIONS, ASSIGNMENTS, RECORD, VALUE, ARGUMENTS, AFTER, DONE } phase = HEADERS;
#endif

    s->nwords = (s->length >> 6) + 1;
    sl_mark_init(&s->mark);
#if WHOLE_FILE
    struct timespec mt0, mt1;
    clock_gettime(CLOCK_MONOTONIC, &mt0);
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
    clock_gettime(CLOCK_MONOTONIC, &mt1);
    *mark_ns_out = ((uint64_t)mt1.tv_sec - (uint64_t)mt0.tv_sec) * UINT64_C(1000000000)
                 + (uint64_t)mt1.tv_nsec - (uint64_t)mt0.tv_nsec;
    s->filled = s->nwords;
#else
    *mark_ns_out = 0;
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
    for (;;) {
        size_t start, end;
        consume_token(s, &start, &end);
        bool last = token_is(s, start, end, "ENDSEC");
        if (last && peek(s) == ';') { punct(s, ';'); close_frame(s); break; }
        size_t saved = s->frame_depth;
        named_body(s, NAMED, start, end);
        parse_arg_tree(s, saved);
        punct(s, ';');
    }
    for (;;) {
        size_t start, end;
        consume_token(s, &start, &end);
        bool data = token_is(s, start, end, "DATA");
        bool last = token_is(s, start, end, "END-ISO-10303-21");
        if (data) {
            open_frame(s, SECTION);
            if (peek(s) == '(') {
                size_t saved = s->frame_depth;
                open_frame(s, AGGREGATE);
                advance_start(s);
                parse_arg_tree(s, saved);
                punct(s, ';');
            } else {
                push(s, MISSING);
                punct(s, ';');
            }
            while (peek(s) == '#') {
                open_frame(s, ASSIGNMENT);
                scalar(s);
                punct(s, '=');
                if (peek(s) == '(') {
                    advance_start(s);
                    open_frame(s, COMPLEX);
                    do {
                        size_t saved = s->frame_depth;
                        named(s, NAMED);
                        parse_arg_tree(s, saved);
                    } while (peek(s) != ')');
                    advance_start(s);
                    close_frame(s);
                } else {
                    size_t saved = s->frame_depth;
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
    if (s->has_cur || s->frame_depth || s->depth != 1) fail(s, "incomplete scan");
    return s->arena[s->capacity - 1];
#else
    for (;;) switch (phase) {
    case HEADERS: {
        size_t start, end;
        consume_token(s, &start, &end);
        bool last = token_is(s, start, end, "ENDSEC");
        if (last && peek(s) == ';') { punct(s, ';'); close_frame(s); phase = SECTIONS; }
        else { named_body(s, NAMED, start, end); phase = ARGUMENTS; }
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
            else { push(s, MISSING); punct(s, ';'); phase = ASSIGNMENTS; }
        } else if (last) { punct(s, ';'); close_frame(s); phase = DONE; }
        else fail(s, "unsupported exchange section");
        break;
    }
    case ASSIGNMENTS:
        if (peek(s) == '#') {
            open_frame(s, ASSIGNMENT); scalar(s); punct(s, '='); phase = RECORD;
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
        if (!s->frame_depth) { phase = DONE; break; }
        switch (frame_tag(s)) {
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
        if (s->has_cur || s->frame_depth || s->depth != 1) fail(s, "incomplete scan");
        return s->arena[s->capacity - 1];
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
    if ((argc != 3 && argc != 5) || strcmp(argv[1], "--load-only") ||
        (argc == 5 && strcmp(argv[3], "--dump"))) {
        fprintf(stderr, "usage: %s --load-only INPUT [--dump SLAB]\n", argv[0]);
        return EXIT_FAILURE;
    }
    if (!setlocale(LC_NUMERIC, "C")) { perror("setlocale"); return EXIT_FAILURE; }
    unsigned char *input;
    size_t length;
    gate(1); uint64_t start = now();
    if (sl_map_file(argv[2], &input, &length)) { perror("mmap"); return EXIT_FAILURE; }
    uint64_t mapped = now();
    if (length > (WORD_LIMIT * 8 - 7) / 3) { fprintf(stderr, "input too large\n"); return EXIT_FAILURE; }
    size_t capacity = (length * 3 + 7) / 8;
    if (capacity < 16) capacity = 16;
    Scan s = {.input = input, .length = length, .capacity = capacity};
    s.arena = malloc(capacity * 8);
    if (!s.arena) fail(&s, "initial arena allocation failed");
    uint64_t mark_ns = 0;
    uint64_t root = produce(&s, &mark_ns);
    uint64_t built = now();
    uint64_t *exact = malloc(s.frontier * 8);
    if (!exact) fail(&s, "final slab allocation failed");
    memcpy(exact, s.arena, s.frontier * 8);
    free(s.arena); s.arena = exact;
#if WHOLE_FILE
    free(s.starts); free(s.ends); free(s.dots);
#endif
    uint64_t stop = now(); gate(0);
    struct rusage usage;
    if (getrusage(RUSAGE_SELF, &usage)) { perror("getrusage"); return EXIT_FAILURE; }
    FILE *dump = NULL;
    if (argc == 5) { dump = fopen(argv[4], "wbx"); if (!dump) { perror("dump"); return EXIT_FAILURE; } }
    uint64_t teardown_start = now();
    if (dump && fwrite(s.arena, 8, s.frontier, dump) != s.frontier) { perror("dump"); return EXIT_FAILURE; }
    free(s.arena);
    uint64_t teardown_stop = now();
    if (dump && fclose(dump)) { perror("dump"); return EXIT_FAILURE; }

    printf("kernel=C-producer-marked; mode=%s; allocation=slab-3x-copy\n",
           WHOLE_FILE ? "whole-file" : "l1-chunk");
    printf("simd_integer_digits=%d\nfast_decimal=%d\n", SIMD_INTEGER_DIGITS, FAST_DECIMAL);
    printf("load_start_ns=%" PRIu64 "\nload_stop_ns=%" PRIu64 "\n", start, stop);
    printf("load_seconds=%.9f\nmmap_seconds=%.9f\nmark_seconds=%.9f\nbuild_seconds=%.9f\nfinalize_seconds=%.9f\nteardown_seconds=%.9f\n",
           (stop - start) / 1e9, (mapped - start) / 1e9, mark_ns / 1e9,
           (built - mapped) / 1e9, (stop - built) / 1e9,
           (teardown_stop - teardown_start) / 1e9);
    printf("input_bytes=%zu\nentities=%zu\nslab_words=%zu\nslab_bytes=%zu\nroot_slot=%" PRIu64 "\n",
           length, s.entities, s.frontier, s.frontier * 8, root);
    printf("objects=%zu\ninitial_capacity_bytes=%zu\ncapacity_bytes=%zu\ngrowths=%zu\npeak_rss_kib=%ld\n",
           s.objects, capacity * 8, s.capacity * 8, s.growths, usage.ru_maxrss);
    sl_unmap_file(input, length);
    return EXIT_SUCCESS;
}
