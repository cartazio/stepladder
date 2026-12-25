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

#include "mark-rev-avx2.h"

#ifndef WHOLE_FILE
#define WHOLE_FILE 0
#endif
#ifndef SL_CHUNK_BLOCKS
#define SL_CHUNK_BLOCKS 256
#endif
#define SL_RING_BLOCKS (SL_CHUNK_BLOCKS * 2)
#define SL_RING_MASK   (SL_RING_BLOCKS - 1)
_Static_assert((SL_CHUNK_BLOCKS & (SL_CHUNK_BLOCKS - 1)) == 0, "SL_CHUNK_BLOCKS must be power of 2");

#ifndef FAST_UINT
#define FAST_UINT 1
#endif
#ifndef SIMD_INTEGER_DIGITS
#define SIMD_INTEGER_DIGITS 1
#endif
#ifndef FAST_DECIMAL
#define FAST_DECIMAL 1
#endif
#if FAST_DECIMAL
#include "fast-decimal.h"
#endif

/* Back-to-front STEP pre-syntax NaN-boxed slab producer driven by mark-rev-avx2.h.
 *
 * Arena layout (exact mirror of forward produce-marked.c):
 *   - Temporary child/frame stack grows UPWARD from arena[0 .. stk_top).
 *   - Completed slab objects grow DOWNWARD from arena[capacity - dst_off .. capacity).
 *   - Invariant: stk_top + dst_off <= capacity.
 *   - Every REF holds a reverse word offset `dst_off` from arena[capacity],
 *     invariant under arena growth and final exact-size copy.
 *
 * Pearl payoff of going right-to-left:
 *   Flat inline-scalar aggregates such as (x, y, z) coordinates, normals,
 *   colours, knot vectors, and multiplicity lists write z, y, x directly
 *   downward at *--dst and stamp the AGGREGATE header right above x — landing
 *   in exact forward memory order [header, x, y, z] with ZERO stack push and
 *   ZERO stack copy!
 */

#define WORD_LIMIT UINT64_C(0x1000000000000)
#define PAYLOAD    UINT64_C(0x0000ffffffffffff)
#define REF        UINT64_C(0x7ff9000000000000)
#define SMALL_INT  UINT64_C(0x7ffa000000000000)
#define INT_BOX    UINT64_C(0x7ffd000000000000)
#define MISSING    UINT64_C(0x7ffb000000000000)
#define DERIVED    UINT64_C(0x7ffc000000000000)

_Static_assert(sizeof(double) == 8 && sizeof(uintptr_t) == 8, "64-bit host required");

typedef struct {
    const unsigned char *input;
    size_t length, entities;
    uint64_t *arena;
    size_t capacity, dst_off, stk_top, objects, growths;
    size_t direct_flat_aggs, direct_flat_slots;

    /* Reverse bitmask cursor */
    size_t nblocks;
    size_t low_filled;
    size_t hb, sb;
    uint64_t hw, sw;
    size_t cur_pos;
    unsigned char cur_byte;
    bool has_cur;

    SlRevMarkState mark;
#if WHOLE_FILE
    uint64_t *rheads;
    uint64_t *rstarts;
    uint64_t *dots;
#else
    uint64_t rheads[SL_RING_BLOCKS];
    uint64_t rstarts[SL_RING_BLOCKS];
    uint64_t dots[SL_RING_BLOCKS];
#endif
} RevProd;

static _Noreturn void fail(const RevProd *s, const char *reason) {
    fprintf(stderr, "byte %zu: %s\n", s->cur_pos, reason);
    exit(EXIT_FAILURE);
}

static inline size_t rslot(size_t b) {
#if WHOLE_FILE
    return b;
#else
    return b & SL_RING_MASK;
#endif
}

SL_MARK_TARGET static bool refill_rev(RevProd *s) {
#if WHOLE_FILE
    (void)s;
    return false;
#else
    if (s->low_filled == 0) return false;
    size_t cnt = s->low_filled < SL_CHUNK_BLOCKS ? s->low_filled : SL_CHUNK_BLOCKS;
    size_t first = s->low_filled - cnt;
    size_t off = first & SL_RING_MASK;
    if (off + cnt <= SL_RING_BLOCKS) {
        if (!sl_mark_blocks_rev(&s->mark, s->input, s->length, first, cnt,
                                s->rheads + off, s->rstarts + off, s->dots + off)) {
            fprintf(stderr, "byte %zu: %s\n", s->mark.error_pos, s->mark.error);
            exit(EXIT_FAILURE);
        }
    } else {
        size_t part2 = (off + cnt) - SL_RING_BLOCKS;
        size_t part1 = cnt - part2;
        if (!sl_mark_blocks_rev(&s->mark, s->input, s->length, first + part1, part2,
                                s->rheads, s->rstarts, s->dots) ||
            !sl_mark_blocks_rev(&s->mark, s->input, s->length, first, part1,
                                s->rheads + off, s->rstarts + off, s->dots + off)) {
            fprintf(stderr, "byte %zu: %s\n", s->mark.error_pos, s->mark.error);
            exit(EXIT_FAILURE);
        }
    }
    s->low_filled = first;
    return true;
#endif
}

