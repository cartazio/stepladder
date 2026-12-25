#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <inttypes.h>
#include <locale.h>
#include <pthread.h>
#include <sched.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <time.h>

#include "mark-rev-avx2.h"
#include "fast-decimal.h"

/* Two-Headed Dragon: Meet-in-the-Middle STEP Pre-Syntax Slab Producer.
 *
 * Head 0 (Forward, byte 0 -> midpoint):
 *   - 16 KiB L1-ring AVX2+CLMUL lexical marker (mark-avx2.h)
 *   - Flattened explicit-stack grammar + FAST_UINT + SSSE3 digits + ffc.h
 *   - Emits standard 0-based NaN-boxed objects low -> high into fwd_arena
 *
 * Head 1 (Backward, byte length -> midpoint):
 *   - 16 KiB L1-ring reverse AVX2+CLMUL lexical marker (mark-rev-avx2.h)
 *   - Direct downward zero-copy placement of flat inline-scalar aggregates
 *   - Emits end-based NaN-boxed objects high -> low into rev_arena
 *
 * Both ends start in known Outside lexical state (zero speculation!).
 * Dynamic atomic frontiers load-balance the two heads automatically to <0.3 ms.
 * After pthread_join, Head 0 stitches the tiny remaining gap (<128 KiB) to exact
 * byte rev_start, then BOTH threads finalize in parallel into ONE unified
 * standard 0-based Stepladder.Syntax.Slab (Thread 0 memcpy's fwd; Thread 1
 * copies and relocates rev's end-based offsets to 0-based offsets).
 *
 * Also supports --recover: exact meet-in-the-middle bi-directional corruption
 * recovery with 64-byte block step-down precision on damaged chunks.
 */

#define SL_CHUNK_BLOCKS 256
#define SL_RING_BLOCKS  (SL_CHUNK_BLOCKS * 2)
#define SL_RING_MASK    (SL_RING_BLOCKS - 1)

#define WORD_LIMIT UINT64_C(0x1000000000000)
#define PAYLOAD    UINT64_C(0x0000ffffffffffff)
#define REF        UINT64_C(0x7ff9000000000000)
#define SMALL_INT  UINT64_C(0x7ffa000000000000)
#define MISSING    UINT64_C(0x7ffb000000000000)
#define DERIVED    UINT64_C(0x7ffc000000000000)
#define INT_BOX    UINT64_C(0x7ffd000000000000)

#define MEET_GUARD_BYTES 65536
#define REV_UNDO_RING    256

_Static_assert(sizeof(double) == 8 && sizeof(uintptr_t) == 8, "64-bit host required");

extern int sl_map_file(const char *, unsigned char **, size_t *);
extern void sl_unmap_file(unsigned char *, size_t);
extern void gate(int);

static uint64_t now_ns(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) { perror("clock_gettime"); exit(EXIT_FAILURE); }
    return (uint64_t)t.tv_sec * UINT64_C(1000000000) + (uint64_t)t.tv_nsec;
}

/* Shared dynamic frontiers on separate cache lines (zero false sharing). */
typedef struct {
    _Alignas(64) _Atomic size_t fwd_frontier;
    _Alignas(64) _Atomic size_t rev_frontier;
} DragonMeet;

/* Shared SSSE3 4/8-digit decimal group helper */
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

DIGIT_TARGET static inline bool parse_uint_checked(
    const unsigned char *in, size_t start, size_t end,
    uint64_t limit, bool any_interior_break, uint64_t *out, const char **err)
{
    size_t len = end - start;
    if (__builtin_expect(!any_interior_break && len >= 1 && len <= 18 &&
                         limit >= UINT64_C(999999999999999999), 1)) {
        const unsigned char *p = in + start;
        uint64_t value = 0;
        size_t i = 0;
        uint32_t chunk;
        while (len - i >= 8 && decimal_group(p + i, 8, &chunk)) {
            value = value * UINT64_C(100000000) + chunk;
            i += 8;
        }
        if (len - i >= 4 && decimal_group(p + i, 4, &chunk)) {
            value = value * UINT64_C(10000) + chunk;
            i += 4;
        }
        for (; i < len; ++i) {
            unsigned d = (unsigned)(p[i] - '0');
            if (__builtin_expect(d > 9, 0)) { *err = "invalid decimal integer"; return false; }
            value = value * 10 + d;
        }
        *out = value;
        return true;
    }
    uint64_t value = 0;
    bool any = false;
    for (size_t p = start; p < end; ++p) {
        unsigned char c = in[p];
        if (sl_mark_line_break(c)) continue;
        if (c < '0' || c > '9') { *err = "invalid decimal integer"; return false; }
        unsigned digit = c - '0';
        if (value > limit / 10 || (value == limit / 10 && digit > limit % 10)) {
            *err = "decimal integer overflow";
            return false;
        }
        value = value * 10 + digit;
        any = true;
    }
    if (!any) { *err = "empty decimal integer"; return false; }
    *out = value;
    return true;
}

static inline bool parse_real_checked(
    const unsigned char *in, size_t total_len, size_t start, size_t end,
    bool any_interior_break, uint64_t *bits_out, const char **err)
{
    char local[256], *allocated = NULL;
    const char *text = (const char *)in + start;
    size_t n = end - start;
    bool breaks = false;
    if (__builtin_expect(any_interior_break, 0)) {
        for (size_t p = start; p < end; ++p)
            if (sl_mark_line_break(in[p])) { breaks = true; break; }
    }
    if (__builtin_expect(breaks || end == total_len, 0)) {
        char *dst = local;
        if (n >= sizeof(local)) {
            allocated = malloc(n + 1); dst = allocated;
            if (!dst) { *err = "numeric temporary allocation failed"; return false; }
        }
        n = 0;
        for (size_t p = start; p < end; ++p)
            if (!sl_mark_line_break(in[p])) dst[n++] = (char)in[p];
        dst[n] = 0; text = dst;
    }
    double value;
    if (!sl_fast_double(text, n, &value)) {
        char *tail;
        value = strtod(text, &tail);
        if (tail != text + n) { free(allocated); *err = "invalid real token"; return false; }
    }
    uint64_t bits;
    memcpy(&bits, &value, 8);
    free(allocated);
    if ((bits & UINT64_C(0x7fffffffffffffff)) > UINT64_C(0x7ff0000000000000)) {
        *err = "NaN is not a numeric slot";
        return false;
    }
    *bits_out = bits;
    return true;
}

static inline bool is_name_start(unsigned char c) {
    return c == '!' || c == '_' || (c >= 'A' && c <= 'Z');
}

/* ==========================================================================
 * HEAD 0: FORWARD L1-16K ENGINE (0-based offsets, low -> high)
 * ========================================================================== */

typedef enum { AGGREGATE, TYPED, NAMED, COMPLEX, HEADER, EXCHANGE,
               SECTION, ASSIGNMENT } Tag;

typedef struct {
    const unsigned char *input;
    size_t length;
    uint64_t *arena;
    size_t capacity, frontier, depth, frame_depth, objects, growths;

    /* Separate list of completed DATA entity refs for the active DATA section */
    uint64_t *sec_entities;
    size_t sec_ent_count, sec_ent_cap;

    /* Completed top-level slots for EXCHANGE: [header_ref, sec0_ref, ...] */
    uint64_t exch_slots[64];
    size_t exch_slot_count;
    uint64_t active_sec_params;

    /* Forward L1 ring cursor */
    size_t nwords, filled, sb, eb;
    uint64_t sw, ew;
    size_t cur_pos;
    unsigned char cur_byte;
    bool has_cur;
    bool recover_mode;
    const char *error;
    size_t error_pos;
    size_t safe_end; /* byte offset after last cleanly finished entity */
    size_t total_entities;

    SlMarkState mark;
    uint64_t starts[SL_RING_BLOCKS];
    uint64_t ends[SL_RING_BLOCKS];
    uint64_t dots[SL_RING_BLOCKS];
} FwdHead;

static bool fwd_fail(FwdHead *s, const char *reason) {
    s->error = reason;
    s->error_pos = s->cur_pos;
    if (!s->recover_mode) {
        fprintf(stderr, "fwd byte %zu: %s\n", s->cur_pos, reason);
        exit(EXIT_FAILURE);
    }
    return false;
}

SL_MARK_TARGET static bool fwd_refill(FwdHead *s) {
    if (s->filled >= s->nwords) return false;
    size_t base = s->filled;
    size_t cnt = s->nwords - base < SL_CHUNK_BLOCKS ? s->nwords - base : SL_CHUNK_BLOCKS;
    size_t off = base & SL_RING_MASK;
    if (!sl_mark_blocks(&s->mark, s->input, s->length, base, cnt,
                        s->starts + off, s->ends + off, s->dots + off)) {
        if (!s->recover_mode) {
            fprintf(stderr, "fwd byte %zu: %s\n", s->mark.error_pos, s->mark.error);
            exit(EXIT_FAILURE);
        }
        /* Step-down to single 64B block precision in recover mode! */
        s->mark.error = NULL;
        size_t ok_cnt = 0;
        for (size_t k = 0; k < cnt; ++k) {
            SlMarkState saved = s->mark;
            if (!sl_mark_blocks(&s->mark, s->input, s->length, base + k, 1,
                                s->starts + ((base + k) & SL_RING_MASK),
                                s->ends + ((base + k) & SL_RING_MASK),
                                s->dots + ((base + k) & SL_RING_MASK))) {
                s->error = s->mark.error;
                s->error_pos = s->mark.error_pos;
                s->mark = saved;
                break;
            }
            ++ok_cnt;
        }
        s->filled += ok_cnt;
        return ok_cnt > 0;
    }
    s->filled += cnt;
    if (s->filled == s->nwords) {
        if (!sl_mark_finish(&s->mark, s->length, base, s->ends + off)) {
            s->error = s->mark.error;
            s->error_pos = s->mark.error_pos;
            if (!s->recover_mode) {
                fprintf(stderr, "fwd byte %zu: %s\n", s->mark.error_pos, s->mark.error);
                exit(EXIT_FAILURE);
            }
            return false;
        }
    }
    return true;
}

