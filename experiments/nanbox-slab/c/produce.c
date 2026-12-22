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
#include <locale.h>
#include <sys/resource.h>
#include <sys/mman.h>
#include <unistd.h>

#ifndef AVX2_TOKEN_SCAN
#define AVX2_TOKEN_SCAN 0
#endif
#ifndef AVX2_MASK_CACHE
#define AVX2_MASK_CACHE 0
#endif
#ifndef FUSED_NUMBER_CLASSIFY
#define FUSED_NUMBER_CLASSIFY 0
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
#if AVX2_MASK_CACHE && !AVX2_TOKEN_SCAN
#error mask caching requires AVX2 token scanning
#endif
#if FUSED_NUMBER_CLASSIFY && !AVX2_TOKEN_SCAN
#error fused classification requires AVX2 token scanning
#endif
#if AVX2_TOKEN_SCAN || SIMD_INTEGER_DIGITS
#include <immintrin.h>
#endif
#if AVX2_TOKEN_SCAN
#define AVX2_TARGET __attribute__((target("avx2,bmi")))
#else
#define AVX2_TARGET
#endif

#ifndef POPULATE_ARENA
#define POPULATE_ARENA 0
#endif
#ifndef POPULATE_COPY
#define POPULATE_COPY 0
#endif
#if OBJECT_MALLOC && (POPULATE_ARENA || POPULATE_COPY)
#error population experiments require the slab allocation policy
#endif

/* Standalone STEP syntax producer. Allocation policy is selected at compile
   time; both builds use the same lexical routines and grammar state machine.
   Like the Haskell loader, this constructs untyped syntax, not a CAD model. */
typedef enum { AGGREGATE, TYPED, NAMED, COMPLEX, HEADER, EXCHANGE,
               SECTION, ASSIGNMENT } Tag;
typedef struct {
    const unsigned char *input;
    size_t length, cursor, frontier, depth, entities;
    uint64_t *arena;
    size_t capacity, frame_depth, objects, growths;
#if AVX2_MASK_CACHE
    size_t block_start, block_end;
    uint32_t delimiter_bits;
#if FUSED_NUMBER_CLASSIFY
    uint32_t dot_bits, break_bits;
#endif
#endif
#if FUSED_NUMBER_CLASSIFY
    bool token_has_dot, token_has_break;
#endif
} Scan;

#define WORD_LIMIT UINT64_C(0x1000000000000)
#define PAYLOAD UINT64_C(0x0000ffffffffffff)
#define REF UINT64_C(0x7ff9000000000000)
#define SMALL_INT UINT64_C(0x7ffa000000000000)
#define INT_BOX UINT64_C(0x7ffd000000000000)
#define MISSING UINT64_C(0x7ffb000000000000)
#define DERIVED UINT64_C(0x7ffc000000000000)

_Static_assert(sizeof(double) == 8 && sizeof(uintptr_t) == 8, "64-bit host required");
static _Noreturn void fail(const Scan *s, const char *reason) {
    fprintf(stderr, "byte %zu: %s\n", s->cursor, reason);
    exit(EXIT_FAILURE);
}

#if POPULATE_ARENA || POPULATE_COPY
/* Preserve malloc's allocation/layout. Advise only whole pages contained in
   this object, not allocator metadata or neighbouring allocations. Partial
   boundary pages remain demand-paged. Advice is timed inside the load gate. */
static size_t populate_write(Scan *s, void *buffer, size_t bytes) {
    long raw_page = sysconf(_SC_PAGESIZE);
    if (raw_page <= 0) fail(s, "cannot determine page size");
    size_t page = (size_t)raw_page;
    size_t skip = (page - (uintptr_t)buffer % page) % page;
    if (bytes <= skip) return 0;
    size_t length = (bytes - skip) / page * page;
    if (length && madvise((unsigned char *)buffer + skip, length, MADV_POPULATE_WRITE)) {
        perror("MADV_POPULATE_WRITE");
        fail(s, "writable page population failed");
    }
    return length;
}
#endif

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

#if AVX2_TOKEN_SCAN
/* Exactly the scalar delimiter set. High nibbles 2, 3 and 5 identify
   disjoint groups; low-nibble entries carry membership bits for those groups.
   VPSHUFB has two independent 128-bit lanes, hence duplicate each table. */