SL_MARK_TARGET static inline unsigned pop_high_bit(uint64_t *w) {
    unsigned bit = 63u - (unsigned)__builtin_clzll(*w);
    *w ^= UINT64_C(1) << bit;
    return bit;
}

SL_MARK_TARGET static inline void rev_advance(RevProd *s) {
    uint64_t w = s->hw;
    while (!w) {
        if (s->hb == 0) {
            s->has_cur = false;
            s->cur_byte = 0;
            s->cur_pos = 0;
            return;
        }
        --s->hb;
        if (s->hb < s->low_filled) {
            if (!refill_rev(s)) {
                s->has_cur = false;
                s->cur_byte = 0;
                return;
            }
        }
        w = s->rheads[rslot(s->hb)];
    }
    unsigned bit = pop_high_bit(&w);
    s->hw = w;
    size_t pos = (s->hb << 6) + bit;
    s->cur_pos = pos;
    s->cur_byte = s->input[pos];
    s->has_cur = true;
}

SL_MARK_TARGET static inline void rev_consume_token(RevProd *s, size_t *out_start, size_t *out_end) {
    if (!s->has_cur) fail(s, "unexpected start of input");
    if (sl_mark_punct(s->cur_byte)) fail(s, "expected token");
    size_t end = s->cur_pos + 1;

    uint64_t w = s->sw;
    while (!w) {
        if (s->sb == 0) fail(s, "missing token start");
        --s->sb;
        if (s->sb < s->low_filled) {
            if (!refill_rev(s)) fail(s, "missing token start");
        }
        w = s->rstarts[rslot(s->sb)];
    }
    unsigned bit = pop_high_bit(&w);
    s->sw = w;
    size_t start = (s->sb << 6) + bit;
    *out_start = start;
    *out_end = end;

    if (s->sb < s->hb) {
        s->hb = s->sb;
        unsigned low_bits = (unsigned)(start & 63);
        uint64_t mask = low_bits ? ((UINT64_C(1) << low_bits) - 1) : UINT64_C(0);
        s->hw = s->rheads[rslot(s->sb)] & mask;
    }
    rev_advance(s);
}

SL_MARK_TARGET static inline void rev_punct(RevProd *s, unsigned char c) {
    if (!s->has_cur || s->cur_byte != c) fail(s, "unexpected punctuation");
    rev_advance(s);
}

static inline bool rev_token_is(const RevProd *s, size_t start, size_t end, const char *name) {
    size_t n = strlen(name);
    return end - start == n && memcmp(s->input + start, name, n) == 0;
}

static inline bool rev_is_name_start(unsigned char c) {
    return c == '!' || c == '_' || (c >= 'A' && c <= 'Z');
}

/* Arena helpers */
static inline void ensure(RevProd *s, size_t words) {
    if (words >= WORD_LIMIT || s->stk_top >= WORD_LIMIT - words ||
        s->dst_off >= WORD_LIMIT - words - s->stk_top)
        fail(s, "arena size overflow");
    size_t needed = s->stk_top + s->dst_off + words;
    if (__builtin_expect(needed <= s->capacity, 1)) return;
    size_t cap = s->capacity;
    while (cap < needed) {
        if (cap >= WORD_LIMIT / 2) fail(s, "arena capacity overflow");
        cap *= 2;
    }
    uint64_t *p = malloc(cap * 8);
    if (!p) fail(s, "arena allocation failed");
    memcpy(p, s->arena, s->stk_top * 8);
    memcpy(p + cap - s->dst_off, s->arena + s->capacity - s->dst_off, s->dst_off * 8);
    free(s->arena);
    s->arena = p;
    s->capacity = cap;
    ++s->growths;
}

static inline void stk_push(RevProd *s, uint64_t v) {
    ensure(s, 1);
    s->arena[s->stk_top++] = v;
}

static inline uint64_t *alloc_obj(RevProd *s, unsigned kind, size_t count, size_t words,
                                  uint64_t *ref_out) {
    if (count > UINT64_C(0x00ffffffffffffff) || words >= WORD_LIMIT - s->dst_off)
        fail(s, "object size overflow");
    ensure(s, words);
    s->dst_off += words;
    ++s->objects;
    uint64_t *p = s->arena + s->capacity - s->dst_off;
    p[0] = ((uint64_t)count << 8) | kind;
    *ref_out = REF | s->dst_off;
    return p;
}