SL_MARK_TARGET static inline bool fwd_advance(FwdHead *s) {
    uint64_t w = s->sw;
    while (!w) {
        if (++s->sb >= s->filled) {
            if (!fwd_refill(s)) {
                s->has_cur = false;
                s->cur_byte = 0;
                s->cur_pos = s->length;
                return s->error == NULL;
            }
        }
        w = s->starts[s->sb & SL_RING_MASK];
    }
    size_t pos = (s->sb << 6) + (size_t)_tzcnt_u64(w);
    s->sw = _blsr_u64(w);
    s->cur_pos = pos;
    s->cur_byte = s->input[pos];
    s->has_cur = true;
    return true;
}

SL_MARK_TARGET static inline bool fwd_consume(FwdHead *s, size_t *out_start, size_t *out_end) {
    if (!s->has_cur) return fwd_fail(s, "unexpected end of input");
    if (sl_mark_punct(s->cur_byte)) return fwd_fail(s, "expected token");
    *out_start = s->cur_pos;

    uint64_t w = s->ew;
    while (!w) {
        if (++s->eb >= s->filled) {
            if (!fwd_refill(s)) return fwd_fail(s, s->error ? s->error : "missing token end");
        }
        w = s->ends[s->eb & SL_RING_MASK];
    }
    size_t end = (s->eb << 6) + (size_t)_tzcnt_u64(w);
    s->ew = _blsr_u64(w);
    *out_end = end;

    if (s->eb > s->sb) {
        s->sb = s->eb;
        s->sw = s->starts[s->eb & SL_RING_MASK] & (~UINT64_C(0) << (end & 63));
    }
    return fwd_advance(s);
}

SL_MARK_TARGET static inline bool fwd_punct(FwdHead *s, unsigned char c) {
    if (!s->has_cur || s->cur_byte != c) return fwd_fail(s, "unexpected punctuation");
    return fwd_advance(s);
}

static inline bool fwd_token_is(const FwdHead *s, size_t start, size_t end, const char *name) {
    size_t n = strlen(name);
    return end - start == n && memcmp(s->input + start, name, n) == 0;
}

static inline void fwd_ensure(FwdHead *s, size_t words) {
    size_t needed = s->frontier + s->depth + words;
    if (__builtin_expect(needed <= s->capacity, 1)) return;
    size_t cap = s->capacity;
    while (cap < needed) cap *= 2;
    uint64_t *p = malloc(cap * 8);
    if (!p) { perror("fwd malloc"); exit(EXIT_FAILURE); }
    memcpy(p, s->arena, s->frontier * 8);
    memcpy(p + cap - s->depth, s->arena + s->capacity - s->depth, s->depth * 8);
    free(s->arena);
    s->arena = p;
    s->capacity = cap;
    ++s->growths;
}

static inline void fwd_push(FwdHead *s, uint64_t v) {
    fwd_ensure(s, 1);
    s->arena[s->capacity - ++s->depth] = v;
}

static inline uint64_t *fwd_obj(FwdHead *s, unsigned kind, size_t count, size_t words, uint64_t *ref) {
    fwd_ensure(s, words);
    uint64_t *p = s->arena + s->frontier;
    *ref = REF | s->frontier;
    s->frontier += words;
    ++s->objects;
    p[0] = ((uint64_t)count << 8) | kind;
    return p;
}

static inline void fwd_atom(FwdHead *s, unsigned kind, size_t start, size_t end) {
    size_t bytes = end - start, words = 1 + (bytes + 7) / 8;
    uint64_t ref;
    uint64_t *p = fwd_obj(s, kind, bytes, words, &ref);
    if (words > 1) p[words - 1] = 0;
    memcpy(p + 1, s->input + start, bytes);
    fwd_push(s, ref);
}

static inline void fwd_box(FwdHead *s, unsigned kind, uint64_t payload) {
    uint64_t ref;
    uint64_t *p = fwd_obj(s, kind, 1, 2, &ref);
    p[1] = payload;
    fwd_push(s, kind == 5 ? (INT_BOX | (ref & PAYLOAD)) : ref);
}

static inline void fwd_open(FwdHead *s, Tag tag) {
    fwd_ensure(s, 2);
    s->depth += 2;
    size_t at = s->capacity - s->depth;
    s->arena[at] = s->frame_depth;
    s->arena[at + 1] = tag;
    s->frame_depth = s->depth;
}

static inline bool fwd_close(FwdHead *s) {
    if (!s->frame_depth) return fwd_fail(s, "empty frame stack");
    size_t depth = s->frame_depth, prev = s->arena[s->capacity - depth];
    size_t n = s->depth - depth;
    Tag tag = (Tag)s->arena[s->capacity - depth + 1];
    if (tag == TYPED && n != 2) return fwd_fail(s, "typed value needs one argument");
    static const unsigned kinds[] = {0, 1, 1, 8, 0, 9, 10, 11};
    uint64_t ref;
    uint64_t *p = fwd_obj(s, kinds[tag], n, n + 1, &ref);
    size_t first = s->capacity - depth - 1;
    for (size_t i = 0; i < n; ++i) p[i + 1] = s->arena[first - i];
    s->depth = depth - 2;
    s->frame_depth = prev;
    fwd_push(s, ref);
    return true;
}

static inline bool fwd_has_dot(const FwdHead *s, size_t start, size_t end) {
    size_t sb = start >> 6, eb = (end - 1) >> 6;
    uint64_t lo_mask = ~UINT64_C(0) << (start & 63);
    uint64_t hi_mask = ~UINT64_C(0) >> (63 - ((end - 1) & 63));
    if (sb == eb) return (s->dots[sb & SL_RING_MASK] & lo_mask & hi_mask) != 0;
    if (eb - sb >= SL_RING_BLOCKS - SL_CHUNK_BLOCKS) {
        for (size_t p = start; p < end; ++p)
            if (s->input[p] == '.') return true;
        return false;
    }
    if (s->dots[sb & SL_RING_MASK] & lo_mask) return true;
    for (size_t b = sb + 1; b < eb; ++b)
        if (s->dots[b & SL_RING_MASK]) return true;
    return (s->dots[eb & SL_RING_MASK] & hi_mask) != 0;
}

SL_MARK_TARGET static inline bool fwd_scalar(FwdHead *s) {
    unsigned char c = s->cur_byte;
    size_t start, end;
    if (!fwd_consume(s, &start, &end)) return false;
    if (c == '$') { fwd_push(s, MISSING); return true; }
    if (c == '*') { fwd_push(s, DERIVED); return true; }
    if (c == '#') {
        uint64_t id;
        const char *err = NULL;
        if (!parse_uint_checked(s->input, start + 1, end, UINT64_MAX,
                                s->mark.any_interior_break, &id, &err))
            return fwd_fail(s, err);
        if (!id) return fwd_fail(s, "zero STEP reference");
        fwd_box(s, 6, id);
        return true;
    }
    if (c == '\'') { fwd_atom(s, 3, start, end); return true; }
    if (c == '"')  { fwd_atom(s, 7, start, end); return true; }
    if (c == '.' && end - start >= 3 && s->input[end - 1] == '.') {
        fwd_atom(s, 4, start, end);
        return true;
    }
    bool real = fwd_has_dot(s, start, end);
    const char *err = NULL;
    if (real) {
        uint64_t bits;
        if (!parse_real_checked(s->input, s->length, start, end,
                                s->mark.any_interior_break, &bits, &err))
            return fwd_fail(s, err);
        fwd_push(s, bits);
    } else {
        bool neg = c == '-';
        if (neg || c == '+') ++start;
        uint64_t limit = neg ? UINT64_C(0x8000000000000000) : INT64_MAX;
        uint64_t mag;
        if (!parse_uint_checked(s->input, start, end, limit,
                                s->mark.any_interior_break, &mag, &err))
            return fwd_fail(s, err);
        uint64_t bits = neg ? UINT64_C(0) - mag : mag;
        if (mag <= (neg ? UINT64_C(140737488355328) : UINT64_C(140737488355327)))
            fwd_push(s, SMALL_INT | (bits & PAYLOAD));
        else
            fwd_box(s, 5, bits);
    }
    return true;
}

SL_MARK_TARGET static inline bool fwd_named(FwdHead *s, Tag tag) {
    size_t start, end;
    if (!fwd_consume(s, &start, &end)) return false;
    fwd_open(s, tag);
    fwd_atom(s, 2, start, end);
    return fwd_punct(s, '(');
}

SL_MARK_TARGET static bool fwd_parse_arg_tree(FwdHead *s, size_t target_frame_depth) {
    if (s->cur_byte == ')') goto close_top;
    for (;;) {
        unsigned char c = s->cur_byte;
        if (c == '(') {
            fwd_open(s, AGGREGATE);
            if (!fwd_advance(s)) return false;
            if (s->cur_byte == ')') goto close_top;
            continue;
        }
        if (is_name_start(c)) {
            if (!fwd_named(s, TYPED)) return false;
            if (s->cur_byte == ')') goto close_top;
            continue;
        }
        if (!fwd_scalar(s)) return false;
        if (s->cur_byte == ',') { if (!fwd_advance(s)) return false; continue; }
    close_top:
        for (;;) {
            if (!fwd_punct(s, ')')) return false;
            if (!fwd_close(s)) return false;
            if (s->frame_depth == target_frame_depth) return true;
            if (s->cur_byte == ',') { if (!fwd_advance(s)) return false; break; }
        }
    }
}