AVX2_TARGET static inline uint32_t delimiter_mask(__m256i bytes) {
    const __m256i low = _mm256_setr_epi8(
        1,0,0,0,0,0,0,0,1,1,0,2,5,2,0,1,
        1,0,0,0,0,0,0,0,1,1,0,2,5,2,0,1);
    const __m256i high = _mm256_setr_epi8(
        0,0,1,2,0,4,0,0,0,0,0,0,0,0,0,0,
        0,0,1,2,0,4,0,0,0,0,0,0,0,0,0,0);
    __m256i nibble = _mm256_set1_epi8(15);
    __m256i a = _mm256_shuffle_epi8(low, _mm256_and_si256(bytes, nibble));
    __m256i b = _mm256_shuffle_epi8(high,
        _mm256_and_si256(_mm256_srli_epi16(bytes, 4), nibble));
    return ~(uint32_t)_mm256_movemask_epi8(_mm256_cmpeq_epi8(
        _mm256_and_si256(a, b), _mm256_setzero_si256()));
}
#if FUSED_NUMBER_CLASSIFY
AVX2_TARGET static inline uint32_t byte_mask(__m256i bytes, char c) {
    return (uint32_t)_mm256_movemask_epi8(_mm256_cmpeq_epi8(bytes, _mm256_set1_epi8(c)));
}

/* Classification is accumulated only up to this token's delimiter. Keep the
   first CR/LF position so trailing CR/LF, excluded from the span, cannot force
   a numeric temporary copy. This state is consumed immediately by number(). */
static inline void note_token_bytes(Scan *s, size_t p, unsigned count,
        uint32_t dots, uint32_t breaks, size_t *first_break) {
    uint32_t prefix = (uint32_t)((UINT64_C(1) << count) - 1);
    s->token_has_dot |= (dots & prefix) != 0;
    breaks &= prefix;
    if (breaks && *first_break == SIZE_MAX) *first_break = p + __builtin_ctz(breaks);
}
#endif
#endif