static inline uint64_t emit_atom(RevProd *s, unsigned kind, size_t start, size_t end) {
    size_t bytes = end - start, words = 1 + (bytes + 7) / 8;
    uint64_t ref;
    uint64_t *p = alloc_obj(s, kind, bytes, words, &ref);
    if (words > 1) p[words - 1] = 0;
    memcpy(p + 1, s->input + start, bytes);
    return ref;
}

static inline uint64_t emit_box(RevProd *s, unsigned kind, uint64_t payload) {
    uint64_t ref;
    uint64_t *p = alloc_obj(s, kind, 1, 2, &ref);
    p[1] = payload;
    return kind == 5 ? (INT_BOX | (ref & PAYLOAD)) : ref;
}

/* Finalize an object whose n slots were pushed onto stk in RIGHT-TO-LEFT order
 * (so stk[base + n - 1] is the LEFTMOST slot p[1], and stk[base] is p[n]). */
static inline uint64_t emit_from_stk(RevProd *s, unsigned kind, size_t stk_base) {
    size_t n = s->stk_top - stk_base;
    uint64_t ref;
    uint64_t *p = alloc_obj(s, kind, n, n + 1, &ref);
    uint64_t *src = s->arena + stk_base;
    for (size_t i = 0; i < n; ++i) p[1 + i] = src[n - 1 - i];
    s->stk_top = stk_base;
    return ref;
}

/* Emit a NAMED/TYPED object with name_ref followed by n args on stk (right-to-left). */
static inline uint64_t emit_named_from_stk(RevProd *s, uint64_t name_ref, size_t stk_base) {
    size_t n = s->stk_top - stk_base;
    uint64_t ref;
    uint64_t *p = alloc_obj(s, 1, n + 1, n + 2, &ref);
    p[1] = name_ref;
    uint64_t *src = s->arena + stk_base;
    for (size_t i = 0; i < n; ++i) p[2 + i] = src[n - 1 - i];
    s->stk_top = stk_base;
    return ref;
}

/* Numeric conversion (identical semantics to produce-marked.c). */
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