static inline void fwd_record_entity(FwdHead *s, uint64_t ref) {
    if (s->sec_ent_count == s->sec_ent_cap) {
        s->sec_ent_cap = s->sec_ent_cap ? s->sec_ent_cap * 2 : 65536;
        s->sec_entities = realloc(s->sec_entities, s->sec_ent_cap * sizeof(uint64_t));
        if (!s->sec_entities) { perror("realloc"); exit(EXIT_FAILURE); }
    }
    s->sec_entities[s->sec_ent_count++] = ref;
}

SL_MARK_TARGET static bool fwd_parse_one_entity(FwdHead *s) {
    size_t saved_f = s->frame_depth;
    fwd_open(s, ASSIGNMENT);
    if (!fwd_scalar(s)) return false;
    if (!fwd_punct(s, '=')) return false;
    if (s->cur_byte == '(') {
        if (!fwd_advance(s)) return false;
        fwd_open(s, COMPLEX);
        do {
            size_t ns = s->frame_depth;
            if (!fwd_named(s, NAMED)) return false;
            if (!fwd_parse_arg_tree(s, ns)) return false;
        } while (s->cur_byte != ')');
        if (!fwd_advance(s)) return false;
        if (!fwd_close(s)) return false;
    } else {
        size_t ns = s->frame_depth;
        if (!fwd_named(s, NAMED)) return false;
        if (!fwd_parse_arg_tree(s, ns)) return false;
    }
    size_t semi_pos = s->cur_pos;
    if (!fwd_punct(s, ';')) return false;
    if (!fwd_close(s)) return false;
    /* Pop the ASSIGNMENT ref off arena stack into sec_entities! */
    uint64_t assign_ref = s->arena[s->capacity - s->depth--];
    (void)saved_f;
    fwd_record_entity(s, assign_ref);
    ++s->total_entities;
    s->safe_end = semi_pos + 1;
    return true;
}

/* ==========================================================================
 * HEAD 1: BACKWARD L1-16K ENGINE (end-based offsets, high -> low, zero-copy)
 * ========================================================================== */

typedef struct {
    size_t ent_start;
    size_t dst_off_before;
    size_t objects_before;
} RevUndoEntry;

typedef struct {
    const unsigned char *input;
    size_t length;
    uint64_t *arena;
    size_t capacity, dst_off, stk_top, objects, growths;
    size_t direct_flat_aggs, direct_flat_slots;

    /* Completed entity refs in reverse order (index 0 = last entity in file) */
    uint64_t *rev_entities;
    size_t rev_ent_count, rev_ent_cap;

    /* Small undo ring to cleanly rewind any giant-entity overlap at meeting point */
    RevUndoEntry undo[REV_UNDO_RING];
    size_t undo_count;

    size_t earliest_ent_start; /* exact byte offset of earliest parsed entity */
    bool hit_data_start;       /* true if Head 1 reached DATA keyword */

    /* Reverse L1 ring cursor */
    size_t nblocks, low_filled, hb, sb;
    uint64_t hw, sw;
    size_t cur_pos;
    unsigned char cur_byte;
    bool has_cur;
    bool recover_mode;
    const char *error;
    size_t error_pos;

    SlRevMarkState mark;
    uint64_t rheads[SL_RING_BLOCKS];
    uint64_t rstarts[SL_RING_BLOCKS];
    uint64_t dots[SL_RING_BLOCKS];

    DragonMeet *meet;
    int pin_cpu;
} RevHead;

static bool rev_fail(RevHead *s, const char *reason) {
    s->error = reason;
    s->error_pos = s->cur_pos;
    if (!s->recover_mode) {
        fprintf(stderr, "rev byte %zu: %s\n", s->cur_pos, reason);
        exit(EXIT_FAILURE);
    }
    return false;
}

SL_MARK_TARGET static bool rev_refill(RevHead *s) {
    if (s->low_filled == 0) return false;
    size_t cnt = s->low_filled < SL_CHUNK_BLOCKS ? s->low_filled : SL_CHUNK_BLOCKS;
    size_t first = s->low_filled - cnt;
    size_t off = first & SL_RING_MASK;
    bool ok = true;
    SlRevMarkState saved_chunk = s->mark;
    if (off + cnt <= SL_RING_BLOCKS) {
        ok = sl_mark_blocks_rev(&s->mark, s->input, s->length, first, cnt,
                                s->rheads + off, s->rstarts + off, s->dots + off);
    } else {
        size_t part2 = (off + cnt) - SL_RING_BLOCKS;
        size_t part1 = cnt - part2;
        ok = sl_mark_blocks_rev(&s->mark, s->input, s->length, first + part1, part2,
                                s->rheads, s->rstarts, s->dots) &&
             sl_mark_blocks_rev(&s->mark, s->input, s->length, first, part1,
                                s->rheads + off, s->rstarts + off, s->dots + off);
    }
    if (ok) {
        s->low_filled = first;
        return true;
    }
    if (!s->recover_mode) {
        fprintf(stderr, "rev byte %zu: %s\n", s->mark.error_pos, s->mark.error);
        exit(EXIT_FAILURE);
    }
    /* Recover mode: step down to SINGLE 64B BLOCK granularity from high -> low
     * so we recover every valid entity right up to the exact damaged block! */
    s->mark = saved_chunk;
    size_t ok_blocks = 0;
    for (size_t k = 0; k < cnt; ++k) {
        size_t b = s->low_filled - 1 - k;
        size_t slot = b & SL_RING_MASK;
        SlRevMarkState bsave = s->mark;
        if (!sl_mark_blocks_rev(&s->mark, s->input, s->length, b, 1,
                                &s->rheads[slot], &s->rstarts[slot], &s->dots[slot])) {
            s->error = s->mark.error;
            s->error_pos = s->mark.error_pos;
            s->mark = bsave;
            break;
        }
        ++ok_blocks;
    }
    s->low_filled -= ok_blocks;
    return ok_blocks > 0;
}

SL_MARK_TARGET static inline unsigned pop_high_bit(uint64_t *w) {
    unsigned bit = 63u - (unsigned)__builtin_clzll(*w);
    *w ^= UINT64_C(1) << bit;
    return bit;
}

SL_MARK_TARGET static inline bool rev_advance(RevHead *s) {
    uint64_t w = s->hw;
    while (!w) {
        if (s->hb == 0) {
            s->has_cur = false;
            s->cur_byte = 0;
            s->cur_pos = 0;
            return true;
        }
        --s->hb;
        if (s->hb < s->low_filled) {
            if (!rev_refill(s)) {
                s->has_cur = false;
                s->cur_byte = 0;
                return false;
            }
        }
        w = s->rheads[s->hb & SL_RING_MASK];
    }
    unsigned bit = pop_high_bit(&w);
    s->hw = w;
    size_t pos = (s->hb << 6) + bit;
    s->cur_pos = pos;
    s->cur_byte = s->input[pos];
    s->has_cur = true;
    return true;
}

SL_MARK_TARGET static inline bool rev_consume(RevHead *s, size_t *out_start, size_t *out_end) {
    if (!s->has_cur) return rev_fail(s, "unexpected start of input");
    if (sl_mark_punct(s->cur_byte)) return rev_fail(s, "expected token");
    size_t end = s->cur_pos + 1;

    uint64_t w = s->sw;
    while (!w) {
        if (s->sb == 0) return rev_fail(s, "missing token start");
        --s->sb;
        if (s->sb < s->low_filled) {
            if (!rev_refill(s)) return false;
        }
        w = s->rstarts[s->sb & SL_RING_MASK];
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
        s->hw = s->rheads[s->sb & SL_RING_MASK] & mask;
    }
    return rev_advance(s);
}

SL_MARK_TARGET static inline bool rev_punct(RevHead *s, unsigned char c) {
    if (!s->has_cur || s->cur_byte != c) return rev_fail(s, "unexpected punctuation");
    return rev_advance(s);
}

static inline bool rev_token_is(const RevHead *s, size_t start, size_t end, const char *name) {
    size_t n = strlen(name);
    return end - start == n && memcmp(s->input + start, name, n) == 0;
}

static inline void rev_ensure(RevHead *s, size_t words) {
    size_t needed = s->stk_top + s->dst_off + words;
    if (__builtin_expect(needed <= s->capacity, 1)) return;
    size_t cap = s->capacity;
    while (cap < needed) cap *= 2;
    uint64_t *p = malloc(cap * 8);
    if (!p) { perror("rev malloc"); exit(EXIT_FAILURE); }
    memcpy(p, s->arena, s->stk_top * 8);
    memcpy(p + cap - s->dst_off, s->arena + s->capacity - s->dst_off, s->dst_off * 8);
    free(s->arena);
    s->arena = p;
    s->capacity = cap;
    ++s->growths;
}

static inline void rev_stk_push(RevHead *s, uint64_t v) {
    rev_ensure(s, 1);
    s->arena[s->stk_top++] = v;
}