AVX2_TARGET static size_t token_end(Scan *s) {
    size_t start = s->cursor, end = start;
    if (start == s->length) fail(s, "unexpected end of input");
    if (s->input[start] == '\'' || s->input[start] == '"') return quote_end(s, start);
#if AVX2_TOKEN_SCAN
    size_t p = start;
#if FUSED_NUMBER_CLASSIFY
    size_t first_break = SIZE_MAX;
    s->token_has_dot = false;
#endif
#if AVX2_MASK_CACHE
    for (;;) {
        if (p < s->block_start || p >= s->block_end) {
            if (s->length - p < 32) break;
            __m256i bytes = _mm256_loadu_si256((const __m256i *)(s->input + p));
            s->block_start = p; s->block_end = p + 32;
            s->delimiter_bits = delimiter_mask(bytes);
#if FUSED_NUMBER_CLASSIFY
            s->dot_bits = byte_mask(bytes, '.');
            s->break_bits = byte_mask(bytes, '\r') | byte_mask(bytes, '\n');
#endif
        }
        uint32_t mask = s->delimiter_bits >> (p - s->block_start);
#if FUSED_NUMBER_CLASSIFY
        note_token_bytes(s, p, mask ? _tzcnt_u32(mask) : s->block_end - p,
            s->dot_bits >> (p - s->block_start),
            s->break_bits >> (p - s->block_start), &first_break);
#endif
        if (mask) { p += _tzcnt_u32(mask); goto boundary; }
        p = s->block_end;
    }
#else
    while (s->length - p >= 32) {
        __m256i bytes = _mm256_loadu_si256((const __m256i *)(s->input + p));
        uint32_t mask = delimiter_mask(bytes);
#if FUSED_NUMBER_CLASSIFY
        note_token_bytes(s, p, mask ? _tzcnt_u32(mask) : 32,
            byte_mask(bytes, '.'), byte_mask(bytes, '\r') | byte_mask(bytes, '\n'),
            &first_break);
#endif
        if (mask) { p += _tzcnt_u32(mask); goto boundary; }
        p += 32;
    }
#endif
    while (p < s->length && !delimiter(s->input[p])) {
#if FUSED_NUMBER_CLASSIFY
        s->token_has_dot |= s->input[p] == '.';
        if (first_break == SIZE_MAX && line_break(s->input[p])) first_break = p;
#endif
        ++p;
    }
boundary:
    end = p;
    /* CR/LF never delimit a token, but trailing CR/LF do not extend its span.
       Interior bytes and quoted spans are neither copied nor normalized. */
    while (end > start && line_break(s->input[end - 1])) --end;
#if FUSED_NUMBER_CLASSIFY
    s->token_has_break = first_break < end;
#endif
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


static void ensure(Scan *s, size_t words) {
    if (words >= WORD_LIMIT || s->depth >= WORD_LIMIT - words)
        fail(s, "arena size overflow");
#if OBJECT_MALLOC
    size_t prefix = 0;
#else
    size_t prefix = s->frontier;
#endif
    if (prefix >= WORD_LIMIT - words - s->depth) fail(s, "arena size overflow");
    size_t needed = prefix + s->depth + words;
    if (needed <= s->capacity) return;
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

static void push(Scan *s, uint64_t slot) {
    ensure(s, 1);
    s->arena[s->capacity - ++s->depth] = slot;
}

/* The output reference payload is an offset or a checked low-48-bit address.
   No pointer escapes a moving arena: callers finish writes before push(). */
static uint64_t *object(Scan *s, unsigned kind, size_t count, size_t words,
                        uint64_t *reference) {
    if (count > UINT64_C(0x00ffffffffffffff) || words >= WORD_LIMIT - s->frontier)
        fail(s, "object size overflow");
#if OBJECT_MALLOC
    uint64_t *p = malloc(words * 8);
    if (!p) fail(s, "object allocation failed");
    uintptr_t address = (uintptr_t)p;
    if (address > PAYLOAD) fail(s, "object pointer exceeds 48-bit payload");
    *reference = REF | address;
#else
    ensure(s, words);
    uint64_t *p = s->arena + s->frontier;
    *reference = REF | s->frontier;
#endif
    s->frontier += words; ++s->objects;
    p[0] = ((uint64_t)count << 8) | kind;
    return p;
}

static void atom(Scan *s, unsigned kind, size_t start, size_t end) {
    size_t bytes = end - start, words = 1 + (bytes + 7) / 8;
    uint64_t ref;
    uint64_t *p = object(s, kind, bytes, words, &ref);
    if (words > 1) p[words - 1] = 0;  /* deterministic tail padding */
    memcpy(p + 1, s->input + start, bytes);
    push(s, ref);
}

static void box(Scan *s, unsigned kind, uint64_t payload) {
    uint64_t ref;
    uint64_t *p = object(s, kind, 1, 2, &ref);
    p[1] = payload;
    push(s, kind == 5 ? INT_BOX | (ref & PAYLOAD) : ref);
}

static void open_frame(Scan *s, Tag tag) {
    ensure(s, 2);
    s->depth += 2;
    size_t at = s->capacity - s->depth;
    s->arena[at] = s->frame_depth;
    s->arena[at + 1] = tag;
    s->frame_depth = s->depth;
}

static Tag frame_tag(const Scan *s) {
    return (Tag)s->arena[s->capacity - s->frame_depth + 1];
}

static void close_frame(Scan *s) {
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

static void named_body(Scan *s, Tag tag, size_t start, size_t end) {
    open_frame(s, tag);
    atom(s, 2, start, end);
    punct(s, '(');
}

static void named(Scan *s, Tag tag) {
    size_t start = s->cursor, end = token_end(s);
    following(s, end);
    named_body(s, tag, start, end);
}

#if SIMD_INTEGER_DIGITS
#define DIGIT_TARGET __attribute__((target("ssse3")))
/* Little-endian x86: load exactly 4 or 8 bytes, then reduce decimal pairs
   (10,1), quadruples (100,1), and octuples (10000,1). No scalar dependency
   chain per digit. The saturated pair operation cannot saturate for digits. */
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

DIGIT_TARGET static uint64_t unsigned_decimal(Scan *s, size_t start, size_t end, uint64_t limit) {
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
        if (line_break(c)) continue;
        if (c < '0' || c > '9') fail(s, "invalid decimal integer");
        unsigned digit = c - '0';
        if (value > limit / 10 || (value == limit / 10 && digit > limit % 10))
            fail(s, "decimal integer overflow");
        value = value * 10 + digit; any = true;
    }
    if (!any) fail(s, "empty decimal integer");
    return value;
}

static void number(Scan *s, size_t start, size_t end) {
#if FUSED_NUMBER_CLASSIFY
    bool real = s->token_has_dot, breaks = s->token_has_break;
#else
    bool real = false, breaks = false;
    for (size_t p = start; p < end; ++p) {
        real |= s->input[p] == '.';
        breaks |= line_break(s->input[p]);
    }
#endif
    if (real) {
        /* Valid STEP real tokens terminate before punctuation. strtod therefore
           stops inside the mapping. The fallback also handles an EOF token and
           CR/LF within a numeric token; quoted spans are never normalized. */
        char local[256], *allocated = NULL;
        const char *text = (const char *)s->input + start;
        size_t n = end - start;
        if (breaks || end == s->length) {
            char *dst = local;
            if (n >= sizeof(local)) {
                allocated = malloc(n + 1); dst = allocated;
                if (!dst) fail(s, "numeric temporary allocation failed");
            }
            n = 0;
            for (size_t p = start; p < end; ++p)
                if (!line_break(s->input[p])) dst[n++] = s->input[p];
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

static void scalar(Scan *s) {
    unsigned char c = peek(s);
    size_t start = s->cursor, end = token_end(s);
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
    following(s, end);
}

static uint64_t produce(Scan *s) {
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
        else { named_body(s, NAMED, start, end); phase = ARGUMENTS; }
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
        if (s->cursor != s->length || s->frame_depth || s->depth != 1) fail(s, "incomplete scan");
        return s->arena[s->capacity - 1];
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

#if OBJECT_MALLOC
/* Ownership is a tree, including separately boxed STEP references (not links
   to entities). No allocation registry and no per-object bookkeeping header.
   An optional diagnostic dump canonicalizes pointers to postorder offsets;
   this destructively consumes the tree, entirely outside the load gate. */
static uint64_t release_object(uint64_t slot, FILE *dump, size_t *frontier) {
    uint64_t tag = slot & ~PAYLOAD;
    if (tag != REF && tag != INT_BOX) return slot;
    uint64_t *p = (uint64_t *)(uintptr_t)(slot & PAYLOAD);
    unsigned kind = p[0] & 255;
    size_t n = p[0] >> 8;
    bool raw = kind == 2 || kind == 3 || kind == 4 || kind == 7;
    size_t words = 1 + (raw ? (n + 7) / 8 : n);
    if (!raw && kind != 5 && kind != 6)
        for (size_t i = 0; i < n; ++i) p[i+1] = release_object(p[i+1], dump, frontier);
    uint64_t result = tag | *frontier;
    *frontier += words;
    if (dump && fwrite(p, 8, words, dump) != words) { perror("dump"); exit(EXIT_FAILURE); }
    free(p);
    return result;
}
#endif

int main(int argc, char **argv) {
    if ((argc != 3 && argc != 5) || strcmp(argv[1], "--load-only") ||
        (argc == 5 && strcmp(argv[3], "--dump"))) {
        fprintf(stderr, "usage: %s --load-only INPUT [--dump SLAB]\n", argv[0]); return EXIT_FAILURE;
    }
    /* strtod uses the radix of LC_NUMERIC; keep STEP's dot independent of the
       invoking shell locale. Under/overflow to signed zero/infinity is allowed. */
    if (!setlocale(LC_NUMERIC, "C")) { perror("setlocale"); return EXIT_FAILURE; }
    unsigned char *input;
    size_t length;
    gate(1); uint64_t start = now();
    if (sl_map_file(argv[2], &input, &length)) { perror("mmap"); return EXIT_FAILURE; }
    uint64_t mapped = now();
    if (length > (WORD_LIMIT * 8 - 7) / 3) { fprintf(stderr, "input too large\n"); return EXIT_FAILURE; }
    size_t capacity = OBJECT_MALLOC ? 512 : (length * 3 + 7) / 8;
    if (capacity < 16) capacity = 16;
    Scan s = {.input = input, .length = length, .capacity = capacity};
    s.arena = malloc(capacity * 8);
    if (!s.arena) fail(&s, "initial arena allocation failed");
    uint64_t arena_advice_start = 0, arena_advice_stop = 0;
    uint64_t copy_advice_start = 0, copy_advice_stop = 0;
    size_t arena_advised_bytes = 0, copy_advised_bytes = 0;
#if POPULATE_ARENA
    arena_advice_start = now();
    arena_advised_bytes = populate_write(&s, s.arena, capacity * 8);
    arena_advice_stop = now();
#endif
    uint64_t root = produce(&s);
    uint64_t built = now();
#if !OBJECT_MALLOC
    uint64_t *exact = malloc(s.frontier * 8);
    if (!exact) fail(&s, "final slab allocation failed");
#if POPULATE_COPY
    copy_advice_start = now();
    copy_advised_bytes = populate_write(&s, exact, s.frontier * 8);
    copy_advice_stop = now();
#endif
    memcpy(exact, s.arena, s.frontier * 8);
    free(s.arena); s.arena = exact;
#endif
    uint64_t stop = now(); gate(0);
    struct rusage usage;
    if (getrusage(RUSAGE_SELF, &usage)) { perror("getrusage"); return EXIT_FAILURE; }
    FILE *dump = NULL;
    if (argc == 5) { dump = fopen(argv[4], "wbx"); if (!dump) { perror("dump"); return EXIT_FAILURE; } }
    uint64_t teardown_start = now();
#if OBJECT_MALLOC
    size_t written = 0;
    uint64_t canonical_root = release_object(root, dump, &written);
    if (written != s.frontier) fail(&s, "released object size mismatch");
#else
    uint64_t canonical_root = root;
    if (dump && fwrite(s.arena, 8, s.frontier, dump) != s.frontier) { perror("dump"); return EXIT_FAILURE; }
#endif
    free(s.arena);
    uint64_t teardown_stop = now();
    if (dump && fclose(dump)) { perror("dump"); return EXIT_FAILURE; }
    printf("kernel=C-producer; allocation=%s; delimiter=boolean\n", OBJECT_MALLOC ? "malloc-object" : "slab-3x-copy");
    printf("avx2_token_scan=%d\n", AVX2_TOKEN_SCAN);
    printf("avx2_mask_cache=%d\n", AVX2_MASK_CACHE);
    printf("fused_number_classify=%d\n", FUSED_NUMBER_CLASSIFY);
    printf("simd_integer_digits=%d\n", SIMD_INTEGER_DIGITS);
    printf("fast_decimal=%d\n", FAST_DECIMAL);
    printf("load_start_ns=%" PRIu64 "\nload_stop_ns=%" PRIu64 "\n", start, stop);
    printf("load_seconds=%.9f\nmmap_seconds=%.9f\nbuild_seconds=%.9f\nfinalize_seconds=%.9f\nteardown_seconds=%.9f\n",
           (stop-start)/1e9, (mapped-start)/1e9, (built-mapped)/1e9, (stop-built)/1e9,
           (teardown_stop-teardown_start)/1e9);
    printf("arena_advice_start_ns=%" PRIu64 "\narena_advice_stop_ns=%" PRIu64
           "\ncopy_advice_start_ns=%" PRIu64 "\ncopy_advice_stop_ns=%" PRIu64 "\n",
           arena_advice_start, arena_advice_stop, copy_advice_start, copy_advice_stop);
    printf("arena_advice_seconds=%.9f\ncopy_advice_seconds=%.9f\narena_advised_bytes=%zu\ncopy_advised_bytes=%zu\n",
           (arena_advice_stop-arena_advice_start)/1e9, (copy_advice_stop-copy_advice_start)/1e9,
           arena_advised_bytes, copy_advised_bytes);
    printf("input_bytes=%zu\nentities=%zu\nslab_words=%zu\nslab_bytes=%zu\nroot_slot=%" PRIu64 "\n",
           length, s.entities, s.frontier, s.frontier*8, canonical_root);
    printf("objects=%zu\ninitial_capacity_bytes=%zu\ncapacity_bytes=%zu\ngrowths=%zu\npeak_rss_kib=%ld\n",
           s.objects, capacity*8, s.capacity*8, s.growths, usage.ru_maxrss);
    sl_unmap_file(input, length);
    return EXIT_SUCCESS;
}