DIGIT_TARGET static inline uint64_t unsigned_decimal(RevProd *s, size_t start, size_t end, uint64_t limit) {
#if FAST_UINT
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

static inline bool rev_has_dot(const RevProd *s, size_t start, size_t end) {
    size_t sb = start >> 6, eb = (end - 1) >> 6;
    uint64_t lo_mask = ~UINT64_C(0) << (start & 63);
    uint64_t hi_mask = ~UINT64_C(0) >> (63 - ((end - 1) & 63));
    if (sb == eb) return (s->dots[rslot(sb)] & lo_mask & hi_mask) != 0;
#if !WHOLE_FILE
    if (eb - sb >= SL_RING_BLOCKS - SL_CHUNK_BLOCKS) {
        for (size_t p = start; p < end; ++p)
            if (s->input[p] == '.') return true;
        return false;
    }
#endif
    if (s->dots[rslot(sb)] & lo_mask) return true;
    for (size_t b = sb + 1; b < eb; ++b)
        if (s->dots[rslot(b)]) return true;
    return (s->dots[rslot(eb)] & hi_mask) != 0;
}

/* Parse a scalar token [start, end). Sets *is_inline = true iff no out-of-line
 * object was allocated at dst (so the returned slot can stay directly at dst!). */
static inline uint64_t parse_scalar_val(RevProd *s, size_t start, size_t end, bool *is_inline) {
    unsigned char c = s->input[start];
    if (c == '$') { *is_inline = true; return MISSING; }
    if (c == '*') { *is_inline = true; return DERIVED; }
    if (c == '#') {
        *is_inline = false;
        uint64_t id = unsigned_decimal(s, start + 1, end, UINT64_MAX);
        if (!id) fail(s, "zero STEP reference");
        return emit_box(s, 6, id);
    }
    if (c == '\'') { *is_inline = false; return emit_atom(s, 3, start, end); }
    if (c == '"')  { *is_inline = false; return emit_atom(s, 7, start, end); }
    if (c == '.' && end - start >= 3 && s->input[end - 1] == '.') {
        *is_inline = false;
        return emit_atom(s, 4, start, end);
    }
    /* Number (real or integer) */
    bool real = rev_has_dot(s, start, end);
    if (real) {
        *is_inline = true;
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
        return bits;
    } else {
        bool negative = c == '-';
        if (negative || c == '+') ++start;
        uint64_t limit = negative ? UINT64_C(0x8000000000000000) : INT64_MAX;
        uint64_t magnitude = unsigned_decimal(s, start, end, limit);
        uint64_t bits = negative ? UINT64_C(0) - magnitude : magnitude;
        if (magnitude <= (negative ? UINT64_C(140737488355328) : UINT64_C(140737488355327))) {
            *is_inline = true;
            return SMALL_INT | (bits & PAYLOAD);
        }
        *is_inline = false;
        return emit_box(s, 5, bits);
    }
}

/* Spill speculative flat inline slots from dst onto stk (in right-to-left order). */
static inline void spill_flat(RevProd *s, size_t base_dst, size_t flat_n) {
    ensure(s, flat_n);
    uint64_t *src = s->arena + s->capacity - s->dst_off; /* src[0] is leftmost, src[flat_n-1] is rightmost */
    for (size_t i = 0; i < flat_n; ++i)
        s->arena[s->stk_top++] = src[flat_n - 1 - i];
    s->dst_off = base_dst;
}

/* Parse a nested parenthesized value right-to-left:
 * either an AGGREGATE (...) or a TYPED value NAME(arg)!
 * Flat inline-scalar aggregates write directly downward at dst with ZERO stack copy! */
SL_MARK_TARGET static uint64_t parse_rev_value_paren(RevProd *s) {
    rev_punct(s, ')');
    size_t stk_base = s->stk_top;
    size_t base_dst = s->dst_off;
    size_t flat_n = 0;
    bool flat = true;

    if (s->has_cur && s->cur_byte == '(') {
        rev_advance(s);
        /* Empty () -> check if TYPED (invalid!) or empty AGGREGATE */
        if (s->has_cur && !sl_mark_punct(s->cur_byte))
            fail(s, "typed value needs one argument");
        uint64_t ref;
        alloc_obj(s, 0, 0, 1, &ref);
        ++s->direct_flat_aggs;
        return ref;
    }

    for (;;) {
        if (!s->has_cur) fail(s, "unexpected start inside arglist");
        if (s->cur_byte == ')') {
            if (flat && flat_n) spill_flat(s, base_dst, flat_n);
            flat = false;
            uint64_t child = parse_rev_value_paren(s);
            stk_push(s, child);
        } else {
            size_t ts, te;
            rev_consume_token(s, &ts, &te);
            bool is_inline = false;
            uint64_t val = parse_scalar_val(s, ts, te, &is_inline);
            if (flat) {
                if (is_inline) {
                    /* ZERO-COPY DIRECT DOWNWARD WRITE! */
                    ensure(s, 1);
                    s->arena[s->capacity - ++s->dst_off] = val;
                    ++flat_n;
                } else {
                    /* Out-of-line object already emitted above dst!
                     * Wait: parse_scalar_val emitted at dst BEFORE we spilled!
                     * So ONLY call parse_scalar_val directly when c is inline-capable,
                     * OR spill BEFORE emitting an out-of-line object! */
                    /* Note: checked below — we avoid interleaving by spilling before out-of-line! */
                    fail(s, "unreachable");
                }
            } else {
                stk_push(s, val);
            }
        }
        if (!s->has_cur) fail(s, "unclosed arglist");
        if (s->cur_byte == ',') { rev_advance(s); continue; }
        if (s->cur_byte == '(') { rev_advance(s); break; }
        fail(s, "expected ',' or '('");
    }

    /* Check token immediately to the left of '(' -> TYPED or plain AGGREGATE! */
    if (s->has_cur && !sl_mark_punct(s->cur_byte)) {
        size_t ns, ne;
        rev_consume_token(s, &ns, &ne);
        if (!rev_is_name_start(s->input[ns])) fail(s, "invalid typed value name");
        if (flat) {
            if (flat_n != 1) fail(s, "typed value needs one argument");
            uint64_t arg = s->arena[s->capacity - s->dst_off];
            s->dst_off = base_dst;
            uint64_t nref = emit_atom(s, 2, ns, ne);
            uint64_t ref;
            uint64_t *p = alloc_obj(s, 1, 2, 3, &ref);
            p[1] = nref;
            p[2] = arg;
            return ref;
        }
        if (s->stk_top - stk_base != 1) fail(s, "typed value needs one argument");
        uint64_t nref = emit_atom(s, 2, ns, ne);
        return emit_named_from_stk(s, nref, stk_base);
    }

    if (flat) {
        /* JACKPOT: flat_n inline slots already sit in exact [x, y, z] order at dst!
         * Stamp the AGGREGATE header word directly above them — ZERO COPY! */
        ensure(s, 1);
        s->dst_off += 1;
        ++s->objects;
        ++s->direct_flat_aggs;
        s->direct_flat_slots += flat_n;
        s->arena[s->capacity - s->dst_off] = ((uint64_t)flat_n << 8) | 0;
        return REF | s->dst_off;
    }
    return emit_from_stk(s, 0, stk_base);
}

/* Helper: true if token starting with `c` (and ending with `last_c`) is GUARANTEED
 * to be out-of-line (so spill flat before calling parse_scalar_val!).
 * Note: an integer >= 2^47 is the only rare case of a digit-starting token boxing;
 * handle that cleanly by checking length >= 15! */
static inline bool might_allocate_obj(const RevProd *s, size_t ts, size_t te) {
    unsigned char c = s->input[ts];
    if (c == '#' || c == '\'' || c == '"') return true;
    if (c == '.' && te - ts >= 3 && s->input[te - 1] == '.') return true;
    if (c != '$' && c != '*' && te - ts >= 15 && !rev_has_dot(s, ts, te)) return true;
    return false;
}

/* Clean version of parse_rev_value_paren that spills BEFORE any out-of-line scalar! */
SL_MARK_TARGET static uint64_t parse_rev_paren_clean(RevProd *s) {
    rev_punct(s, ')');
    size_t stk_base = s->stk_top;
    size_t base_dst = s->dst_off;
    size_t flat_n = 0;
    bool flat = true;

    if (s->has_cur && s->cur_byte == '(') {
        rev_advance(s);
        if (s->has_cur && !sl_mark_punct(s->cur_byte))
            fail(s, "typed value needs one argument");
        uint64_t ref;
        alloc_obj(s, 0, 0, 1, &ref);
        ++s->direct_flat_aggs;
        return ref;
    }

    for (;;) {
        if (!s->has_cur) fail(s, "unexpected start inside arglist");
        if (s->cur_byte == ')') {
            if (flat && flat_n) spill_flat(s, base_dst, flat_n);
            flat = false;
            uint64_t child = parse_rev_paren_clean(s);
            stk_push(s, child);
        } else {
            size_t ts, te;
            rev_consume_token(s, &ts, &te);
            if (flat && might_allocate_obj(s, ts, te)) {
                if (flat_n) spill_flat(s, base_dst, flat_n);
                flat = false;
            }
            bool is_inline = false;
            uint64_t val = parse_scalar_val(s, ts, te, &is_inline);
            if (flat) {
                /* Guaranteed is_inline == true: write directly downward at dst! */
                ensure(s, 1);
                s->arena[s->capacity - ++s->dst_off] = val;
                ++flat_n;
            } else {
                stk_push(s, val);
            }
        }
        if (!s->has_cur) fail(s, "unclosed arglist");
        if (s->cur_byte == ',') { rev_advance(s); continue; }
        if (s->cur_byte == '(') { rev_advance(s); break; }
        fail(s, "expected ',' or '('");
    }

    if (s->has_cur && !sl_mark_punct(s->cur_byte)) {
        size_t ns, ne;
        rev_consume_token(s, &ns, &ne);
        if (!rev_is_name_start(s->input[ns])) fail(s, "invalid typed value name");
        if (flat) {
            if (flat_n != 1) fail(s, "typed value needs one argument");
            uint64_t arg = s->arena[s->capacity - s->dst_off];
            s->dst_off = base_dst;
            uint64_t nref = emit_atom(s, 2, ns, ne);
            uint64_t ref;
            uint64_t *p = alloc_obj(s, 1, 2, 3, &ref);
            p[1] = nref;
            p[2] = arg;
            return ref;
        }
        if (s->stk_top - stk_base != 1) fail(s, "typed value needs one argument");
        uint64_t nref = emit_atom(s, 2, ns, ne);
        return emit_named_from_stk(s, nref, stk_base);
    }

    if (flat) {
        ensure(s, 1);
        s->dst_off += 1;
        ++s->objects;
        ++s->direct_flat_aggs;
        s->direct_flat_slots += flat_n;
        s->arena[s->capacity - s->dst_off] = ((uint64_t)flat_n << 8) | 0;
        return REF | s->dst_off;
    }
    return emit_from_stk(s, 0, stk_base);
}

/* Parse a NAMED component inside a COMPLEX record right-to-left: ')' args '(' NAME */
SL_MARK_TARGET static uint64_t parse_rev_named_component(RevProd *s) {
    rev_punct(s, ')');
    size_t stk_base = s->stk_top;
    if (s->has_cur && s->cur_byte == '(') {
        rev_advance(s);
    } else {
        for (;;) {
            if (!s->has_cur) fail(s, "unexpected start in complex component");
            if (s->cur_byte == ')') {
                stk_push(s, parse_rev_paren_clean(s));
            } else {
                size_t ts, te;
                rev_consume_token(s, &ts, &te);
                bool ign = false;
                stk_push(s, parse_scalar_val(s, ts, te, &ign));
            }
            if (!s->has_cur) fail(s, "unclosed complex component");
            if (s->cur_byte == ',') { rev_advance(s); continue; }
            if (s->cur_byte == '(') { rev_advance(s); break; }
            fail(s, "expected ',' or '('");
        }
    }
    size_t ns, ne;
    rev_consume_token(s, &ns, &ne);
    uint64_t nref = emit_atom(s, 2, ns, ne);
    return emit_named_from_stk(s, nref, stk_base);
}

SL_MARK_TARGET static uint64_t produce_rev(RevProd *s, uint64_t *mark_ns_out) {
    (void)parse_rev_value_paren; /* unused prototype kept clear */
    if (s->length == 0) fail(s, "empty input");
    s->nblocks = (s->length + 63) >> 6;
    sl_rev_mark_init(&s->mark);
#if WHOLE_FILE
    struct timespec mt0, mt1;
    clock_gettime(CLOCK_MONOTONIC, &mt0);
    s->rheads  = malloc(s->nblocks * sizeof(uint64_t));
    s->rstarts = malloc(s->nblocks * sizeof(uint64_t));
    s->dots    = malloc(s->nblocks * sizeof(uint64_t));
    if (!s->rheads || !s->rstarts || !s->dots) { perror("malloc"); exit(EXIT_FAILURE); }
    if (!sl_mark_blocks_rev(&s->mark, s->input, s->length, 0, s->nblocks,
                            s->rheads, s->rstarts, s->dots)) {
        fprintf(stderr, "byte %zu: %s\n", s->mark.error_pos, s->mark.error);
        exit(EXIT_FAILURE);
    }
    clock_gettime(CLOCK_MONOTONIC, &mt1);
    *mark_ns_out = ((uint64_t)mt1.tv_sec - (uint64_t)mt0.tv_sec) * UINT64_C(1000000000)
                 + (uint64_t)mt1.tv_nsec - (uint64_t)mt0.tv_nsec;
    s->low_filled = 0;
#else
    *mark_ns_out = 0;
    s->low_filled = s->nblocks;
    refill_rev(s);
#endif
    s->hb = s->nblocks - 1;
    s->sb = s->nblocks - 1;
    s->hw = s->rheads[rslot(s->hb)];
    s->sw = s->rstarts[rslot(s->sb)];
    rev_advance(s);

    /* END-ISO-10303-21 ; */
    rev_punct(s, ';');
    size_t ts, te;
    rev_consume_token(s, &ts, &te);
    if (!rev_token_is(s, ts, te, "END-ISO-10303-21")) fail(s, "expected END-ISO-10303-21");

    size_t exch_stk_base = s->stk_top;
    size_t data_sections = 0;

    for (;;) {
        rev_punct(s, ';');
        rev_consume_token(s, &ts, &te);
        if (!rev_token_is(s, ts, te, "ENDSEC")) fail(s, "expected ENDSEC");

        size_t sec_stk_base = s->stk_top;
        bool is_header = false;

        for (;;) {
            rev_punct(s, ';');
            if (!s->has_cur) fail(s, "unexpected start of file");
            if (s->cur_byte != ')') {
                rev_consume_token(s, &ts, &te);
                if (rev_token_is(s, ts, te, "DATA")) {
                    stk_push(s, MISSING);
                    uint64_t sec_ref = emit_from_stk(s, 10, sec_stk_base);
                    stk_push(s, sec_ref);
                    ++data_sections;
                    break;
                }
                if (rev_token_is(s, ts, te, "HEADER")) {
                    if (data_sections == 0) fail(s, "missing DATA section");
                    uint64_t hdr_ref = emit_from_stk(s, 0, sec_stk_base);
                    stk_push(s, hdr_ref);
                    is_header = true;
                    break;
                }
                fail(s, "expected DATA or HEADER");
            }

            /* Saw ')' before ';' */
            rev_advance(s);
            size_t rec_stk_base = s->stk_top;
            uint64_t rec_ref = 0;
            bool was_complex = false;

            if (s->has_cur && s->cur_byte == '(') {
                rev_advance(s);
                size_t ns, ne;
                rev_consume_token(s, &ns, &ne);
                if (rev_token_is(s, ns, ne, "DATA")) {
                    uint64_t params_ref;
                    alloc_obj(s, 0, 0, 1, &params_ref);
                    stk_push(s, params_ref);
                    uint64_t sec_ref = emit_from_stk(s, 10, sec_stk_base);
                    stk_push(s, sec_ref);
                    ++data_sections;
                    break;
                }
                uint64_t nref = emit_atom(s, 2, ns, ne);
                rec_ref = emit_named_from_stk(s, nref, rec_stk_base);
            } else {
                for (;;) {
                    if (!s->has_cur) fail(s, "unexpected start in entity");
                    if (s->cur_byte == ')') {
                        /* Parse inner ')'...group and check if COMPLEX or arg! */
                        rev_advance(s);
                        size_t in_stk = s->stk_top;
                        size_t in_dst = s->dst_off;
                        size_t in_flat_n = 0;
                        bool in_flat = true;
                        if (s->has_cur && s->cur_byte == '(') {
                            rev_advance(s);
                        } else {
                            for (;;) {
                                if (!s->has_cur) fail(s, "unexpected start in inner");
                                if (s->cur_byte == ')') {
                                    if (in_flat && in_flat_n) spill_flat(s, in_dst, in_flat_n);
                                    in_flat = false;
                                    stk_push(s, parse_rev_paren_clean(s));
                                } else {
                                    size_t xs, xe;
                                    rev_consume_token(s, &xs, &xe);
                                    if (in_flat && might_allocate_obj(s, xs, xe)) {
                                        if (in_flat_n) spill_flat(s, in_dst, in_flat_n);
                                        in_flat = false;
                                    }
                                    bool is_in = false;
                                    uint64_t v = parse_scalar_val(s, xs, xe, &is_in);
                                    if (in_flat) {
                                        ensure(s, 1);
                                        s->arena[s->capacity - ++s->dst_off] = v;
                                        ++in_flat_n;
                                    } else {
                                        stk_push(s, v);
                                    }
                                }
                                if (!s->has_cur) fail(s, "unclosed inner");
                                if (s->cur_byte == ',') { rev_advance(s); continue; }
                                if (s->cur_byte == '(') { rev_advance(s); break; }
                                fail(s, "expected ',' or '('");
                            }
                        }

                        if (s->has_cur && !sl_mark_punct(s->cur_byte)) {
                            size_t ns, ne;
                            rev_consume_token(s, &ns, &ne);
                            if (!rev_is_name_start(s->input[ns])) fail(s, "invalid name");
                            bool first_elem = (s->stk_top == rec_stk_base) || (in_flat && s->stk_top == rec_stk_base);
                            /* Complex check when no outer args pushed yet */
                            if (in_stk == rec_stk_base && s->has_cur && s->cur_byte == ')') {
                                if (in_flat && in_flat_n) spill_flat(s, in_dst, in_flat_n);
                                uint64_t nref = emit_atom(s, 2, ns, ne);
                                uint64_t comp = emit_named_from_stk(s, nref, in_stk);
                                stk_push(s, comp);
                                while (s->has_cur && s->cur_byte == ')')
                                    stk_push(s, parse_rev_named_component(s));
                                rev_punct(s, '(');
                                rec_ref = emit_from_stk(s, 8, rec_stk_base);
                                was_complex = true;
                                break;
                            }
                            if (in_stk == rec_stk_base && s->has_cur && s->cur_byte == '(') {
                                rev_advance(s);
                                if (s->has_cur && s->cur_byte == '=') {
                                    if (in_flat && in_flat_n) spill_flat(s, in_dst, in_flat_n);
                                    uint64_t nref = emit_atom(s, 2, ns, ne);
                                    uint64_t comp = emit_named_from_stk(s, nref, in_stk);
                                    stk_push(s, comp);
                                    rec_ref = emit_from_stk(s, 8, rec_stk_base);
                                    was_complex = true;
                                    break;
                                }
                                /* Simple record whose sole arg is TYPED: FOO(TYPED(x)) */
                                uint64_t typed_ref;
                                if (in_flat) {
                                    if (in_flat_n != 1) fail(s, "typed value needs one argument");
                                    uint64_t arg = s->arena[s->capacity - s->dst_off];
                                    s->dst_off = in_dst;
                                    uint64_t nref = emit_atom(s, 2, ns, ne);
                                    uint64_t *p = alloc_obj(s, 1, 2, 3, &typed_ref);
                                    p[1] = nref; p[2] = arg;
                                } else {
                                    if (s->stk_top - in_stk != 1) fail(s, "typed value needs one argument");
                                    uint64_t nref = emit_atom(s, 2, ns, ne);
                                    typed_ref = emit_named_from_stk(s, nref, in_stk);
                                }
                                stk_push(s, typed_ref);
                                size_t ons, one;
                                rev_consume_token(s, &ons, &one);
                                uint64_t onref = emit_atom(s, 2, ons, one);
                                rec_ref = emit_named_from_stk(s, onref, rec_stk_base);
                                goto done_record;
                            }
                            (void)first_elem;
                            /* Regular TYPED argument */
                            uint64_t typed_ref;
                            if (in_flat) {
                                if (in_flat_n != 1) fail(s, "typed value needs one argument");
                                uint64_t arg = s->arena[s->capacity - s->dst_off];
                                s->dst_off = in_dst;
                                uint64_t nref = emit_atom(s, 2, ns, ne);
                                uint64_t *p = alloc_obj(s, 1, 2, 3, &typed_ref);
                                p[1] = nref; p[2] = arg;
                            } else {
                                if (s->stk_top - in_stk != 1) fail(s, "typed value needs one argument");
                                uint64_t nref = emit_atom(s, 2, ns, ne);
                                typed_ref = emit_named_from_stk(s, nref, in_stk);
                            }
                            stk_push(s, typed_ref);
                        } else {
                            /* Plain AGGREGATE argument — DIRECT DOWNWARD ZERO-COPY! */
                            uint64_t agg_ref;
                            if (in_flat) {
                                ensure(s, 1);
                                s->dst_off += 1;
                                ++s->objects;
                                ++s->direct_flat_aggs;
                                s->direct_flat_slots += in_flat_n;
                                s->arena[s->capacity - s->dst_off] = ((uint64_t)in_flat_n << 8) | 0;
                                agg_ref = REF | s->dst_off;
                            } else {
                                agg_ref = emit_from_stk(s, 0, in_stk);
                            }
                            stk_push(s, agg_ref);
                        }
                    } else {
                        size_t xs, xe;
                        rev_consume_token(s, &xs, &xe);
                        bool ign = false;
                        stk_push(s, parse_scalar_val(s, xs, xe, &ign));
                    }
                    if (!s->has_cur) fail(s, "unclosed entity parens");
                    if (s->cur_byte == ',') { rev_advance(s); continue; }
                    if (s->cur_byte == '(') {
                        rev_advance(s);
                        size_t ns, ne;
                        rev_consume_token(s, &ns, &ne);
                        if (rev_token_is(s, ns, ne, "DATA")) {
                            uint64_t params_ref = emit_from_stk(s, 0, rec_stk_base);
                            stk_push(s, params_ref);
                            uint64_t sec_ref = emit_from_stk(s, 10, sec_stk_base);
                            stk_push(s, sec_ref);
                            ++data_sections;
                            goto next_section;
                        }
                        uint64_t nref = emit_atom(s, 2, ns, ne);
                        rec_ref = emit_named_from_stk(s, nref, rec_stk_base);
                        break;
                    }
                    fail(s, "expected ',' or '('");
                }
            }
        done_record:
            if (was_complex || (s->has_cur && s->cur_byte == '=')) {
                rev_punct(s, '=');
                size_t ids, ide;
                rev_consume_token(s, &ids, &ide);
                if (s->input[ids] != '#') fail(s, "expected #id");
                uint64_t id = unsigned_decimal(s, ids + 1, ide, UINT64_MAX);
                if (!id) fail(s, "zero STEP reference");
                uint64_t id_ref = emit_box(s, 6, id);
                uint64_t assign_ref;
                uint64_t *p = alloc_obj(s, 11, 2, 3, &assign_ref);
                p[1] = id_ref;
                p[2] = rec_ref;
                stk_push(s, assign_ref);
                ++s->entities;
            } else {
                stk_push(s, rec_ref);
            }
        }
    next_section:
        if (is_header) break;
    }

    rev_punct(s, ';');
    rev_consume_token(s, &ts, &te);
    if (!rev_token_is(s, ts, te, "ISO-10303-21")) fail(s, "expected ISO-10303-21");
    if (s->has_cur) fail(s, "unexpected leading tokens");

    return emit_from_stk(s, 9, exch_stk_base);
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
    if (argc != 3 || strcmp(argv[1], "--load-only")) {
        fprintf(stderr, "usage: %s --load-only INPUT\n", argv[0]);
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
    RevProd s = {.input = input, .length = length, .capacity = capacity};
    s.arena = malloc(capacity * 8);
    if (!s.arena) fail(&s, "initial arena allocation failed");
    uint64_t mark_ns = 0;
    uint64_t root = produce_rev(&s, &mark_ns);
    uint64_t built = now();
    uint64_t *exact = malloc(s.dst_off * 8);
    if (!exact) fail(&s, "final slab allocation failed");
    memcpy(exact, s.arena + s.capacity - s.dst_off, s.dst_off * 8);
    free(s.arena); s.arena = exact;
#if WHOLE_FILE
    free(s.rheads); free(s.rstarts); free(s.dots);
#endif
    uint64_t stop = now(); gate(0);
    struct rusage usage;
    if (getrusage(RUSAGE_SELF, &usage)) { perror("getrusage"); return EXIT_FAILURE; }
    free(s.arena);

    printf("kernel=C-producer-marked-rev; mode=%s; allocation=reverse-slab-3x-copy\n",
           WHOLE_FILE ? "whole-file" : "l1-chunk");
    printf("load_start_ns=%" PRIu64 "\nload_stop_ns=%" PRIu64 "\n", start, stop);
    printf("load_seconds=%.9f\nmmap_seconds=%.9f\nmark_seconds=%.9f\nbuild_seconds=%.9f\nfinalize_seconds=%.9f\n",
           (stop - start) / 1e9, (mapped - start) / 1e9, mark_ns / 1e9,
           (built - mapped) / 1e9, (stop - built) / 1e9);
    printf("input_bytes=%zu\nentities=%zu\nslab_words=%zu\nslab_bytes=%zu\nroot_slot=%" PRIu64 "\n",
           length, s.entities, s.dst_off, s.dst_off * 8, root);
    printf("objects=%zu\ndirect_flat_aggs=%zu\ndirect_flat_slots=%zu\ngrowths=%zu\npeak_rss_kib=%ld\n",
           s.objects, s.direct_flat_aggs, s.direct_flat_slots, s.growths, usage.ru_maxrss);
    sl_unmap_file(input, length);
    return EXIT_SUCCESS;
}