static inline uint64_t *rev_alloc_obj(RevHead *s, unsigned kind, size_t count, size_t words, uint64_t *ref) {
    rev_ensure(s, words);
    s->dst_off += words;
    ++s->objects;
    uint64_t *p = s->arena + s->capacity - s->dst_off;
    p[0] = ((uint64_t)count << 8) | kind;
    *ref = REF | s->dst_off;
    return p;
}

static inline uint64_t rev_emit_atom(RevHead *s, unsigned kind, size_t start, size_t end) {
    size_t bytes = end - start, words = 1 + (bytes + 7) / 8;
    uint64_t ref;
    uint64_t *p = rev_alloc_obj(s, kind, bytes, words, &ref);
    if (words > 1) p[words - 1] = 0;
    memcpy(p + 1, s->input + start, bytes);
    return ref;
}

static inline uint64_t rev_emit_box(RevHead *s, unsigned kind, uint64_t payload) {
    uint64_t ref;
    uint64_t *p = rev_alloc_obj(s, kind, 1, 2, &ref);
    p[1] = payload;
    return kind == 5 ? (INT_BOX | (ref & PAYLOAD)) : ref;
}

static inline uint64_t rev_emit_from_stk(RevHead *s, unsigned kind, size_t stk_base) {
    size_t n = s->stk_top - stk_base;
    uint64_t ref;
    uint64_t *p = rev_alloc_obj(s, kind, n, n + 1, &ref);
    uint64_t *src = s->arena + stk_base;
    for (size_t i = 0; i < n; ++i) p[1 + i] = src[n - 1 - i];
    s->stk_top = stk_base;
    return ref;
}

static inline uint64_t rev_emit_named_from_stk(RevHead *s, uint64_t name_ref, size_t stk_base) {
    size_t n = s->stk_top - stk_base;
    uint64_t ref;
    uint64_t *p = rev_alloc_obj(s, 1, n + 1, n + 2, &ref);
    p[1] = name_ref;
    uint64_t *src = s->arena + stk_base;
    for (size_t i = 0; i < n; ++i) p[2 + i] = src[n - 1 - i];
    s->stk_top = stk_base;
    return ref;
}

static inline bool rev_has_dot(const RevHead *s, size_t start, size_t end) {
    size_t sb = start >> 6, eb = (end - 1) >> 6;
    uint64_t lo_mask = ~UINT64_C(0) << (start & 63);
    uint64_t hi_mask = ~UINT64_C(0) >> (63 - ((end - 1) & 63));
    if (sb == eb) return (s->dots[sb & SL_RING_MASK] & lo_mask & hi_mask) != 0;
    if (eb - sb >= SL_RING_BLOCKS - SL_CHUNK_BLOCKS) {
        for (size_t p = start; p < end; ++p)
            if (s->input[p] == '.') return true;
        return false;
    }
    if (s->dots[sb & SL_RING_MASK] & lo_mask) return true;
    for (size_t b = sb + 1; b < eb; ++b)
        if (s->dots[b & SL_RING_MASK]) return true;
    return (s->dots[eb & SL_RING_MASK] & hi_mask) != 0;
}

static inline bool rev_might_allocate(const RevHead *s, size_t ts, size_t te) {
    unsigned char c = s->input[ts];
    if (c == '#' || c == '\'' || c == '"') return true;
    if (c == '.' && te - ts >= 3 && s->input[te - 1] == '.') return true;
    if (c != '$' && c != '*' && te - ts >= 15 && !rev_has_dot(s, ts, te)) return true;
    return false;
}

static inline bool rev_parse_scalar(RevHead *s, size_t start, size_t end, uint64_t *val_out) {
    unsigned char c = s->input[start];
    if (c == '$') { *val_out = MISSING; return true; }
    if (c == '*') { *val_out = DERIVED; return true; }
    if (c == '#') {
        uint64_t id;
        const char *err = NULL;
        if (!parse_uint_checked(s->input, start + 1, end, UINT64_MAX,
                                s->mark.any_interior_break, &id, &err))
            return rev_fail(s, err);
        if (!id) return rev_fail(s, "zero STEP reference");
        *val_out = rev_emit_box(s, 6, id);
        return true;
    }
    if (c == '\'') { *val_out = rev_emit_atom(s, 3, start, end); return true; }
    if (c == '"')  { *val_out = rev_emit_atom(s, 7, start, end); return true; }
    if (c == '.' && end - start >= 3 && s->input[end - 1] == '.') {
        *val_out = rev_emit_atom(s, 4, start, end);
        return true;
    }
    const char *err = NULL;
    if (rev_has_dot(s, start, end)) {
        if (!parse_real_checked(s->input, s->length, start, end,
                                s->mark.any_interior_break, val_out, &err))
            return rev_fail(s, err);
        return true;
    }
    bool neg = c == '-';
    if (neg || c == '+') ++start;
    uint64_t limit = neg ? UINT64_C(0x8000000000000000) : INT64_MAX;
    uint64_t mag;
    if (!parse_uint_checked(s->input, start, end, limit,
                            s->mark.any_interior_break, &mag, &err))
        return rev_fail(s, err);
    uint64_t bits = neg ? UINT64_C(0) - mag : mag;
    if (mag <= (neg ? UINT64_C(140737488355328) : UINT64_C(140737488355327))) {
        *val_out = SMALL_INT | (bits & PAYLOAD);
        return true;
    }
    *val_out = rev_emit_box(s, 5, bits);
    return true;
}

static inline void rev_spill_flat(RevHead *s, size_t base_dst, size_t flat_n) {
    rev_ensure(s, flat_n);
    uint64_t *src = s->arena + s->capacity - s->dst_off;
    for (size_t i = 0; i < flat_n; ++i)
        s->arena[s->stk_top++] = src[flat_n - 1 - i];
    s->dst_off = base_dst;
}

SL_MARK_TARGET static bool rev_parse_paren(RevHead *s, uint64_t *ref_out) {
    if (!rev_punct(s, ')')) return false;
    size_t stk_base = s->stk_top;
    size_t base_dst = s->dst_off;
    size_t flat_n = 0;
    bool flat = true;

    if (s->has_cur && s->cur_byte == '(') {
        if (!rev_advance(s)) return false;
        if (s->has_cur && !sl_mark_punct(s->cur_byte))
            return rev_fail(s, "typed value needs one argument");
        rev_alloc_obj(s, 0, 0, 1, ref_out);
        ++s->direct_flat_aggs;
        return true;
    }

    for (;;) {
        if (!s->has_cur) return rev_fail(s, "unexpected start inside arglist");
        if (s->cur_byte == ')') {
            if (flat && flat_n) rev_spill_flat(s, base_dst, flat_n);
            flat = false;
            uint64_t child;
            if (!rev_parse_paren(s, &child)) return false;
            rev_stk_push(s, child);
        } else {
            size_t ts, te;
            if (!rev_consume(s, &ts, &te)) return false;
            if (flat && rev_might_allocate(s, ts, te)) {
                if (flat_n) rev_spill_flat(s, base_dst, flat_n);
                flat = false;
            }
            uint64_t val;
            if (!rev_parse_scalar(s, ts, te, &val)) return false;
            if (flat) {
                rev_ensure(s, 1);
                s->arena[s->capacity - ++s->dst_off] = val;
                ++flat_n;
            } else {
                rev_stk_push(s, val);
            }
        }
        if (!s->has_cur) return rev_fail(s, "unclosed arglist");
        if (s->cur_byte == ',') { if (!rev_advance(s)) return false; continue; }
        if (s->cur_byte == '(') { if (!rev_advance(s)) return false; break; }
        return rev_fail(s, "expected ',' or '('");
    }

    if (s->has_cur && !sl_mark_punct(s->cur_byte)) {
        size_t ns, ne;
        if (!rev_consume(s, &ns, &ne)) return false;
        if (!is_name_start(s->input[ns])) return rev_fail(s, "invalid typed name");
        if (flat) {
            if (flat_n != 1) return rev_fail(s, "typed value needs one argument");
            uint64_t arg = s->arena[s->capacity - s->dst_off];
            s->dst_off = base_dst;
            uint64_t nref = rev_emit_atom(s, 2, ns, ne);
            uint64_t *p = rev_alloc_obj(s, 1, 2, 3, ref_out);
            p[1] = nref; p[2] = arg;
            return true;
        }
        if (s->stk_top - stk_base != 1) return rev_fail(s, "typed value needs one argument");
        uint64_t nref = rev_emit_atom(s, 2, ns, ne);
        *ref_out = rev_emit_named_from_stk(s, nref, stk_base);
        return true;
    }

    if (flat) {
        rev_ensure(s, 1);
        s->dst_off += 1;
        ++s->objects;
        ++s->direct_flat_aggs;
        s->direct_flat_slots += flat_n;
        s->arena[s->capacity - s->dst_off] = ((uint64_t)flat_n << 8) | 0;
        *ref_out = REF | s->dst_off;
        return true;
    }
    *ref_out = rev_emit_from_stk(s, 0, stk_base);
    return true;
}

SL_MARK_TARGET static bool rev_parse_named_comp(RevHead *s, uint64_t *ref_out) {
    if (!rev_punct(s, ')')) return false;
    size_t stk_base = s->stk_top;
    if (s->has_cur && s->cur_byte == '(') {
        if (!rev_advance(s)) return false;
    } else {
        for (;;) {
            if (!s->has_cur) return rev_fail(s, "unexpected start in complex");
            if (s->cur_byte == ')') {
                uint64_t ch;
                if (!rev_parse_paren(s, &ch)) return false;
                rev_stk_push(s, ch);
            } else {
                size_t ts, te;
                if (!rev_consume(s, &ts, &te)) return false;
                uint64_t v;
                if (!rev_parse_scalar(s, ts, te, &v)) return false;
                rev_stk_push(s, v);
            }
            if (!s->has_cur) return rev_fail(s, "unclosed complex component");
            if (s->cur_byte == ',') { if (!rev_advance(s)) return false; continue; }
            if (s->cur_byte == '(') { if (!rev_advance(s)) return false; break; }
            return rev_fail(s, "expected ',' or '('");
        }
    }
    size_t ns, ne;
    if (!rev_consume(s, &ns, &ne)) return false;
    uint64_t nref = rev_emit_atom(s, 2, ns, ne);
    *ref_out = rev_emit_named_from_stk(s, nref, stk_base);
    return true;
}

static inline void rev_record_entity(RevHead *s, uint64_t ref, size_t ent_start,
                                     size_t dst_before, size_t obj_before) {
    if (s->rev_ent_count == s->rev_ent_cap) {
        s->rev_ent_cap = s->rev_ent_cap ? s->rev_ent_cap * 2 : 65536;
        s->rev_entities = realloc(s->rev_entities, s->rev_ent_cap * sizeof(uint64_t));
        if (!s->rev_entities) { perror("realloc"); exit(EXIT_FAILURE); }
    }
    s->rev_entities[s->rev_ent_count++] = ref;
    s->undo[s->undo_count++ & (REV_UNDO_RING - 1)] =
        (RevUndoEntry){ent_start, dst_before, obj_before};
    s->earliest_ent_start = ent_start;
}

/* Parse one DATA entity assignment going right-to-left.
 * Returns:  1 = parsed entity,  0 = reached DATA keyword (clean end of DATA), -1 = error. */
SL_MARK_TARGET static int rev_parse_one_entity(RevHead *s) {
    size_t dst_before = s->dst_off;
    size_t obj_before = s->objects;
    size_t stk_saved  = s->stk_top;

    if (!rev_punct(s, ';')) goto err;
    if (!s->has_cur) { rev_fail(s, "unexpected start of file"); goto err; }

    /* DATA; (reached start of DATA section cleanly!) */
    if (s->cur_byte != ')') {
        size_t ts, te;
        if (!rev_consume(s, &ts, &te)) goto err;
        if (rev_token_is(s, ts, te, "DATA")) {
            s->hit_data_start = true;
            return 0;
        }
        rev_fail(s, "expected ')' or DATA");
        goto err;
    }

    if (!rev_advance(s)) goto err; /* consumed ')' */
    size_t rec_stk_base = s->stk_top;
    uint64_t rec_ref = 0;
    bool was_complex = false;

    if (s->has_cur && s->cur_byte == '(') {
        if (!rev_advance(s)) goto err;
        size_t ns, ne;
        if (!rev_consume(s, &ns, &ne)) goto err;
        if (rev_token_is(s, ns, ne, "DATA")) {
            s->hit_data_start = true;
            return 0;
        }
        uint64_t nref = rev_emit_atom(s, 2, ns, ne);
        rec_ref = rev_emit_named_from_stk(s, nref, rec_stk_base);
    } else {
        for (;;) {
            if (!s->has_cur) { rev_fail(s, "unexpected start in entity"); goto err; }
            if (s->cur_byte == ')') {
                if (!rev_advance(s)) goto err;
                size_t in_stk = s->stk_top;
                size_t in_dst = s->dst_off;
                size_t in_flat_n = 0;
                bool in_flat = true;
                if (s->has_cur && s->cur_byte == '(') {
                    if (!rev_advance(s)) goto err;
                } else {
                    for (;;) {
                        if (!s->has_cur) { rev_fail(s, "unexpected start in inner"); goto err; }
                        if (s->cur_byte == ')') {
                            if (in_flat && in_flat_n) rev_spill_flat(s, in_dst, in_flat_n);
                            in_flat = false;
                            uint64_t ch;
                            if (!rev_parse_paren(s, &ch)) goto err;
                            rev_stk_push(s, ch);
                        } else {
                            size_t xs, xe;
                            if (!rev_consume(s, &xs, &xe)) goto err;
                            if (in_flat && rev_might_allocate(s, xs, xe)) {
                                if (in_flat_n) rev_spill_flat(s, in_dst, in_flat_n);
                                in_flat = false;
                            }
                            uint64_t v;
                            if (!rev_parse_scalar(s, xs, xe, &v)) goto err;
                            if (in_flat) {
                                rev_ensure(s, 1);
                                s->arena[s->capacity - ++s->dst_off] = v;
                                ++in_flat_n;
                            } else {
                                rev_stk_push(s, v);
                            }
                        }
                        if (!s->has_cur) { rev_fail(s, "unclosed inner"); goto err; }
                        if (s->cur_byte == ',') { if (!rev_advance(s)) goto err; continue; }
                        if (s->cur_byte == '(') { if (!rev_advance(s)) goto err; break; }
                        rev_fail(s, "expected ',' or '('"); goto err;
                    }
                }
                if (s->has_cur && !sl_mark_punct(s->cur_byte)) {
                    size_t ns, ne;
                    if (!rev_consume(s, &ns, &ne)) goto err;
                    if (!is_name_start(s->input[ns])) { rev_fail(s, "invalid name"); goto err; }
                    if (in_stk == rec_stk_base && s->has_cur && s->cur_byte == ')') {
                        if (in_flat && in_flat_n) rev_spill_flat(s, in_dst, in_flat_n);
                        uint64_t nref = rev_emit_atom(s, 2, ns, ne);
                        rev_stk_push(s, rev_emit_named_from_stk(s, nref, in_stk));
                        while (s->has_cur && s->cur_byte == ')') {
                            uint64_t comp;
                            if (!rev_parse_named_comp(s, &comp)) goto err;
                            rev_stk_push(s, comp);
                        }
                        if (!rev_punct(s, '(')) goto err;
                        rec_ref = rev_emit_from_stk(s, 8, rec_stk_base);
                        was_complex = true;
                        break;
                    }
                    if (in_stk == rec_stk_base && s->has_cur && s->cur_byte == '(') {
                        if (!rev_advance(s)) goto err;
                        if (s->has_cur && s->cur_byte == '=') {
                            if (in_flat && in_flat_n) rev_spill_flat(s, in_dst, in_flat_n);
                            uint64_t nref = rev_emit_atom(s, 2, ns, ne);
                            rev_stk_push(s, rev_emit_named_from_stk(s, nref, in_stk));
                            rec_ref = rev_emit_from_stk(s, 8, rec_stk_base);
                            was_complex = true;
                            break;
                        }
                        uint64_t typed_ref;
                        if (in_flat) {
                            if (in_flat_n != 1) { rev_fail(s, "typed value needs one argument"); goto err; }
                            uint64_t arg = s->arena[s->capacity - s->dst_off];
                            s->dst_off = in_dst;
                            uint64_t nref = rev_emit_atom(s, 2, ns, ne);
                            uint64_t *p = rev_alloc_obj(s, 1, 2, 3, &typed_ref);
                            p[1] = nref; p[2] = arg;
                        } else {
                            if (s->stk_top - in_stk != 1) { rev_fail(s, "typed value needs one argument"); goto err; }
                            uint64_t nref = rev_emit_atom(s, 2, ns, ne);
                            typed_ref = rev_emit_named_from_stk(s, nref, in_stk);
                        }
                        rev_stk_push(s, typed_ref);
                        size_t ons, one;
                        if (!rev_consume(s, &ons, &one)) goto err;
                        uint64_t onref = rev_emit_atom(s, 2, ons, one);
                        rec_ref = rev_emit_named_from_stk(s, onref, rec_stk_base);
                        goto expect_eq;
                    }
                    uint64_t typed_ref;
                    if (in_flat) {
                        if (in_flat_n != 1) { rev_fail(s, "typed value needs one argument"); goto err; }
                        uint64_t arg = s->arena[s->capacity - s->dst_off];
                        s->dst_off = in_dst;
                        uint64_t nref = rev_emit_atom(s, 2, ns, ne);
                        uint64_t *p = rev_alloc_obj(s, 1, 2, 3, &typed_ref);
                        p[1] = nref; p[2] = arg;
                    } else {
                        if (s->stk_top - in_stk != 1) { rev_fail(s, "typed value needs one argument"); goto err; }
                        uint64_t nref = rev_emit_atom(s, 2, ns, ne);
                        typed_ref = rev_emit_named_from_stk(s, nref, in_stk);
                    }
                    rev_stk_push(s, typed_ref);
                } else {
                    uint64_t agg_ref;
                    if (in_flat) {
                        rev_ensure(s, 1);
                        s->dst_off += 1;
                        ++s->objects;
                        ++s->direct_flat_aggs;
                        s->direct_flat_slots += in_flat_n;
                        s->arena[s->capacity - s->dst_off] = ((uint64_t)in_flat_n << 8) | 0;
                        agg_ref = REF | s->dst_off;
                    } else {
                        agg_ref = rev_emit_from_stk(s, 0, in_stk);
                    }
                    rev_stk_push(s, agg_ref);
                }
            } else {
                size_t xs, xe;
                if (!rev_consume(s, &xs, &xe)) goto err;
                uint64_t v;
                if (!rev_parse_scalar(s, xs, xe, &v)) goto err;
                rev_stk_push(s, v);
            }
            if (!s->has_cur) { rev_fail(s, "unclosed entity parens"); goto err; }
            if (s->cur_byte == ',') { if (!rev_advance(s)) goto err; continue; }
            if (s->cur_byte == '(') {
                if (!rev_advance(s)) goto err;
                size_t ns, ne;
                if (!rev_consume(s, &ns, &ne)) goto err;
                if (rev_token_is(s, ns, ne, "DATA")) {
                    /* Reached DATA(params); — rewind temporary work and stop cleanly! */
                    s->dst_off = dst_before;
                    s->objects = obj_before;
                    s->stk_top = stk_saved;
                    s->hit_data_start = true;
                    return 0;
                }
                uint64_t nref = rev_emit_atom(s, 2, ns, ne);
                rec_ref = rev_emit_named_from_stk(s, nref, rec_stk_base);
                break;
            }
            rev_fail(s, "expected ',' or '('"); goto err;
        }
    }

expect_eq:
    (void)was_complex;
    if (!rev_punct(s, '=')) goto err;
    size_t ids, ide;
    if (!rev_consume(s, &ids, &ide)) goto err;
    if (s->input[ids] != '#') { rev_fail(s, "expected #id"); goto err; }
    uint64_t id;
    const char *err_s = NULL;
    if (!parse_uint_checked(s->input, ids + 1, ide, UINT64_MAX,
                            s->mark.any_interior_break, &id, &err_s)) {
        rev_fail(s, err_s);
        goto err;
    }
    if (!id) { rev_fail(s, "zero STEP reference"); goto err; }
    uint64_t id_ref = rev_emit_box(s, 6, id);
    uint64_t assign_ref;
    uint64_t *p = rev_alloc_obj(s, 11, 2, 3, &assign_ref);
    p[1] = id_ref;
    p[2] = rec_ref;
    rev_record_entity(s, assign_ref, ids, dst_before, obj_before);
    return 1;

err:
    s->dst_off = dst_before;
    s->objects = obj_before;
    s->stk_top = stk_saved;
    return -1;
}

static void pin_this_thread(int cpu) {
    if (cpu < 0) return;
    cpu_set_t set;
    CPU_ZERO(&set);
    CPU_SET(cpu, &set);
    (void)pthread_setaffinity_np(pthread_self(), sizeof(set), &set);
}

static void *rev_head_thread(void *arg) {
    RevHead *s = (RevHead *)arg;
    pin_this_thread(s->pin_cpu);

    s->nblocks = (s->length + 63) >> 6;
    sl_rev_mark_init(&s->mark);
    s->low_filled = s->nblocks;
    if (!rev_refill(s)) return NULL;
    s->hb = s->nblocks - 1;
    s->sb = s->nblocks - 1;
    s->hw = s->rheads[s->hb & SL_RING_MASK];
    s->sw = s->rstarts[s->sb & SL_RING_MASK];
    if (!rev_advance(s)) return NULL;

    /* Consume trailing END-ISO-10303-21; ENDSEC; */
    size_t ts, te;
    if (!rev_punct(s, ';')) return NULL;
    if (!rev_consume(s, &ts, &te) || !rev_token_is(s, ts, te, "END-ISO-10303-21")) {
        rev_fail(s, "expected END-ISO-10303-21");
        return NULL;
    }
    if (!rev_punct(s, ';')) return NULL;
    if (!rev_consume(s, &ts, &te) || !rev_token_is(s, ts, te, "ENDSEC")) {
        rev_fail(s, "expected ENDSEC");
        return NULL;
    }
    s->earliest_ent_start = s->cur_pos + 1; /* byte after last ';' if DATA is empty */

    size_t batch = 0;
    size_t cached_fwd = 0;
    for (;;) {
        if ((batch & 63) == 0) {
            atomic_store_explicit(&s->meet->rev_frontier, s->earliest_ent_start, memory_order_relaxed);
            cached_fwd = atomic_load_explicit(&s->meet->fwd_frontier, memory_order_relaxed);
        }
        if (!s->has_cur || s->cur_pos <= cached_fwd + MEET_GUARD_BYTES) break;
        int rc = rev_parse_one_entity(s);
        if (rc <= 0) break;
        ++batch;
    }
    atomic_store_explicit(&s->meet->rev_frontier, s->earliest_ent_start, memory_order_release);
    return NULL;
}

/* ==========================================================================
 * PARALLEL FINALIZE: copy + relocate rev_arena to standard 0-based exact[]
 * ========================================================================== */

typedef struct {
    const uint64_t *rev_src;   /* rev_arena + rev_cap - rev_words */
    size_t rev_words;
    uint64_t *exact_rev_dst;   /* exact + fwd_words */
    uint64_t bias;             /* fwd_words + rev_words */
    const uint64_t *rev_ents;
    size_t rev_ent_count;
    uint64_t *sec_rev_slots;   /* exact + sec_off + 2 + fwd_ent_count */
    int pin_cpu;
} RevRelocJob;

static void *rev_reloc_thread(void *arg) {
    RevRelocJob *j = (RevRelocJob *)arg;
    pin_this_thread(j->pin_cpu);

    const uint64_t *src = j->rev_src;
    uint64_t *dst = j->exact_rev_dst;
    const size_t n = j->rev_words;
    const uint64_t bias = j->bias;

    size_t pos = 0;
    while (pos < n) {
        uint64_t hdr = src[pos];
        dst[pos] = hdr;
        unsigned kind = (unsigned)(hdr & 255u);
        size_t cnt = (size_t)(hdr >> 8);
        if (kind == 2 || kind == 3 || kind == 4 || kind == 7) {
            /* Raw atom: copy payload bytes verbatim */
            size_t pw = (cnt + 7) >> 3;
            for (size_t k = 1; k <= pw; ++k) dst[pos + k] = src[pos + k];
            pos += 1 + pw;
        } else if (kind == 5 || kind == 6) {
            /* Boxed int / #id: payload is raw uint64_t */
            dst[pos + 1] = src[pos + 1];
            pos += 2;
        } else {
            /* Compound object (0, 1, 8, 9, 10, 11): relocate REF / INT_BOX slots */
            for (size_t k = 1; k <= cnt; ++k) {
                uint64_t slot = src[pos + k];
                uint64_t tag = slot & ~PAYLOAD;
                if (tag == REF || tag == INT_BOX)
                    slot = tag | (bias - (slot & PAYLOAD));
                dst[pos + k] = slot;
            }
            pos += 1 + cnt;
        }
    }

    /* Populate the second half of the SECTION object's entity slots in forward order! */
    const size_t rc = j->rev_ent_count;
    for (size_t k = 0; k < rc; ++k) {
        uint64_t slot = j->rev_ents[rc - 1 - k];
        j->sec_rev_slots[k] = REF | (bias - (slot & PAYLOAD));
    }
    return NULL;
}

/* ==========================================================================
 * DEEP STRUCTURAL VERIFIER: prove dragon slab == scalar slab semantically!
 * ========================================================================== */

static bool compare_slots(const uint64_t *a, size_t alen, uint64_t sa,
                          const uint64_t *b, size_t blen, uint64_t sb) {
    uint64_t ta = sa & ~PAYLOAD, tb = sb & ~PAYLOAD;
    if (ta != tb) return false;
    if (ta != REF && ta != INT_BOX) return sa == sb;
    size_t oa = (size_t)(sa & PAYLOAD), ob = (size_t)(sb & PAYLOAD);
    if (oa >= alen || ob >= blen) return false;
    uint64_t ha = a[oa], hb = b[ob];
    if (ha != hb) return false;
    unsigned kind = (unsigned)(ha & 255u);
    size_t cnt = (size_t)(ha >> 8);
    if (kind == 2 || kind == 3 || kind == 4 || kind == 7) {
        size_t pw = (cnt + 7) >> 3;
        return memcmp(a + oa + 1, b + ob + 1, pw * 8) == 0;
    }
    if (kind == 5 || kind == 6) return a[oa + 1] == b[ob + 1];
    for (size_t i = 1; i <= cnt; ++i) {
        if (!compare_slots(a, alen, a[oa + i], b, blen, b[ob + i])) return false;
    }
    return true;
}

static int run_verify_slabs(const char *path_a, uint64_t root_a,
                            const char *path_b, uint64_t root_b) {
    unsigned char *ma = NULL, *mb = NULL;
    size_t la = 0, lb = 0;
    if (sl_map_file(path_a, &ma, &la) || sl_map_file(path_b, &mb, &lb)) {
        perror("mmap");
        return EXIT_FAILURE;
    }
    if (la != lb || (la & 7) != 0) {
        fprintf(stderr, "FAIL: slab byte lengths differ (%zu vs %zu)\n", la, lb);
        return EXIT_FAILURE;
    }
    bool eq = compare_slots((const uint64_t *)ma, la / 8, root_a,
                            (const uint64_t *)mb, lb / 8, root_b);
    sl_unmap_file(ma, la);
    sl_unmap_file(mb, lb);
    if (!eq) {
        fprintf(stderr, "FAIL: slabs are NOT structurally equivalent!\n");
        return EXIT_FAILURE;
    }
    printf("verify-slabs: PASS (%zu words, 100%% deep semantic tree equivalence)\n", la / 8);
    return EXIT_SUCCESS;
}

/* ==========================================================================
 * MAIN DRIVER: --load-only (2-head parallel), --recover, --verify-slabs
 * ========================================================================== */

static int run_recover(const char *path, int cpu0, int cpu1) {
    unsigned char *input = NULL;
    size_t length = 0;
    if (sl_map_file(path, &input, &length)) { perror("mmap"); return EXIT_FAILURE; }

    DragonMeet meet;
    atomic_init(&meet.fwd_frontier, 0);
    atomic_init(&meet.rev_frontier, length);

    size_t half_cap = (length * 2 + 7) / 8;
    if (half_cap < 1024) half_cap = 1024;

    FwdHead fwd = {.input = input, .length = length, .capacity = half_cap, .recover_mode = true};
    RevHead rev = {.input = input, .length = length, .capacity = half_cap, .recover_mode = true,
                   .meet = &meet, .pin_cpu = cpu1};
    fwd.arena = malloc(half_cap * 8);
    rev.arena = malloc(half_cap * 8);
    if (!fwd.arena || !rev.arena) { perror("malloc"); return EXIT_FAILURE; }

    pin_this_thread(cpu0);
    pthread_t th1;
    pthread_create(&th1, NULL, rev_head_thread, &rev);

    /* Run forward head in recover mode until first lexical or grammar error */
    fwd.nwords = (length >> 6) + 1;
    sl_mark_init(&fwd.mark);
    if (fwd_refill(&fwd)) {
        fwd.sw = fwd.starts[0];
        fwd.ew = fwd.ends[0];
        if (fwd_advance(&fwd)) {
            size_t ts, te;
            bool ok = fwd_consume(&fwd, &ts, &te) && fwd_token_is(&fwd, ts, te, "ISO-10303-21") && fwd_punct(&fwd, ';') &&
                      fwd_consume(&fwd, &ts, &te) && fwd_token_is(&fwd, ts, te, "HEADER") && fwd_punct(&fwd, ';');
            if (ok) {
                fwd_open(&fwd, HEADER);
                for (;;) {
                    if (!fwd_consume(&fwd, &ts, &te)) { ok = false; break; }
                    bool last = fwd_token_is(&fwd, ts, te, "ENDSEC");
                    if (last && fwd.cur_byte == ';') { ok = fwd_punct(&fwd, ';') && fwd_close(&fwd); break; }
                    size_t saved = fwd.frame_depth;
                    fwd_open(&fwd, NAMED);
                    fwd_atom(&fwd, 2, ts, te);
                    if (!fwd_punct(&fwd, '(') || !fwd_parse_arg_tree(&fwd, saved) || !fwd_punct(&fwd, ';')) {
                        ok = false; break;
                    }
                }
            }
            if (ok && fwd_consume(&fwd, &ts, &te) && fwd_token_is(&fwd, ts, te, "DATA")) {
                if (fwd.cur_byte == '(') {
                    size_t saved = fwd.frame_depth;
                    fwd_open(&fwd, AGGREGATE);
                    ok = fwd_advance(&fwd) && fwd_parse_arg_tree(&fwd, saved) && fwd_punct(&fwd, ';');
                } else {
                    ok = fwd_punct(&fwd, ';');
                }
                while (ok && fwd.has_cur && fwd.cur_byte == '#') {
                    size_t rf = atomic_load_explicit(&meet.rev_frontier, memory_order_relaxed);
                    if (fwd.cur_pos + MEET_GUARD_BYTES >= rf) break;
                    if (!fwd_parse_one_entity(&fwd)) break;
                    if ((fwd.total_entities & 63) == 0)
                        atomic_store_explicit(&meet.fwd_frontier, fwd.safe_end, memory_order_relaxed);
                }
                atomic_store_explicit(&meet.fwd_frontier, fwd.safe_end, memory_order_release);
            }
        }
    }

    pthread_join(th1, NULL);

    /* Eat the remaining <= 64 KiB guard gap from whichever side(s) are still healthy! */
    if (!fwd.error) {
        while (fwd.has_cur && fwd.cur_byte == '#' && fwd.cur_pos < rev.earliest_ent_start) {
            if (!fwd_parse_one_entity(&fwd)) break;
        }
    }
    if (!rev.error) {
        while (rev.has_cur && rev.cur_pos > fwd.safe_end) {
            if (rev_parse_one_entity(&rev) <= 0) break;
        }
    }
    /* Rewind any reverse entities that overlapped fwd.safe_end */
    while (rev.rev_ent_count > 0 && rev.earliest_ent_start < fwd.safe_end) {
        --rev.rev_ent_count;
        if (rev.undo_count > 0) {
            --rev.undo_count;
            RevUndoEntry u = rev.undo[rev.undo_count & (REV_UNDO_RING - 1)];
            rev.dst_off = u.dst_off_before;
            rev.objects = u.objects_before;
            rev.earliest_ent_start = rev.undo_count > 0
                ? rev.undo[(rev.undo_count - 1) & (REV_UNDO_RING - 1)].ent_start
                : length;
        } else break;
    }

    size_t dmg_lo = fwd.safe_end;
    size_t dmg_hi = rev.earliest_ent_start;
    printf("file=%s\ninput_bytes=%zu\n", path, length);
    printf("forward_recovered_entities=%zu\nforward_safe_end=%zu\nforward_stop=%s (at byte %zu)\n",
           fwd.total_entities, fwd.safe_end, fwd.error ? fwd.error : "met-reverse", fwd.error_pos);
    printf("backward_recovered_entities=%zu\nbackward_safe_start=%zu\nbackward_stop=%s (at byte %zu)\n",
           rev.rev_ent_count, rev.earliest_ent_start, rev.error ? rev.error : "met-forward", rev.error_pos);
    printf("total_recovered_entities=%zu\ndamaged_span=[%zu, %zu) (%zu bytes)\n",
           fwd.total_entities + rev.rev_ent_count, dmg_lo, dmg_hi,
           dmg_hi > dmg_lo ? dmg_hi - dmg_lo : 0);

    free(fwd.arena); free(fwd.sec_entities);
    free(rev.arena); free(rev.rev_entities);
    sl_unmap_file(input, length);
    return EXIT_SUCCESS;
}

int main(int argc, char **argv) {
    if (!setlocale(LC_NUMERIC, "C")) { perror("setlocale"); return EXIT_FAILURE; }

    if (argc == 6 && strcmp(argv[1], "--verify-slabs") == 0) {
        return run_verify_slabs(argv[2], strtoull(argv[3], NULL, 10),
                                argv[4], strtoull(argv[5], NULL, 10));
    }

    int cpu0 = getenv("SL_CPU0") ? atoi(getenv("SL_CPU0")) : -1;
    int cpu1 = getenv("SL_CPU1") ? atoi(getenv("SL_CPU1")) : -1;

    if (argc == 3 && strcmp(argv[1], "--recover") == 0) {
        return run_recover(argv[2], cpu0, cpu1);
    }
    if ((argc != 3 && argc != 5) || strcmp(argv[1], "--load-only") ||
        (argc == 5 && strcmp(argv[3], "--dump"))) {
        fprintf(stderr,
                "usage:\n"
                "  %s --load-only INPUT [--dump SLAB]\n"
                "  %s --recover INPUT\n"
                "  %s --verify-slabs SLAB_A ROOT_A SLAB_B ROOT_B\n",
                argv[0], argv[0], argv[0]);
        return EXIT_FAILURE;
    }

    unsigned char *input = NULL;
    size_t length = 0;
    pin_this_thread(cpu0);

    gate(1);
    uint64_t t0 = now_ns();
    if (sl_map_file(argv[2], &input, &length)) { perror("mmap"); return EXIT_FAILURE; }
    uint64_t t_map = now_ns();
    if (length > (WORD_LIMIT * 8 - 7) / 3) { fprintf(stderr, "input too large\n"); return EXIT_FAILURE; }

    DragonMeet meet;
    atomic_init(&meet.fwd_frontier, 0);
    atomic_init(&meet.rev_frontier, length);

    /* Demand-paged virtual capacity per head (~2x input bytes each = 0 growths,
     * only touched pages ~320 MiB each enter physical RSS). */
    size_t half_cap = (length * 2 + 7) / 8;
    if (half_cap < 1024) half_cap = 1024;

    FwdHead fwd = {.input = input, .length = length, .capacity = half_cap};
    RevHead rev = {.input = input, .length = length, .capacity = half_cap,
                   .meet = &meet, .pin_cpu = cpu1};
    fwd.arena = malloc(half_cap * 8);
    rev.arena = malloc(half_cap * 8);
    if (!fwd.arena || !rev.arena) { perror("malloc"); return EXIT_FAILURE; }

    bool use_two_heads = (length >= 262144);
    pthread_t th1;
    if (use_two_heads) {
        if (pthread_create(&th1, NULL, rev_head_thread, &rev) != 0) {
            perror("pthread_create");
            return EXIT_FAILURE;
        }
    }

    /* Head 0: ISO-10303-21; HEADER; ... ENDSEC; DATA ... */
    fwd.nwords = (length >> 6) + 1;
    sl_mark_init(&fwd.mark);
    fwd_refill(&fwd);
    fwd.sw = fwd.starts[0];
    fwd.ew = fwd.ends[0];
    fwd_advance(&fwd);

    size_t ts, te;
    fwd_consume(&fwd, &ts, &te);
    if (!fwd_token_is(&fwd, ts, te, "ISO-10303-21")) fwd_fail(&fwd, "expected ISO-10303-21");
    fwd_punct(&fwd, ';');
    fwd_consume(&fwd, &ts, &te);
    if (!fwd_token_is(&fwd, ts, te, "HEADER")) fwd_fail(&fwd, "expected HEADER");
    fwd_punct(&fwd, ';');

    /* HEADER aggregate */
    fwd_open(&fwd, HEADER);
    for (;;) {
        fwd_consume(&fwd, &ts, &te);
        bool last = fwd_token_is(&fwd, ts, te, "ENDSEC");
        if (last && fwd.cur_byte == ';') {
            fwd_punct(&fwd, ';');
            fwd_close(&fwd);
            break;
        }
        size_t saved = fwd.frame_depth;
        fwd_open(&fwd, NAMED);
        fwd_atom(&fwd, 2, ts, te);
        fwd_punct(&fwd, '(');
        fwd_parse_arg_tree(&fwd, saved);
        fwd_punct(&fwd, ';');
    }
    fwd.exch_slots[fwd.exch_slot_count++] = fwd.arena[fwd.capacity - fwd.depth--];

    /* DATA sections: eat forward until approaching rev_frontier! */
    bool merged_with_rev = false;
    for (;;) {
        fwd_consume(&fwd, &ts, &te);
        bool data = fwd_token_is(&fwd, ts, te, "DATA");
        bool last = fwd_token_is(&fwd, ts, te, "END-ISO-10303-21");
        if (!data && !last) fwd_fail(&fwd, "unsupported exchange section");
        if (last) {
            fwd_punct(&fwd, ';');
            break;
        }
        if (fwd.cur_byte == '(') {
            size_t saved = fwd.frame_depth;
            fwd_open(&fwd, AGGREGATE);
            fwd_advance(&fwd);
            fwd_parse_arg_tree(&fwd, saved);
            fwd_punct(&fwd, ';');
            fwd.active_sec_params = fwd.arena[fwd.capacity - fwd.depth--];
        } else {
            fwd_punct(&fwd, ';');
            fwd.active_sec_params = MISSING;
        }
        fwd.sec_ent_count = 0;

        size_t cached_rev = use_two_heads
            ? atomic_load_explicit(&meet.rev_frontier, memory_order_relaxed)
            : length + MEET_GUARD_BYTES + 1;
        size_t batch = 0;
        while (fwd.cur_byte == '#') {
            if (use_two_heads) {
                if ((batch & 63) == 0) {
                    atomic_store_explicit(&meet.fwd_frontier, fwd.cur_pos, memory_order_relaxed);
                    cached_rev = atomic_load_explicit(&meet.rev_frontier, memory_order_relaxed);
                }
                if (fwd.cur_pos + MEET_GUARD_BYTES >= cached_rev) break;
            }
            fwd_parse_one_entity(&fwd);
            ++batch;
        }
        atomic_store_explicit(&meet.fwd_frontier, fwd.cur_pos, memory_order_release);

        if (use_two_heads && fwd.cur_byte == '#') {
            /* Join Head 1 and stitch the tiny remaining gap [fwd.cur_pos, rev.earliest_ent_start)! */
            pthread_join(th1, NULL);
            use_two_heads = false;

            /* Rewind any reverse entities that overlapped fwd.cur_pos (only if a >64KB entity straddled). */
            while (rev.rev_ent_count > 0 && rev.earliest_ent_start < fwd.cur_pos) {
                --rev.rev_ent_count;
                --rev.undo_count;
                RevUndoEntry u = rev.undo[rev.undo_count & (REV_UNDO_RING - 1)];
                rev.dst_off = u.dst_off_before;
                rev.objects = u.objects_before;
                rev.earliest_ent_start = rev.undo_count > 0
                    ? rev.undo[(rev.undo_count - 1) & (REV_UNDO_RING - 1)].ent_start
                    : length;
            }

            /* Stitch gap cleanly until exact byte rev.earliest_ent_start! */
            while (fwd.cur_byte == '#' && fwd.cur_pos < rev.earliest_ent_start)
                fwd_parse_one_entity(&fwd);

            if (rev.rev_ent_count > 0 && fwd.cur_pos != rev.earliest_ent_start) {
                fprintf(stderr, "dragon stitch mismatch: fwd=%zu rev=%zu\n",
                        fwd.cur_pos, rev.earliest_ent_start);
                return EXIT_FAILURE;
            }
            merged_with_rev = true;
            break;
        }

        /* Finished an entire DATA section on Head 0 (either multi-section or tiny file) */
        if (use_two_heads && rev.hit_data_start && fwd.cur_pos == rev.earliest_ent_start) {
            pthread_join(th1, NULL);
            use_two_heads = false;
            merged_with_rev = true;
            break;
        }
        fwd_consume(&fwd, &ts, &te);
        if (!fwd_token_is(&fwd, ts, te, "ENDSEC")) fwd_fail(&fwd, "expected ENDSEC");
        fwd_punct(&fwd, ';');
        uint64_t sec_ref;
        size_t n = 1 + fwd.sec_ent_count;
        uint64_t *p = fwd_obj(&fwd, 10, n, n + 1, &sec_ref);
        p[1] = fwd.active_sec_params;
        memcpy(p + 2, fwd.sec_entities, fwd.sec_ent_count * 8);
        fwd.exch_slots[fwd.exch_slot_count++] = sec_ref;
    }

    if (use_two_heads) {
        pthread_join(th1, NULL);
        use_two_heads = false;
    }

    uint64_t t_build = now_ns();

    /* PARALLEL FINALIZE into ONE unified standard 0-based slab exact[0 .. total_words)! */
    size_t fwd_words = fwd.frontier;
    size_t rev_words = merged_with_rev ? rev.dst_off : 0;
    size_t rev_ents  = merged_with_rev ? rev.rev_ent_count : 0;
    size_t sec_words = merged_with_rev ? (2 + fwd.sec_ent_count + rev_ents) : 0;
    size_t exch_cnt  = fwd.exch_slot_count + (merged_with_rev ? 1 : 0);
    size_t exch_words = 1 + exch_cnt;
    size_t total_words = fwd_words + rev_words + sec_words + exch_words;
    size_t total_objects = fwd.objects + (merged_with_rev ? rev.objects + 2 : 1);
    size_t total_entities = fwd.total_entities + rev_ents;

    uint64_t *exact = malloc(total_words * 8);
    if (!exact) { perror("exact malloc"); return EXIT_FAILURE; }

    size_t sec_off  = fwd_words + rev_words;
    size_t exch_off = sec_off + sec_words;

    pthread_t th_fin;
    RevRelocJob job;
    if (merged_with_rev && rev_words > 0) {
        job = (RevRelocJob){
            .rev_src = rev.arena + rev.capacity - rev_words,
            .rev_words = rev_words,
            .exact_rev_dst = exact + fwd_words,
            .bias = fwd_words + rev_words,
            .rev_ents = rev.rev_entities,
            .rev_ent_count = rev_ents,
            .sec_rev_slots = exact + sec_off + 2 + fwd.sec_ent_count,
            .pin_cpu = cpu1,
        };
        pthread_create(&th_fin, NULL, rev_reloc_thread, &job);
    }

    /* Thread 0 copies forward slab + writes forward half of SECTION + EXCHANGE! */
    memcpy(exact, fwd.arena, fwd_words * 8);
    if (merged_with_rev) {
        size_t sn = 1 + fwd.sec_ent_count + rev_ents;
        exact[sec_off] = ((uint64_t)sn << 8) | 10;
        exact[sec_off + 1] = fwd.active_sec_params;
        memcpy(exact + sec_off + 2, fwd.sec_entities, fwd.sec_ent_count * 8);
        fwd.exch_slots[fwd.exch_slot_count++] = REF | sec_off;
    }
    exact[exch_off] = ((uint64_t)exch_cnt << 8) | 9;
    for (size_t i = 0; i < exch_cnt; ++i) exact[exch_off + 1 + i] = fwd.exch_slots[i];
    uint64_t root = REF | exch_off;

    if (merged_with_rev && rev_words > 0) pthread_join(th_fin, NULL);

    free(fwd.arena); free(fwd.sec_entities);
    free(rev.arena); free(rev.rev_entities);

    uint64_t t_stop = now_ns();
    gate(0);

    struct rusage usage;
    if (getrusage(RUSAGE_SELF, &usage)) { perror("getrusage"); return EXIT_FAILURE; }

    FILE *dump = NULL;
    if (argc == 5) { dump = fopen(argv[4], "wbx"); if (!dump) { perror("dump"); return EXIT_FAILURE; } }
    uint64_t t_td0 = now_ns();
    if (dump && fwrite(exact, 8, total_words, dump) != total_words) { perror("dump"); return EXIT_FAILURE; }
    free(exact);
    uint64_t t_td1 = now_ns();
    if (dump && fclose(dump)) { perror("dump"); return EXIT_FAILURE; }

    printf("kernel=C-producer-dragon; heads=2; mode=l1-16k-meet\n");
    printf("load_start_ns=%" PRIu64 "\nload_stop_ns=%" PRIu64 "\n", t0, t_stop);
    printf("load_seconds=%.9f\nmmap_seconds=%.9f\nbuild_seconds=%.9f\nfinalize_seconds=%.9f\nteardown_seconds=%.9f\n",
           (t_stop - t0) / 1e9, (t_map - t0) / 1e9, (t_build - t_map) / 1e9,
           (t_stop - t_build) / 1e9, (t_td1 - t_td0) / 1e9);
    printf("input_bytes=%zu\nentities=%zu\nfwd_entities=%zu\nrev_entities=%zu\n",
           length, total_entities, fwd.total_entities, rev_ents);
    printf("slab_words=%zu\nslab_bytes=%zu\nroot_slot=%" PRIu64 "\nobjects=%zu\n",
           total_words, total_words * 8, root, total_objects);
    printf("direct_flat_aggs=%zu\ndirect_flat_slots=%zu\npeak_rss_kib=%ld\n",
           rev.direct_flat_aggs, rev.direct_flat_slots, usage.ru_maxrss);
    sl_unmap_file(input, length);
    return EXIT_SUCCESS;
}
