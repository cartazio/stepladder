#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include "sl_presyntax.h"

#include <locale.h>
#include <pthread.h>
#include <sched.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>

#include "fast-decimal.h"
#include "mark-rev-avx2.h"

/* Library-internal constants matching Stepladder.Syntax.Slot */
#define SL_CHUNK_BLOCKS  256
#define SL_RING_BLOCKS   (SL_CHUNK_BLOCKS * 2)
#define SL_RING_MASK     (SL_RING_BLOCKS - 1)

#define WORD_LIMIT       UINT64_C(0x1000000000000)
#define COUNT_LIMIT      UINT64_C(0x00ffffffffffffff)
#define PAYLOAD          UINT64_C(0x0000ffffffffffff)
#define REF              UINT64_C(0x7ff9000000000000)
#define SMALL_INT        UINT64_C(0x7ffa000000000000)
#define MISSING          UINT64_C(0x7ffb000000000000)
#define DERIVED          UINT64_C(0x7ffc000000000000)
#define INT_BOX          UINT64_C(0x7ffd000000000000)

#define MEET_GUARD_BYTES 65536
#define REV_UNDO_RING    256

_Static_assert(sizeof(double) == 8 && sizeof(uintptr_t) == 8, "64-bit host required");

static uint64_t now_ns(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t) != 0) return 0;
    return (uint64_t)t.tv_sec * UINT64_C(1000000000) + (uint64_t)t.tv_nsec;
}

/* Process-local C locale for rare strtod_l fallback (never mutates global setlocale). */
static pthread_once_t c_locale_once = PTHREAD_ONCE_INIT;
static locale_t c_locale_handle = (locale_t)0;

static void init_c_locale(void) {
    c_locale_handle = newlocale(LC_NUMERIC_MASK, "C", (locale_t)0);
}

static locale_t get_c_locale(void) {
    pthread_once(&c_locale_once, init_c_locale);
    return c_locale_handle;
}

static void pin_this_thread(int cpu) {
    if (cpu < 0) return;
    cpu_set_t set;
    CPU_ZERO(&set);
    CPU_SET(cpu, &set);
    (void)pthread_setaffinity_np(pthread_self(), sizeof(set), &set);
}

static inline void set_err(SlError *err, SlErrorKind kind, size_t pos, const char *msg) {
    if (err && err->kind == SL_OK) {
        err->kind = kind;
        err->byte_offset = pos;
        err->message = msg;
    }
}

/* Shared dynamic frontiers on separate cache lines */
typedef struct {
    _Alignas(64) _Atomic size_t fwd_frontier;
    _Alignas(64) _Atomic size_t rev_frontier;
} DragonMeet;

/* SSSE3 4/8-digit decimal group helper */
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
    uint64_t limit, bool any_interior_break, uint64_t *out, SlError *err)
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
            if (__builtin_expect(d > 9, 0)) {
                set_err(err, SL_ERR_NUMERIC, start + i, "invalid decimal integer");
                return false;
            }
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
        if (c < '0' || c > '9') {
            set_err(err, SL_ERR_NUMERIC, p, "invalid decimal integer");
            return false;
        }
        unsigned digit = c - '0';
        if (value > limit / 10 || (value == limit / 10 && digit > limit % 10)) {
            set_err(err, SL_ERR_NUMERIC, start, "decimal integer overflow");
            return false;
        }
        value = value * 10 + digit;
        any = true;
    }
    if (!any) {
        set_err(err, SL_ERR_NUMERIC, start, "empty decimal integer");
        return false;
    }
    *out = value;
    return true;
}

static inline bool parse_real_checked(
    const unsigned char *in, size_t total_len, size_t start, size_t end,
    bool any_interior_break, uint64_t *bits_out, SlError *err)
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
            allocated = malloc(n + 1);
            dst = allocated;
            if (!dst) {
                set_err(err, SL_ERR_ALLOC, start, "numeric temporary allocation failed");
                return false;
            }
        }
        n = 0;
        for (size_t p = start; p < end; ++p)
            if (!sl_mark_line_break(in[p])) dst[n++] = (char)in[p];
        dst[n] = 0;
        text = dst;
    }
    double value;
    if (!sl_fast_double(text, n, &value)) {
        char *tail = NULL;
        locale_t cloc = get_c_locale();
        value = cloc ? strtod_l(text, &tail, cloc) : strtod(text, &tail);
        if (tail != text + n) {
            free(allocated);
            set_err(err, SL_ERR_NUMERIC, start, "invalid real token");
            return false;
        }
    }
    uint64_t bits;
    memcpy(&bits, &value, 8);
    free(allocated);
    if ((bits & UINT64_C(0x7fffffffffffffff)) > UINT64_C(0x7ff0000000000000)) {
        set_err(err, SL_ERR_NUMERIC, start, "NaN is not a numeric slot");
        return false;
    }
    *bits_out = bits;
    return true;
}

static inline bool is_name_start(unsigned char c) {
    return c == '!' || c == '_' || (c >= 'A' && c <= 'Z');
}

/* ==========================================================================
 * HEAD 0: FORWARD ENGINE (exit-free)
 * ========================================================================== */

typedef enum { AGGREGATE, TYPED, NAMED, COMPLEX, HEADER, EXCHANGE,
               SECTION, ASSIGNMENT } Tag;

typedef struct {
    const unsigned char *input;
    size_t length;
    uint64_t *arena;
    size_t capacity, frontier, depth, frame_depth, objects;

    uint64_t *sec_entities;
    uint64_t *sec_ent_starts; /* optional: allocated iff record_starts */
    size_t sec_ent_count, sec_ent_cap;
    bool record_starts;

    uint64_t *all_ent_starts; /* optional flat starts across multi-section files */
    size_t all_ent_starts_count, all_ent_starts_cap;

    uint64_t exch_slots[64];
    size_t exch_slot_count;
    uint64_t active_sec_params;

    size_t nwords, filled, sb, eb;
    uint64_t sw, ew;
    size_t cur_pos;
    unsigned char cur_byte;
    bool has_cur;
    bool step_down_on_err;
    SlError err;
    size_t safe_end;
    size_t total_entities;

    SlMarkState mark;
    uint64_t starts[SL_RING_BLOCKS];
    uint64_t ends[SL_RING_BLOCKS];
    uint64_t dots[SL_RING_BLOCKS];
} FwdHead;

static void fwd_free(FwdHead *s) {
    free(s->arena);
    free(s->sec_entities);
    free(s->sec_ent_starts);
    free(s->all_ent_starts);
    s->arena = NULL;
    s->sec_entities = NULL;
    s->sec_ent_starts = NULL;
    s->all_ent_starts = NULL;
}

static inline bool fwd_fail(FwdHead *s, SlErrorKind kind, const char *msg) {
    set_err(&s->err, kind, s->cur_pos, msg);
    return false;
}

SL_MARK_TARGET static bool fwd_refill(FwdHead *s) {
    if (s->filled >= s->nwords) return false;
    size_t base = s->filled;
    size_t cnt = s->nwords - base < SL_CHUNK_BLOCKS ? s->nwords - base : SL_CHUNK_BLOCKS;
    size_t off = base & SL_RING_MASK;
    SlMarkState saved = s->mark;
    if (!sl_mark_blocks(&s->mark, s->input, s->length, base, cnt,
                        s->starts + off, s->ends + off, s->dots + off)) {
        if (!s->step_down_on_err) {
            set_err(&s->err, SL_ERR_LEXICAL, s->mark.error_pos, s->mark.error);
            return false;
        }
        /* Recovery mode: refine down to single 64B block precision */
        s->mark = saved;
        size_t ok_cnt = 0;
        for (size_t k = 0; k < cnt; ++k) {
            SlMarkState bsave = s->mark;
            size_t slot = (base + k) & SL_RING_MASK;
            if (!sl_mark_blocks(&s->mark, s->input, s->length, base + k, 1,
                                &s->starts[slot], &s->ends[slot], &s->dots[slot])) {
                set_err(&s->err, SL_ERR_LEXICAL, s->mark.error_pos, s->mark.error);
                s->mark = bsave;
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
            set_err(&s->err, SL_ERR_LEXICAL, s->mark.error_pos, s->mark.error);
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
                return s->err.kind == SL_OK;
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
    if (!s->has_cur) return fwd_fail(s, SL_ERR_SYNTAX, "unexpected end of input");
    if (sl_mark_punct(s->cur_byte)) return fwd_fail(s, SL_ERR_SYNTAX, "expected token");
    *out_start = s->cur_pos;

    uint64_t w = s->ew;
    while (!w) {
        if (++s->eb >= s->filled) {
            if (!fwd_refill(s)) {
                if (s->err.kind == SL_OK) set_err(&s->err, SL_ERR_SYNTAX, s->cur_pos, "missing token end");
                return false;
            }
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
    if (!s->has_cur || s->cur_byte != c) return fwd_fail(s, SL_ERR_SYNTAX, "unexpected punctuation");
    return fwd_advance(s);
}

static inline bool fwd_token_is(const FwdHead *s, size_t start, size_t end, const char *name) {
    size_t n = strlen(name);
    return end - start == n && memcmp(s->input + start, name, n) == 0;
}

static inline bool fwd_ensure(FwdHead *s, size_t words) {
    if (words >= WORD_LIMIT || s->depth >= WORD_LIMIT - words ||
        s->frontier >= WORD_LIMIT - words - s->depth)
        return fwd_fail(s, SL_ERR_LIMIT, "arena size overflow");
    size_t needed = s->frontier + s->depth + words;
    if (__builtin_expect(needed <= s->capacity, 1)) return true;
    size_t cap = s->capacity;
    while (cap < needed) {
        if (cap >= WORD_LIMIT / 2) return fwd_fail(s, SL_ERR_LIMIT, "arena capacity overflow");
        cap *= 2;
    }
    uint64_t *p = malloc(cap * 8);
    if (!p) return fwd_fail(s, SL_ERR_ALLOC, "arena allocation failed");
    memcpy(p, s->arena, s->frontier * 8);
    memcpy(p + cap - s->depth, s->arena + s->capacity - s->depth, s->depth * 8);
    free(s->arena);
    s->arena = p;
    s->capacity = cap;
    return true;
}

static inline bool fwd_push(FwdHead *s, uint64_t v) {
    if (!fwd_ensure(s, 1)) return false;
    s->arena[s->capacity - ++s->depth] = v;
    return true;
}

static inline uint64_t *fwd_obj(FwdHead *s, unsigned kind, size_t count, size_t words, uint64_t *ref) {
    if (count > COUNT_LIMIT || words >= WORD_LIMIT - s->frontier) {
        fwd_fail(s, SL_ERR_LIMIT, "object size overflow");
        return NULL;
    }
    if (!fwd_ensure(s, words)) return NULL;
    uint64_t *p = s->arena + s->frontier;
    *ref = REF | s->frontier;
    s->frontier += words;
    ++s->objects;
    p[0] = ((uint64_t)count << 8) | kind;
    return p;
}

static inline bool fwd_atom(FwdHead *s, unsigned kind, size_t start, size_t end) {
    size_t bytes = end - start, words = 1 + (bytes + 7) / 8;
    uint64_t ref;
    uint64_t *p = fwd_obj(s, kind, bytes, words, &ref);
    if (!p) return false;
    if (words > 1) p[words - 1] = 0;
    memcpy(p + 1, s->input + start, bytes);
    return fwd_push(s, ref);
}

static inline bool fwd_box(FwdHead *s, unsigned kind, uint64_t payload) {
    uint64_t ref;
    uint64_t *p = fwd_obj(s, kind, 1, 2, &ref);
    if (!p) return false;
    p[1] = payload;
    return fwd_push(s, kind == 5 ? (INT_BOX | (ref & PAYLOAD)) : ref);
}

static inline bool fwd_open(FwdHead *s, Tag tag) {
    if (!fwd_ensure(s, 2)) return false;
    s->depth += 2;
    size_t at = s->capacity - s->depth;
    s->arena[at] = s->frame_depth;
    s->arena[at + 1] = tag;
    s->frame_depth = s->depth;
    return true;
}

static inline bool fwd_close(FwdHead *s) {
    if (!s->frame_depth) return fwd_fail(s, SL_ERR_SYNTAX, "empty frame stack");
    size_t depth = s->frame_depth, prev = s->arena[s->capacity - depth];
    size_t n = s->depth - depth;
    Tag tag = (Tag)s->arena[s->capacity - depth + 1];
    if (tag == TYPED && n != 2) return fwd_fail(s, SL_ERR_SYNTAX, "typed value needs one argument");
    static const unsigned kinds[] = {0, 1, 1, 8, 0, 9, 10, 11};
    uint64_t ref;
    uint64_t *p = fwd_obj(s, kinds[tag], n, n + 1, &ref);
    if (!p) return false;
    size_t first = s->capacity - depth - 1;
    for (size_t i = 0; i < n; ++i) p[i + 1] = s->arena[first - i];
    s->depth = depth - 2;
    s->frame_depth = prev;
    return fwd_push(s, ref);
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
    if (c == '$') return fwd_push(s, MISSING);
    if (c == '*') return fwd_push(s, DERIVED);
    if (c == '#') {
        uint64_t id;
        if (!parse_uint_checked(s->input, start + 1, end, UINT64_MAX,
                                s->mark.any_interior_break, &id, &s->err))
            return false;
        if (!id) return fwd_fail(s, SL_ERR_NUMERIC, "zero STEP reference");
        return fwd_box(s, 6, id);
    }
    if (c == '\'') return fwd_atom(s, 3, start, end);
    if (c == '"')  return fwd_atom(s, 7, start, end);
    if (c == '.' && end - start >= 3 && s->input[end - 1] == '.')
        return fwd_atom(s, 4, start, end);
    if (fwd_has_dot(s, start, end)) {
        uint64_t bits;
        if (!parse_real_checked(s->input, s->length, start, end,
                                s->mark.any_interior_break, &bits, &s->err))
            return false;
        return fwd_push(s, bits);
    }
    bool neg = c == '-';
    if (neg || c == '+') ++start;
    uint64_t limit = neg ? UINT64_C(0x8000000000000000) : INT64_MAX;
    uint64_t mag;
    if (!parse_uint_checked(s->input, start, end, limit,
                            s->mark.any_interior_break, &mag, &s->err))
        return false;
    uint64_t bits = neg ? UINT64_C(0) - mag : mag;
    if (mag <= (neg ? UINT64_C(140737488355328) : UINT64_C(140737488355327)))
        return fwd_push(s, SMALL_INT | (bits & PAYLOAD));
    return fwd_box(s, 5, bits);
}

SL_MARK_TARGET static inline bool fwd_named(FwdHead *s, Tag tag) {
    size_t start, end;
    if (!fwd_consume(s, &start, &end)) return false;
    if (!fwd_open(s, tag)) return false;
    if (!fwd_atom(s, 2, start, end)) return false;
    return fwd_punct(s, '(');
}

SL_MARK_TARGET static bool fwd_parse_arg_tree(FwdHead *s, size_t target_frame_depth) {
    if (s->cur_byte == ')') goto close_top;
    for (;;) {
        unsigned char c = s->cur_byte;
        if (c == '(') {
            if (!fwd_open(s, AGGREGATE)) return false;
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

static inline bool fwd_record_entity(FwdHead *s, uint64_t ref, size_t ent_start) {
    if (s->sec_ent_count == s->sec_ent_cap) {
        size_t ncap = s->sec_ent_cap ? s->sec_ent_cap * 2 : 65536;
        uint64_t *p = realloc(s->sec_entities, ncap * sizeof(uint64_t));
        if (!p) return fwd_fail(s, SL_ERR_ALLOC, "entity list allocation failed");
        s->sec_entities = p;
        if (s->record_starts) {
            uint64_t *sp = realloc(s->sec_ent_starts, ncap * sizeof(uint64_t));
            if (!sp) return fwd_fail(s, SL_ERR_ALLOC, "entity start list allocation failed");
            s->sec_ent_starts = sp;
        }
        s->sec_ent_cap = ncap;
    }
    s->sec_entities[s->sec_ent_count] = ref;
    if (s->record_starts) s->sec_ent_starts[s->sec_ent_count] = (uint64_t)ent_start;
    ++s->sec_ent_count;
    return true;
}

SL_MARK_TARGET static bool fwd_parse_one_entity(FwdHead *s) {
    size_t ent_start = s->cur_pos;
    if (!fwd_open(s, ASSIGNMENT)) return false;
    if (!fwd_scalar(s)) return false;
    if (!fwd_punct(s, '=')) return false;
    if (s->cur_byte == '(') {
        if (!fwd_advance(s)) return false;
        if (!fwd_open(s, COMPLEX)) return false;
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
    uint64_t assign_ref = s->arena[s->capacity - s->depth--];
    if (!fwd_record_entity(s, assign_ref, ent_start)) return false;
    ++s->total_entities;
    s->safe_end = semi_pos + 1;
    return true;
}

/* ==========================================================================
 * HEAD 1: BACKWARD ENGINE (exit-free)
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
    size_t capacity, dst_off, stk_top, objects;

    uint64_t *rev_entities;
    uint64_t *rev_ent_starts; /* optional: allocated iff record_starts */
    size_t rev_ent_count, rev_ent_cap;
    bool record_starts;

    RevUndoEntry undo[REV_UNDO_RING];
    size_t undo_count;
    size_t earliest_ent_start;
    bool hit_data_start;

    size_t nblocks, low_filled, hb, sb;
    uint64_t hw, sw;
    size_t cur_pos;
    unsigned char cur_byte;
    bool has_cur;
    bool step_down_on_err;
    SlError err;

    SlRevMarkState mark;
    uint64_t rheads[SL_RING_BLOCKS];
    uint64_t rstarts[SL_RING_BLOCKS];
    uint64_t dots[SL_RING_BLOCKS];

    DragonMeet *meet;
    int pin_cpu;
} RevHead;

static void rev_free(RevHead *s) {
    free(s->arena);
    free(s->rev_entities);
    free(s->rev_ent_starts);
    s->arena = NULL;
    s->rev_entities = NULL;
    s->rev_ent_starts = NULL;
}

static inline bool rev_fail(RevHead *s, SlErrorKind kind, const char *msg) {
    set_err(&s->err, kind, s->cur_pos, msg);
    return false;
}

SL_MARK_TARGET static bool rev_refill(RevHead *s) {
    if (s->low_filled == 0) return false;
    size_t cnt = s->low_filled < SL_CHUNK_BLOCKS ? s->low_filled : SL_CHUNK_BLOCKS;
    size_t first = s->low_filled - cnt;
    size_t off = first & SL_RING_MASK;
    SlRevMarkState saved = s->mark;
    bool ok;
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
    if (!s->step_down_on_err) {
        set_err(&s->err, SL_ERR_LEXICAL, s->mark.error_pos, s->mark.error);
        return false;
    }
    s->mark = saved;
    size_t ok_blocks = 0;
    for (size_t k = 0; k < cnt; ++k) {
        size_t b = s->low_filled - 1 - k;
        size_t slot = b & SL_RING_MASK;
        SlRevMarkState bsave = s->mark;
        if (!sl_mark_blocks_rev(&s->mark, s->input, s->length, b, 1,
                                &s->rheads[slot], &s->rstarts[slot], &s->dots[slot])) {
            set_err(&s->err, SL_ERR_LEXICAL, s->mark.error_pos, s->mark.error);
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
    if (!s->has_cur) return rev_fail(s, SL_ERR_SYNTAX, "unexpected start of input");
    if (sl_mark_punct(s->cur_byte)) return rev_fail(s, SL_ERR_SYNTAX, "expected token");
    size_t end = s->cur_pos + 1;

    uint64_t w = s->sw;
    while (!w) {
        if (s->sb == 0) return rev_fail(s, SL_ERR_SYNTAX, "missing token start");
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
    if (!s->has_cur || s->cur_byte != c) return rev_fail(s, SL_ERR_SYNTAX, "unexpected punctuation");
    return rev_advance(s);
}

static inline bool rev_token_is(const RevHead *s, size_t start, size_t end, const char *name) {
    size_t n = strlen(name);
    return end - start == n && memcmp(s->input + start, name, n) == 0;
}

static inline bool rev_ensure(RevHead *s, size_t words) {
    if (words >= WORD_LIMIT || s->stk_top >= WORD_LIMIT - words ||
        s->dst_off >= WORD_LIMIT - words - s->stk_top)
        return rev_fail(s, SL_ERR_LIMIT, "arena size overflow");
    size_t needed = s->stk_top + s->dst_off + words;
    if (__builtin_expect(needed <= s->capacity, 1)) return true;
    size_t cap = s->capacity;
    while (cap < needed) {
        if (cap >= WORD_LIMIT / 2) return rev_fail(s, SL_ERR_LIMIT, "arena capacity overflow");
        cap *= 2;
    }
    uint64_t *p = malloc(cap * 8);
    if (!p) return rev_fail(s, SL_ERR_ALLOC, "arena allocation failed");
    memcpy(p, s->arena, s->stk_top * 8);
    memcpy(p + cap - s->dst_off, s->arena + s->capacity - s->dst_off, s->dst_off * 8);
    free(s->arena);
    s->arena = p;
    s->capacity = cap;
    return true;
}

static inline bool rev_stk_push(RevHead *s, uint64_t v) {
    if (!rev_ensure(s, 1)) return false;
    s->arena[s->stk_top++] = v;
    return true;
}

static inline uint64_t *rev_alloc_obj(RevHead *s, unsigned kind, size_t count, size_t words, uint64_t *ref) {
    if (count > COUNT_LIMIT || words >= WORD_LIMIT - s->dst_off) {
        rev_fail(s, SL_ERR_LIMIT, "object size overflow");
        return NULL;
    }
    if (!rev_ensure(s, words)) return NULL;
    s->dst_off += words;
    ++s->objects;
    uint64_t *p = s->arena + s->capacity - s->dst_off;
    p[0] = ((uint64_t)count << 8) | kind;
    *ref = REF | s->dst_off;
    return p;
}

static inline bool rev_emit_atom(RevHead *s, unsigned kind, size_t start, size_t end, uint64_t *ref) {
    size_t bytes = end - start, words = 1 + (bytes + 7) / 8;
    uint64_t *p = rev_alloc_obj(s, kind, bytes, words, ref);
    if (!p) return false;
    if (words > 1) p[words - 1] = 0;
    memcpy(p + 1, s->input + start, bytes);
    return true;
}

static inline bool rev_emit_box(RevHead *s, unsigned kind, uint64_t payload, uint64_t *ref_out) {
    uint64_t ref;
    uint64_t *p = rev_alloc_obj(s, kind, 1, 2, &ref);
    if (!p) return false;
    p[1] = payload;
    *ref_out = kind == 5 ? (INT_BOX | (ref & PAYLOAD)) : ref;
    return true;
}

static inline bool rev_emit_from_stk(RevHead *s, unsigned kind, size_t stk_base, uint64_t *ref) {
    size_t n = s->stk_top - stk_base;
    uint64_t *p = rev_alloc_obj(s, kind, n, n + 1, ref);
    if (!p) return false;
    uint64_t *src = s->arena + stk_base;
    for (size_t i = 0; i < n; ++i) p[1 + i] = src[n - 1 - i];
    s->stk_top = stk_base;
    return true;
}

static inline bool rev_emit_named_from_stk(RevHead *s, uint64_t name_ref, size_t stk_base, uint64_t *ref) {
    size_t n = s->stk_top - stk_base;
    uint64_t *p = rev_alloc_obj(s, 1, n + 1, n + 2, ref);
    if (!p) return false;
    p[1] = name_ref;
    uint64_t *src = s->arena + stk_base;
    for (size_t i = 0; i < n; ++i) p[2 + i] = src[n - 1 - i];
    s->stk_top = stk_base;
    return true;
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
        if (!parse_uint_checked(s->input, start + 1, end, UINT64_MAX,
                                s->mark.any_interior_break, &id, &s->err))
            return false;
        if (!id) return rev_fail(s, SL_ERR_NUMERIC, "zero STEP reference");
        return rev_emit_box(s, 6, id, val_out);
    }
    if (c == '\'') return rev_emit_atom(s, 3, start, end, val_out);
    if (c == '"')  return rev_emit_atom(s, 7, start, end, val_out);
    if (c == '.' && end - start >= 3 && s->input[end - 1] == '.')
        return rev_emit_atom(s, 4, start, end, val_out);
    if (rev_has_dot(s, start, end))
        return parse_real_checked(s->input, s->length, start, end,
                                  s->mark.any_interior_break, val_out, &s->err);
    bool neg = c == '-';
    if (neg || c == '+') ++start;
    uint64_t limit = neg ? UINT64_C(0x8000000000000000) : INT64_MAX;
    uint64_t mag;
    if (!parse_uint_checked(s->input, start, end, limit,
                            s->mark.any_interior_break, &mag, &s->err))
        return false;
    uint64_t bits = neg ? UINT64_C(0) - mag : mag;
    if (mag <= (neg ? UINT64_C(140737488355328) : UINT64_C(140737488355327))) {
        *val_out = SMALL_INT | (bits & PAYLOAD);
        return true;
    }
    return rev_emit_box(s, 5, bits, val_out);
}

static inline bool rev_spill_flat(RevHead *s, size_t base_dst, size_t flat_n) {
    if (!rev_ensure(s, flat_n)) return false;
    uint64_t *src = s->arena + s->capacity - s->dst_off;
    for (size_t i = 0; i < flat_n; ++i)
        s->arena[s->stk_top++] = src[flat_n - 1 - i];
    s->dst_off = base_dst;
    return true;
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
            return rev_fail(s, SL_ERR_SYNTAX, "typed value needs one argument");
        return rev_alloc_obj(s, 0, 0, 1, ref_out) != NULL;
    }

    for (;;) {
        if (!s->has_cur) return rev_fail(s, SL_ERR_SYNTAX, "unexpected start inside arglist");
        if (s->cur_byte == ')') {
            if (flat && flat_n && !rev_spill_flat(s, base_dst, flat_n)) return false;
            flat = false;
            uint64_t child;
            if (!rev_parse_paren(s, &child) || !rev_stk_push(s, child)) return false;
        } else {
            size_t ts, te;
            if (!rev_consume(s, &ts, &te)) return false;
            if (flat && rev_might_allocate(s, ts, te)) {
                if (flat_n && !rev_spill_flat(s, base_dst, flat_n)) return false;
                flat = false;
            }
            uint64_t val;
            if (!rev_parse_scalar(s, ts, te, &val)) return false;
            if (flat) {
                if (!rev_ensure(s, 1)) return false;
                s->arena[s->capacity - ++s->dst_off] = val;
                ++flat_n;
            } else {
                if (!rev_stk_push(s, val)) return false;
            }
        }
        if (!s->has_cur) return rev_fail(s, SL_ERR_SYNTAX, "unclosed arglist");
        if (s->cur_byte == ',') { if (!rev_advance(s)) return false; continue; }
        if (s->cur_byte == '(') { if (!rev_advance(s)) return false; break; }
        return rev_fail(s, SL_ERR_SYNTAX, "expected ',' or '('");
    }

    if (s->has_cur && !sl_mark_punct(s->cur_byte)) {
        size_t ns, ne;
        if (!rev_consume(s, &ns, &ne)) return false;
        if (!is_name_start(s->input[ns])) return rev_fail(s, SL_ERR_SYNTAX, "invalid typed name");
        if (flat) {
            if (flat_n != 1) return rev_fail(s, SL_ERR_SYNTAX, "typed value needs one argument");
            uint64_t arg = s->arena[s->capacity - s->dst_off];
            s->dst_off = base_dst;
            uint64_t nref;
            if (!rev_emit_atom(s, 2, ns, ne, &nref)) return false;
            uint64_t *p = rev_alloc_obj(s, 1, 2, 3, ref_out);
            if (!p) return false;
            p[1] = nref; p[2] = arg;
            return true;
        }
        if (s->stk_top - stk_base != 1) return rev_fail(s, SL_ERR_SYNTAX, "typed value needs one argument");
        uint64_t nref;
        if (!rev_emit_atom(s, 2, ns, ne, &nref)) return false;
        return rev_emit_named_from_stk(s, nref, stk_base, ref_out);
    }

    if (flat) {
        if (!rev_ensure(s, 1)) return false;
        s->dst_off += 1;
        ++s->objects;
        s->arena[s->capacity - s->dst_off] = ((uint64_t)flat_n << 8) | 0;
        *ref_out = REF | s->dst_off;
        return true;
    }
    return rev_emit_from_stk(s, 0, stk_base, ref_out);
}

SL_MARK_TARGET static bool rev_parse_named_comp(RevHead *s, uint64_t *ref_out) {
    if (!rev_punct(s, ')')) return false;
    size_t stk_base = s->stk_top;
    if (s->has_cur && s->cur_byte == '(') {
        if (!rev_advance(s)) return false;
    } else {
        for (;;) {
            if (!s->has_cur) return rev_fail(s, SL_ERR_SYNTAX, "unexpected start in complex");
            if (s->cur_byte == ')') {
                uint64_t ch;
                if (!rev_parse_paren(s, &ch) || !rev_stk_push(s, ch)) return false;
            } else {
                size_t ts, te;
                uint64_t v;
                if (!rev_consume(s, &ts, &te) || !rev_parse_scalar(s, ts, te, &v) ||
                    !rev_stk_push(s, v))
                    return false;
            }
            if (!s->has_cur) return rev_fail(s, SL_ERR_SYNTAX, "unclosed complex component");
            if (s->cur_byte == ',') { if (!rev_advance(s)) return false; continue; }
            if (s->cur_byte == '(') { if (!rev_advance(s)) return false; break; }
            return rev_fail(s, SL_ERR_SYNTAX, "expected ',' or '('");
        }
    }
    size_t ns, ne;
    uint64_t nref;
    if (!rev_consume(s, &ns, &ne) || !rev_emit_atom(s, 2, ns, ne, &nref)) return false;
    return rev_emit_named_from_stk(s, nref, stk_base, ref_out);
}

static inline bool rev_record_entity(RevHead *s, uint64_t ref, size_t ent_start,
                                     size_t dst_before, size_t obj_before) {
    if (s->rev_ent_count == s->rev_ent_cap) {
        size_t ncap = s->rev_ent_cap ? s->rev_ent_cap * 2 : 65536;
        uint64_t *p = realloc(s->rev_entities, ncap * sizeof(uint64_t));
        if (!p) return rev_fail(s, SL_ERR_ALLOC, "rev entity list allocation failed");
        s->rev_entities = p;
        if (s->record_starts) {
            uint64_t *sp = realloc(s->rev_ent_starts, ncap * sizeof(uint64_t));
            if (!sp) return rev_fail(s, SL_ERR_ALLOC, "rev entity start list allocation failed");
            s->rev_ent_starts = sp;
        }
        s->rev_ent_cap = ncap;
    }
    s->rev_entities[s->rev_ent_count] = ref;
    if (s->record_starts) s->rev_ent_starts[s->rev_ent_count] = (uint64_t)ent_start;
    ++s->rev_ent_count;
    s->undo[s->undo_count++ & (REV_UNDO_RING - 1)] =
        (RevUndoEntry){ent_start, dst_before, obj_before};
    s->earliest_ent_start = ent_start;
    return true;
}

/* Returns: 1 = parsed entity, 0 = reached DATA cleanly, -1 = error (s->err populated). */
SL_MARK_TARGET static int rev_parse_one_entity(RevHead *s) {
    size_t dst_before = s->dst_off;
    size_t obj_before = s->objects;
    size_t stk_saved  = s->stk_top;

    if (!rev_punct(s, ';')) goto err;
    if (!s->has_cur) { rev_fail(s, SL_ERR_SYNTAX, "unexpected start of file"); goto err; }

    if (s->cur_byte != ')') {
        size_t ts, te;
        if (!rev_consume(s, &ts, &te)) goto err;
        if (rev_token_is(s, ts, te, "DATA")) {
            s->hit_data_start = true;
            return 0;
        }
        rev_fail(s, SL_ERR_SYNTAX, "expected ')' or DATA");
        goto err;
    }

    if (!rev_advance(s)) goto err;
    size_t rec_stk_base = s->stk_top;
    uint64_t rec_ref = 0;

    if (s->has_cur && s->cur_byte == '(') {
        if (!rev_advance(s)) goto err;
        size_t ns, ne;
        if (!rev_consume(s, &ns, &ne)) goto err;
        if (rev_token_is(s, ns, ne, "DATA")) {
            s->hit_data_start = true;
            return 0;
        }
        uint64_t nref;
        if (!rev_emit_atom(s, 2, ns, ne, &nref) ||
            !rev_emit_named_from_stk(s, nref, rec_stk_base, &rec_ref))
            goto err;
    } else {
        for (;;) {
            if (!s->has_cur) { rev_fail(s, SL_ERR_SYNTAX, "unexpected start in entity"); goto err; }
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
                        if (!s->has_cur) { rev_fail(s, SL_ERR_SYNTAX, "unexpected start in inner"); goto err; }
                        if (s->cur_byte == ')') {
                            if (in_flat && in_flat_n && !rev_spill_flat(s, in_dst, in_flat_n)) goto err;
                            in_flat = false;
                            uint64_t ch;
                            if (!rev_parse_paren(s, &ch) || !rev_stk_push(s, ch)) goto err;
                        } else {
                            size_t xs, xe;
                            if (!rev_consume(s, &xs, &xe)) goto err;
                            if (in_flat && rev_might_allocate(s, xs, xe)) {
                                if (in_flat_n && !rev_spill_flat(s, in_dst, in_flat_n)) goto err;
                                in_flat = false;
                            }
                            uint64_t v;
                            if (!rev_parse_scalar(s, xs, xe, &v)) goto err;
                            if (in_flat) {
                                if (!rev_ensure(s, 1)) goto err;
                                s->arena[s->capacity - ++s->dst_off] = v;
                                ++in_flat_n;
                            } else {
                                if (!rev_stk_push(s, v)) goto err;
                            }
                        }
                        if (!s->has_cur) { rev_fail(s, SL_ERR_SYNTAX, "unclosed inner"); goto err; }
                        if (s->cur_byte == ',') { if (!rev_advance(s)) goto err; continue; }
                        if (s->cur_byte == '(') { if (!rev_advance(s)) goto err; break; }
                        rev_fail(s, SL_ERR_SYNTAX, "expected ',' or '('"); goto err;
                    }
                }
                if (s->has_cur && !sl_mark_punct(s->cur_byte)) {
                    size_t ns, ne;
                    if (!rev_consume(s, &ns, &ne)) goto err;
                    if (!is_name_start(s->input[ns])) { rev_fail(s, SL_ERR_SYNTAX, "invalid name"); goto err; }
                    if (in_stk == rec_stk_base && s->has_cur && s->cur_byte == ')') {
                        if (in_flat && in_flat_n && !rev_spill_flat(s, in_dst, in_flat_n)) goto err;
                        uint64_t nref, comp;
                        if (!rev_emit_atom(s, 2, ns, ne, &nref) ||
                            !rev_emit_named_from_stk(s, nref, in_stk, &comp) ||
                            !rev_stk_push(s, comp))
                            goto err;
                        while (s->has_cur && s->cur_byte == ')') {
                            if (!rev_parse_named_comp(s, &comp) || !rev_stk_push(s, comp)) goto err;
                        }
                        if (!rev_punct(s, '(') || !rev_emit_from_stk(s, 8, rec_stk_base, &rec_ref))
                            goto err;
                        break;
                    }
                    if (in_stk == rec_stk_base && s->has_cur && s->cur_byte == '(') {
                        if (!rev_advance(s)) goto err;
                        if (s->has_cur && s->cur_byte == '=') {
                            if (in_flat && in_flat_n && !rev_spill_flat(s, in_dst, in_flat_n)) goto err;
                            uint64_t nref, comp;
                            if (!rev_emit_atom(s, 2, ns, ne, &nref) ||
                                !rev_emit_named_from_stk(s, nref, in_stk, &comp) ||
                                !rev_stk_push(s, comp) ||
                                !rev_emit_from_stk(s, 8, rec_stk_base, &rec_ref))
                                goto err;
                            break;
                        }
                        uint64_t typed_ref;
                        if (in_flat) {
                            if (in_flat_n != 1) { rev_fail(s, SL_ERR_SYNTAX, "typed value needs one argument"); goto err; }
                            uint64_t arg = s->arena[s->capacity - s->dst_off];
                            s->dst_off = in_dst;
                            uint64_t nref;
                            if (!rev_emit_atom(s, 2, ns, ne, &nref)) goto err;
                            uint64_t *p = rev_alloc_obj(s, 1, 2, 3, &typed_ref);
                            if (!p) goto err;
                            p[1] = nref; p[2] = arg;
                        } else {
                            if (s->stk_top - in_stk != 1) { rev_fail(s, SL_ERR_SYNTAX, "typed value needs one argument"); goto err; }
                            uint64_t nref;
                            if (!rev_emit_atom(s, 2, ns, ne, &nref) ||
                                !rev_emit_named_from_stk(s, nref, in_stk, &typed_ref))
                                goto err;
                        }
                        if (!rev_stk_push(s, typed_ref)) goto err;
                        size_t ons, one;
                        uint64_t onref;
                        if (!rev_consume(s, &ons, &one) || !rev_emit_atom(s, 2, ons, one, &onref) ||
                            !rev_emit_named_from_stk(s, onref, rec_stk_base, &rec_ref))
                            goto err;
                        goto expect_eq;
                    }
                    uint64_t typed_ref;
                    if (in_flat) {
                        if (in_flat_n != 1) { rev_fail(s, SL_ERR_SYNTAX, "typed value needs one argument"); goto err; }
                        uint64_t arg = s->arena[s->capacity - s->dst_off];
                        s->dst_off = in_dst;
                        uint64_t nref;
                        if (!rev_emit_atom(s, 2, ns, ne, &nref)) goto err;
                        uint64_t *p = rev_alloc_obj(s, 1, 2, 3, &typed_ref);
                        if (!p) goto err;
                        p[1] = nref; p[2] = arg;
                    } else {
                        if (s->stk_top - in_stk != 1) { rev_fail(s, SL_ERR_SYNTAX, "typed value needs one argument"); goto err; }
                        uint64_t nref;
                        if (!rev_emit_atom(s, 2, ns, ne, &nref) ||
                            !rev_emit_named_from_stk(s, nref, in_stk, &typed_ref))
                            goto err;
                    }
                    if (!rev_stk_push(s, typed_ref)) goto err;
                } else {
                    uint64_t agg_ref;
                    if (in_flat) {
                        if (!rev_ensure(s, 1)) goto err;
                        s->dst_off += 1;
                        ++s->objects;
                        s->arena[s->capacity - s->dst_off] = ((uint64_t)in_flat_n << 8) | 0;
                        agg_ref = REF | s->dst_off;
                    } else {
                        if (!rev_emit_from_stk(s, 0, in_stk, &agg_ref)) goto err;
                    }
                    if (!rev_stk_push(s, agg_ref)) goto err;
                }
            } else {
                size_t xs, xe;
                uint64_t v;
                if (!rev_consume(s, &xs, &xe) || !rev_parse_scalar(s, xs, xe, &v) ||
                    !rev_stk_push(s, v))
                    goto err;
            }
            if (!s->has_cur) { rev_fail(s, SL_ERR_SYNTAX, "unclosed entity parens"); goto err; }
            if (s->cur_byte == ',') { if (!rev_advance(s)) goto err; continue; }
            if (s->cur_byte == '(') {
                if (!rev_advance(s)) goto err;
                size_t ns, ne;
                if (!rev_consume(s, &ns, &ne)) goto err;
                if (rev_token_is(s, ns, ne, "DATA")) {
                    s->dst_off = dst_before;
                    s->objects = obj_before;
                    s->stk_top = stk_saved;
                    s->hit_data_start = true;
                    return 0;
                }
                uint64_t nref;
                if (!rev_emit_atom(s, 2, ns, ne, &nref) ||
                    !rev_emit_named_from_stk(s, nref, rec_stk_base, &rec_ref))
                    goto err;
                break;
            }
            rev_fail(s, SL_ERR_SYNTAX, "expected ',' or '('"); goto err;
        }
    }

expect_eq:
    if (!rev_punct(s, '=')) goto err;
    size_t ids, ide;
    if (!rev_consume(s, &ids, &ide)) goto err;
    if (s->input[ids] != '#') { rev_fail(s, SL_ERR_SYNTAX, "expected #id"); goto err; }
    uint64_t id;
    if (!parse_uint_checked(s->input, ids + 1, ide, UINT64_MAX,
                            s->mark.any_interior_break, &id, &s->err))
        goto err;
    if (!id) { rev_fail(s, SL_ERR_NUMERIC, "zero STEP reference"); goto err; }
    uint64_t id_ref, assign_ref;
    if (!rev_emit_box(s, 6, id, &id_ref)) goto err;
    uint64_t *p = rev_alloc_obj(s, 11, 2, 3, &assign_ref);
    if (!p) goto err;
    p[1] = id_ref;
    p[2] = rec_ref;
    if (!rev_record_entity(s, assign_ref, ids, dst_before, obj_before)) goto err;
    return 1;

err:
    s->dst_off = dst_before;
    s->objects = obj_before;
    s->stk_top = stk_saved;
    return -1;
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

    size_t ts, te;
    if (!rev_punct(s, ';')) return NULL;
    if (!rev_consume(s, &ts, &te) || !rev_token_is(s, ts, te, "END-ISO-10303-21")) {
        rev_fail(s, SL_ERR_SYNTAX, "expected END-ISO-10303-21");
        return NULL;
    }
    if (!rev_punct(s, ';')) return NULL;
    if (!rev_consume(s, &ts, &te) || !rev_token_is(s, ts, te, "ENDSEC")) {
        rev_fail(s, SL_ERR_SYNTAX, "expected ENDSEC");
        return NULL;
    }
    s->earliest_ent_start = s->cur_pos + 1;

    size_t batch = 0;
    size_t cached_fwd = 0;
    for (;;) {
        if ((batch & 63) == 0) {
            atomic_store_explicit(&s->meet->rev_frontier, s->earliest_ent_start, memory_order_relaxed);
            cached_fwd = atomic_load_explicit(&s->meet->fwd_frontier, memory_order_relaxed);
        }
        if (!s->has_cur || s->cur_pos <= cached_fwd + MEET_GUARD_BYTES) break;
        if (rev_parse_one_entity(s) <= 0) break;
        ++batch;
    }
    atomic_store_explicit(&s->meet->rev_frontier, s->earliest_ent_start, memory_order_release);
    return NULL;
}

static void rev_rewind_overlap(RevHead *rev, size_t limit_pos, size_t length) {
    while (rev->rev_ent_count > 0 && rev->earliest_ent_start < limit_pos) {
        --rev->rev_ent_count;
        if (rev->undo_count > 0) {
            --rev->undo_count;
            RevUndoEntry u = rev->undo[rev->undo_count & (REV_UNDO_RING - 1)];
            rev->dst_off = u.dst_off_before;
            rev->objects = u.objects_before;
            rev->earliest_ent_start = rev->undo_count > 0
                ? rev->undo[(rev->undo_count - 1) & (REV_UNDO_RING - 1)].ent_start
                : length;
        } else {
            break;
        }
    }
}

/* Combine fwd_ent_starts + rev_ent_starts (reversed) into one forward-order array. */
static uint64_t *build_entity_starts(const FwdHead *fwd, const RevHead *rev, bool merged) {
    size_t prior = fwd->all_ent_starts_count;
    size_t fn = fwd->sec_ent_count;
    size_t rn = merged ? rev->rev_ent_count : 0;
    size_t total = prior + fn + rn;
    if (total == 0) return NULL;
    uint64_t *out = malloc(total * sizeof(uint64_t));
    if (!out) return NULL;
    if (prior) memcpy(out, fwd->all_ent_starts, prior * sizeof(uint64_t));
    if (fn) memcpy(out + prior, fwd->sec_ent_starts, fn * sizeof(uint64_t));
    for (size_t k = 0; k < rn; ++k)
        out[prior + fn + k] = rev->rev_ent_starts[rn - 1 - k];
    return out;
}

/* Core strict runner populating FwdHead + RevHead (shared by unified & dual APIs). */
static bool run_strict_core(
    const unsigned char *input,
    size_t length,
    const SlLoadOptions *opt,
    FwdHead *fwd,
    RevHead *rev,
    bool *merged_out,
    SlError *err)
{
    if (length == 0) {
        set_err(err, SL_ERR_SYNTAX, 0, "empty input");
        return false;
    }
    if (length > (WORD_LIMIT * 8 - 7) / 3) {
        set_err(err, SL_ERR_LIMIT, 0, "input exceeds 48-bit slab capacity");
        return false;
    }

    pin_this_thread(opt->cpu0);
    bool want_two = (opt->threads != 1) && (length >= 262144);

    size_t fwd_cap = want_two ? ((length * 2 + 7) / 8) : ((length * 3 + 7) / 8);
    if (fwd_cap < 1024) fwd_cap = 1024;
    size_t rev_cap = want_two ? ((length * 2 + 7) / 8) : 0;
    if (want_two && rev_cap < 1024) rev_cap = 1024;

    *fwd = (FwdHead){
        .input = input, .length = length, .capacity = fwd_cap,
        .record_starts = opt->record_entity_starts,
    };
    *rev = (RevHead){
        .input = input, .length = length, .capacity = rev_cap,
        .record_starts = opt->record_entity_starts, .pin_cpu = opt->cpu1,
    };
    fwd->arena = malloc(fwd_cap * 8);
    if (!fwd->arena) { set_err(err, SL_ERR_ALLOC, 0, "fwd arena allocation failed"); return false; }
    if (want_two) {
        rev->arena = malloc(rev_cap * 8);
        if (!rev->arena) {
            fwd_free(fwd);
            set_err(err, SL_ERR_ALLOC, 0, "rev arena allocation failed");
            return false;
        }
    }

    DragonMeet meet;
    atomic_init(&meet.fwd_frontier, 0);
    atomic_init(&meet.rev_frontier, length);
    rev->meet = &meet;

    pthread_t th1;
    bool th1_running = false;
    if (want_two) {
        if (pthread_create(&th1, NULL, rev_head_thread, rev) != 0) {
            fwd_free(fwd); rev_free(rev);
            set_err(err, SL_ERR_THREAD, 0, "pthread_create failed");
            return false;
        }
        th1_running = true;
    }

    bool ok = true;
    fwd->nwords = (length >> 6) + 1;
    sl_mark_init(&fwd->mark);
    if (!fwd_refill(fwd)) { ok = false; goto done_fwd; }
    fwd->sw = fwd->starts[0];
    fwd->ew = fwd->ends[0];
    if (!fwd_advance(fwd)) { ok = false; goto done_fwd; }

    size_t ts, te;
    if (!fwd_consume(fwd, &ts, &te) || !fwd_token_is(fwd, ts, te, "ISO-10303-21")) {
        fwd_fail(fwd, SL_ERR_SYNTAX, "expected ISO-10303-21"); ok = false; goto done_fwd;
    }
    if (!fwd_punct(fwd, ';')) { ok = false; goto done_fwd; }
    if (!fwd_consume(fwd, &ts, &te) || !fwd_token_is(fwd, ts, te, "HEADER")) {
        fwd_fail(fwd, SL_ERR_SYNTAX, "expected HEADER"); ok = false; goto done_fwd;
    }
    if (!fwd_punct(fwd, ';')) { ok = false; goto done_fwd; }

    if (!fwd_open(fwd, HEADER)) { ok = false; goto done_fwd; }
    for (;;) {
        if (!fwd_consume(fwd, &ts, &te)) { ok = false; goto done_fwd; }
        bool last = fwd_token_is(fwd, ts, te, "ENDSEC");
        if (last && fwd->cur_byte == ';') {
            if (!fwd_punct(fwd, ';') || !fwd_close(fwd)) { ok = false; goto done_fwd; }
            break;
        }
        size_t saved = fwd->frame_depth;
        if (!fwd_open(fwd, NAMED) || !fwd_atom(fwd, 2, ts, te) ||
            !fwd_punct(fwd, '(') || !fwd_parse_arg_tree(fwd, saved) || !fwd_punct(fwd, ';')) {
            ok = false; goto done_fwd;
        }
    }
    fwd->exch_slots[fwd->exch_slot_count++] = fwd->arena[fwd->capacity - fwd->depth--];

    bool merged = false;
    for (;;) {
        if (!fwd_consume(fwd, &ts, &te)) { ok = false; goto done_fwd; }
        bool data = fwd_token_is(fwd, ts, te, "DATA");
        bool last = fwd_token_is(fwd, ts, te, "END-ISO-10303-21");
        if (!data && !last) {
            fwd_fail(fwd, SL_ERR_SYNTAX, "unsupported exchange section");
            ok = false; goto done_fwd;
        }
        if (last) {
            if (!fwd_punct(fwd, ';')) { ok = false; goto done_fwd; }
            if (fwd->exch_slot_count < 2) {
                fwd_fail(fwd, SL_ERR_SYNTAX, "missing DATA section");
                ok = false; goto done_fwd;
            }
            if (fwd->has_cur || fwd->frame_depth || fwd->depth != 0) {
                fwd_fail(fwd, SL_ERR_SYNTAX, "trailing tokens after END-ISO-10303-21");
                ok = false; goto done_fwd;
            }
            break;
        }
        if (fwd->cur_byte == '(') {
            size_t saved = fwd->frame_depth;
            if (!fwd_open(fwd, AGGREGATE) || !fwd_advance(fwd) ||
                !fwd_parse_arg_tree(fwd, saved) || !fwd_punct(fwd, ';')) {
                ok = false; goto done_fwd;
            }
            fwd->active_sec_params = fwd->arena[fwd->capacity - fwd->depth--];
        } else {
            if (!fwd_punct(fwd, ';')) { ok = false; goto done_fwd; }
            fwd->active_sec_params = MISSING;
        }
        fwd->sec_ent_count = 0;

        size_t cached_rev = th1_running
            ? atomic_load_explicit(&meet.rev_frontier, memory_order_relaxed)
            : length + MEET_GUARD_BYTES + 1;
        size_t batch = 0;
        while (fwd->has_cur && fwd->cur_byte == '#') {
            if (th1_running) {
                if ((batch & 63) == 0) {
                    atomic_store_explicit(&meet.fwd_frontier, fwd->cur_pos, memory_order_relaxed);
                    cached_rev = atomic_load_explicit(&meet.rev_frontier, memory_order_relaxed);
                }
                if (fwd->cur_pos + MEET_GUARD_BYTES >= cached_rev) break;
            }
            if (!fwd_parse_one_entity(fwd)) { ok = false; goto done_fwd; }
            ++batch;
        }
        atomic_store_explicit(&meet.fwd_frontier, fwd->cur_pos, memory_order_release);

        if (th1_running && fwd->has_cur && fwd->cur_byte == '#') {
            pthread_join(th1, NULL);
            th1_running = false;
            if (rev->err.kind != SL_OK) {
                if (err) *err = rev->err;
                fwd_free(fwd); rev_free(rev);
                return false;
            }
            rev_rewind_overlap(rev, fwd->cur_pos, length);
            while (fwd->has_cur && fwd->cur_byte == '#' && fwd->cur_pos < rev->earliest_ent_start) {
                if (!fwd_parse_one_entity(fwd)) { ok = false; goto done_fwd; }
            }
            if (rev->rev_ent_count > 0 && fwd->cur_pos != rev->earliest_ent_start) {
                fwd_fail(fwd, SL_ERR_SYNTAX, "meet-in-the-middle stitch mismatch");
                ok = false; goto done_fwd;
            }
            merged = true;
            break;
        }

        if (th1_running && rev->hit_data_start && fwd->cur_pos == rev->earliest_ent_start) {
            pthread_join(th1, NULL);
            th1_running = false;
            if (rev->err.kind != SL_OK) {
                if (err) *err = rev->err;
                fwd_free(fwd); rev_free(rev);
                return false;
            }
            merged = true;
            break;
        }

        if (!fwd_consume(fwd, &ts, &te) || !fwd_token_is(fwd, ts, te, "ENDSEC") ||
            !fwd_punct(fwd, ';')) {
            if (fwd->err.kind == SL_OK) fwd_fail(fwd, SL_ERR_SYNTAX, "expected ENDSEC");
            ok = false; goto done_fwd;
        }
        uint64_t sec_ref;
        size_t n = 1 + fwd->sec_ent_count;
        uint64_t *p = fwd_obj(fwd, 10, n, n + 1, &sec_ref);
        if (!p) { ok = false; goto done_fwd; }
        p[1] = fwd->active_sec_params;
        if (fwd->sec_ent_count) memcpy(p + 2, fwd->sec_entities, fwd->sec_ent_count * 8);
        if (fwd->exch_slot_count >= 64) {
            fwd_fail(fwd, SL_ERR_LIMIT, "too many DATA sections");
            ok = false; goto done_fwd;
        }
        fwd->exch_slots[fwd->exch_slot_count++] = sec_ref;
        if (fwd->record_starts && fwd->sec_ent_count) {
            size_t need = fwd->all_ent_starts_count + fwd->sec_ent_count;
            uint64_t *ap = realloc(fwd->all_ent_starts, need * sizeof(uint64_t));
            if (!ap) { fwd_fail(fwd, SL_ERR_ALLOC, "entity starts realloc failed"); ok = false; goto done_fwd; }
            fwd->all_ent_starts = ap;
            memcpy(fwd->all_ent_starts + fwd->all_ent_starts_count,
                   fwd->sec_ent_starts, fwd->sec_ent_count * 8);
            fwd->all_ent_starts_count = need;
        }
    }

done_fwd:
    if (th1_running) {
        /* Tell rev thread to stop immediately if fwd errored */
        atomic_store_explicit(&meet.fwd_frontier, length, memory_order_release);
        pthread_join(th1, NULL);
        th1_running = false;
    }
    if (!ok) {
        if (err) *err = fwd->err;
        fwd_free(fwd); rev_free(rev);
        return false;
    }
    if (rev->err.kind != SL_OK) {
        if (err) *err = rev->err;
        fwd_free(fwd); rev_free(rev);
        return false;
    }
    *merged_out = merged;
    return true;
}

/* Parallel reverse-segment relocation worker */
typedef struct {
    const uint64_t *rev_src;
    size_t rev_words;
    uint64_t *exact_rev_dst;
    uint64_t bias;
    const uint64_t *rev_ents;
    size_t rev_ent_count;
    uint64_t *sec_rev_slots;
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
            size_t pw = (cnt + 7) >> 3;
            for (size_t k = 1; k <= pw; ++k) dst[pos + k] = src[pos + k];
            pos += 1 + pw;
        } else if (kind == 5 || kind == 6) {
            dst[pos + 1] = src[pos + 1];
            pos += 2;
        } else {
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
    const size_t rc = j->rev_ent_count;
    for (size_t k = 0; k < rc; ++k) {
        uint64_t slot = j->rev_ents[rc - 1 - k];
        j->sec_rev_slots[k] = REF | (bias - (slot & PAYLOAD));
    }
    return NULL;
}

/* ==========================================================================
 * PUBLIC API IMPLEMENTATIONS
 * ========================================================================== */

bool sl_load_slab(
    const unsigned char *input,
    size_t length,
    const SlLoadOptions *options,
    SlSlab *out,
    SlError *err)
{
    SlLoadOptions opt = options ? *options : sl_default_options();
    if (err) *err = (SlError){SL_OK, 0, NULL};
    memset(out, 0, sizeof(*out));

    uint64_t t0 = now_ns();
    FwdHead fwd;
    RevHead rev;
    bool merged = false;
    if (!run_strict_core(input, length, &opt, &fwd, &rev, &merged, err))
        return false;
    uint64_t t_build = now_ns();

    size_t fwd_words = fwd.frontier;
    size_t rev_words = merged ? rev.dst_off : 0;
    size_t rev_ents  = merged ? rev.rev_ent_count : 0;
    size_t sec_words = merged ? (2 + fwd.sec_ent_count + rev_ents) : 0;
    size_t exch_cnt  = fwd.exch_slot_count + (merged ? 1 : 0);
    size_t exch_words = 1 + exch_cnt;
    size_t total_words = fwd_words + rev_words + sec_words + exch_words;

    uint64_t *exact = malloc(total_words * 8);
    if (!exact) {
        fwd_free(&fwd); rev_free(&rev);
        set_err(err, SL_ERR_ALLOC, 0, "final slab allocation failed");
        return false;
    }
    if (opt.hint_hugepage) {
        (void)madvise(exact, total_words * 8, MADV_HUGEPAGE);
    }

    size_t sec_off  = fwd_words + rev_words;
    size_t exch_off = sec_off + sec_words;

    pthread_t th_fin;
    bool fin_thread = false;
    RevRelocJob job;
    if (merged && rev_words > 0) {
        job = (RevRelocJob){
            .rev_src = rev.arena + rev.capacity - rev_words,
            .rev_words = rev_words,
            .exact_rev_dst = exact + fwd_words,
            .bias = fwd_words + rev_words,
            .rev_ents = rev.rev_entities,
            .rev_ent_count = rev_ents,
            .sec_rev_slots = exact + sec_off + 2 + fwd.sec_ent_count,
            .pin_cpu = opt.cpu1,
        };
        if (pthread_create(&th_fin, NULL, rev_reloc_thread, &job) == 0) {
            fin_thread = true;
        } else {
            rev_reloc_thread(&job);
        }
    }

    memcpy(exact, fwd.arena, fwd_words * 8);
    if (merged) {
        size_t sn = 1 + fwd.sec_ent_count + rev_ents;
        exact[sec_off] = ((uint64_t)sn << 8) | 10;
        exact[sec_off + 1] = fwd.active_sec_params;
        if (fwd.sec_ent_count)
            memcpy(exact + sec_off + 2, fwd.sec_entities, fwd.sec_ent_count * 8);
        fwd.exch_slots[fwd.exch_slot_count++] = REF | sec_off;
    }
    exact[exch_off] = ((uint64_t)exch_cnt << 8) | 9;
    for (size_t i = 0; i < exch_cnt; ++i) exact[exch_off + 1 + i] = fwd.exch_slots[i];

    if (fin_thread) pthread_join(th_fin, NULL);

    uint64_t *estarts = NULL;
    if (opt.record_entity_starts) {
        estarts = build_entity_starts(&fwd, &rev, merged);
        if (!estarts && (fwd.total_entities + rev_ents) > 0) {
            free(exact); fwd_free(&fwd); rev_free(&rev);
            set_err(err, SL_ERR_ALLOC, 0, "entity_starts allocation failed");
            return false;
        }
    }

    size_t total_objects = fwd.objects + (merged ? rev.objects + 2 : 1);
    size_t total_entities = fwd.total_entities + rev_ents;
    size_t fwd_ents = fwd.total_entities;

    fwd_free(&fwd);
    rev_free(&rev);
    uint64_t t_end = now_ns();

    *out = (SlSlab){
        .words = exact,
        .word_count = total_words,
        .root_slot = REF | exch_off,
        .entities = total_entities,
        .objects = total_objects,
        .fwd_entities = fwd_ents,
        .rev_entities = rev_ents,
        .entity_starts = estarts,
        .build_ns = t_build - t0,
        .finalize_ns = t_end - t_build,
    };
    return true;
}

void sl_slab_free(SlSlab *slab) {
    if (!slab) return;
    free(slab->words);
    free(slab->entity_starts);
    memset(slab, 0, sizeof(*slab));
}

bool sl_load_dual_slab(
    const unsigned char *input,
    size_t length,
    const SlLoadOptions *options,
    SlDualSlab *out,
    SlError *err)
{
    SlLoadOptions opt = options ? *options : sl_default_options();
    if (err) *err = (SlError){SL_OK, 0, NULL};
    memset(out, 0, sizeof(*out));

    uint64_t t0 = now_ns();
    FwdHead fwd;
    RevHead rev;
    bool merged = false;
    if (!run_strict_core(input, length, &opt, &fwd, &rev, &merged, err))
        return false;
    uint64_t t_build = now_ns();

    uint64_t *estarts = NULL;
    if (opt.record_entity_starts) {
        estarts = build_entity_starts(&fwd, &rev, merged);
        if (!estarts && (fwd.total_entities + (merged ? rev.rev_ent_count : 0)) > 0) {
            fwd_free(&fwd); rev_free(&rev);
            set_err(err, SL_ERR_ALLOC, 0, "entity_starts allocation failed");
            return false;
        }
    }

    /* Transfer ownership directly — ZERO finalize copy, ZERO relocation! */
    *out = (SlDualSlab){
        .fwd_words = fwd.arena,
        .fwd_word_count = fwd.frontier,
        .rev_buf = merged ? rev.arena : NULL,
        .rev_words = merged ? (rev.arena + rev.capacity - rev.dst_off) : NULL,
        .rev_word_count = merged ? rev.dst_off : 0,
        .fwd_entities = fwd.sec_entities,
        .fwd_entity_count = fwd.sec_ent_count,
        .rev_entities = merged ? rev.rev_entities : NULL,
        .rev_entity_count = merged ? rev.rev_ent_count : 0,
        .header_ref = fwd.exch_slot_count > 0 ? fwd.exch_slots[0] : MISSING,
        .section_params = fwd.active_sec_params,
        .objects = fwd.objects + (merged ? rev.objects : 0),
        .entity_starts = estarts,
        .build_ns = t_build - t0,
    };

    /* Free only non-transferred helper arrays */
    free(fwd.sec_ent_starts);
    free(fwd.all_ent_starts);
    free(rev.rev_ent_starts);
    if (!merged) {
        free(rev.arena);
        free(rev.rev_entities);
    }
    return true;
}

void sl_dual_slab_free(SlDualSlab *slab) {
    if (!slab) return;
    free(slab->fwd_words);
    free(slab->rev_buf);
    free(slab->fwd_entities);
    free(slab->rev_entities);
    free(slab->entity_starts);
    memset(slab, 0, sizeof(*slab));
}

bool sl_load_slab_recover(
    const unsigned char *input,
    size_t length,
    const SlLoadOptions *options,
    SlRecoverResult *out,
    SlError *err)
{
    SlLoadOptions opt = options ? *options : sl_default_options();
    if (err) *err = (SlError){SL_OK, 0, NULL};
    memset(out, 0, sizeof(*out));
    if (length == 0) {
        out->status = SL_RECOVER_DAMAGED;
        out->fwd_error = (SlError){SL_ERR_SYNTAX, 0, "empty input"};
        return true;
    }

    pin_this_thread(opt.cpu0);
    size_t half_cap = (length * 2 + 7) / 8;
    if (half_cap < 1024) half_cap = 1024;

    DragonMeet meet;
    atomic_init(&meet.fwd_frontier, 0);
    atomic_init(&meet.rev_frontier, length);

    FwdHead fwd = {
        .input = input, .length = length, .capacity = half_cap,
        .record_starts = opt.record_entity_starts, .step_down_on_err = true,
    };
    RevHead rev = {
        .input = input, .length = length, .capacity = half_cap,
        .record_starts = opt.record_entity_starts, .step_down_on_err = true,
        .meet = &meet, .pin_cpu = opt.cpu1,
    };
    fwd.arena = malloc(half_cap * 8);
    rev.arena = malloc(half_cap * 8);
    if (!fwd.arena || !rev.arena) {
        fwd_free(&fwd); rev_free(&rev);
        set_err(err, SL_ERR_ALLOC, 0, "recover arena allocation failed");
        return false;
    }

    uint64_t t0 = now_ns();
    pthread_t th1;
    if (pthread_create(&th1, NULL, rev_head_thread, &rev) != 0) {
        fwd_free(&fwd); rev_free(&rev);
        set_err(err, SL_ERR_THREAD, 0, "pthread_create failed");
        return false;
    }

    /* Forward pass until first lexical/syntax error or meeting rev */
    fwd.nwords = (length >> 6) + 1;
    sl_mark_init(&fwd.mark);
    if (fwd_refill(&fwd)) {
        fwd.sw = fwd.starts[0];
        fwd.ew = fwd.ends[0];
        if (fwd_advance(&fwd)) {
            size_t ts, te;
            bool ok = fwd_consume(&fwd, &ts, &te) && fwd_token_is(&fwd, ts, te, "ISO-10303-21") && fwd_punct(&fwd, ';') &&
                      fwd_consume(&fwd, &ts, &te) && fwd_token_is(&fwd, ts, te, "HEADER") && fwd_punct(&fwd, ';');
            if (ok && fwd_open(&fwd, HEADER)) {
                for (;;) {
                    if (!fwd_consume(&fwd, &ts, &te)) { ok = false; break; }
                    bool last = fwd_token_is(&fwd, ts, te, "ENDSEC");
                    if (last && fwd.cur_byte == ';') { ok = fwd_punct(&fwd, ';') && fwd_close(&fwd); break; }
                    size_t saved = fwd.frame_depth;
                    if (!fwd_open(&fwd, NAMED) || !fwd_atom(&fwd, 2, ts, te) ||
                        !fwd_punct(&fwd, '(') || !fwd_parse_arg_tree(&fwd, saved) || !fwd_punct(&fwd, ';')) {
                        ok = false; break;
                    }
                }
                if (ok) fwd.exch_slots[fwd.exch_slot_count++] = fwd.arena[fwd.capacity - fwd.depth--];
            } else {
                ok = false;
            }
            if (ok && fwd_consume(&fwd, &ts, &te) && fwd_token_is(&fwd, ts, te, "DATA")) {
                if (fwd.cur_byte == '(') {
                    size_t saved = fwd.frame_depth;
                    ok = fwd_open(&fwd, AGGREGATE) && fwd_advance(&fwd) &&
                         fwd_parse_arg_tree(&fwd, saved) && fwd_punct(&fwd, ';');
                    if (ok) fwd.active_sec_params = fwd.arena[fwd.capacity - fwd.depth--];
                } else {
                    ok = fwd_punct(&fwd, ';');
                    fwd.active_sec_params = MISSING;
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

    /* Eat remaining <= 64 KiB guard gap from whichever side(s) are healthy */
    if (fwd.err.kind == SL_OK) {
        while (fwd.has_cur && fwd.cur_byte == '#' && fwd.cur_pos < rev.earliest_ent_start) {
            if (!fwd_parse_one_entity(&fwd)) break;
        }
    }
    if (rev.err.kind == SL_OK) {
        while (rev.has_cur && rev.cur_pos > fwd.safe_end) {
            if (rev_parse_one_entity(&rev) <= 0) break;
        }
    }
    rev_rewind_overlap(&rev, fwd.safe_end, length);

    uint64_t t_end = now_ns();
    bool complete = (fwd.err.kind == SL_OK && rev.err.kind == SL_OK &&
                     (fwd.cur_pos == rev.earliest_ent_start || rev.earliest_ent_start <= fwd.safe_end));

    uint64_t *estarts = opt.record_entity_starts ? build_entity_starts(&fwd, &rev, true) : NULL;
    out->status = complete ? SL_RECOVER_COMPLETE : SL_RECOVER_DAMAGED;
    out->damaged_lo = fwd.safe_end;
    out->damaged_hi = rev.earliest_ent_start;
    out->fwd_error = fwd.err;
    out->rev_error = rev.err;
    out->slab = (SlDualSlab){
        .fwd_words = fwd.arena,
        .fwd_word_count = fwd.frontier,
        .rev_buf = rev.arena,
        .rev_words = rev.arena + rev.capacity - rev.dst_off,
        .rev_word_count = rev.dst_off,
        .fwd_entities = fwd.sec_entities,
        .fwd_entity_count = fwd.sec_ent_count,
        .rev_entities = rev.rev_entities,
        .rev_entity_count = rev.rev_ent_count,
        .header_ref = fwd.exch_slot_count > 0 ? fwd.exch_slots[0] : MISSING,
        .section_params = fwd.active_sec_params,
        .objects = fwd.objects + rev.objects,
        .entity_starts = estarts,
        .build_ns = t_end - t0,
    };
    free(fwd.sec_ent_starts);
    free(fwd.all_ent_starts);
    free(rev.rev_ent_starts);
    return true;
}

void sl_recover_result_free(SlRecoverResult *res) {
    if (!res) return;
    sl_dual_slab_free(&res->slab);
    memset(res, 0, sizeof(*res));
}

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
    for (size_t i = 1; i <= cnt; ++i)
        if (!compare_slots(a, alen, a[oa + i], b, blen, b[ob + i])) return false;
    return true;
}

/* ==========================================================================
 * N-WAY PARALLEL ZERO-COPY SEGMENTED LOADER (reuses FwdHead, inductive proof)
 * ========================================================================== */

#define SL_MAX_SEG_WORKERS 16

typedef struct {
    FwdHead fwd;
    size_t  slice_off;
    size_t  stop_at;
    int     worker_id;
    int     num_workers;
    int     cpu;
    bool    ok;
    size_t  ended_global;
} SegWorker;

static size_t sl_find_entity_cut(const unsigned char *in, size_t len, size_t from) {
    for (size_t p = from; p + 3 < len; ++p) {
        if (in[p] == ';') {
            if (in[p + 1] == '\n' && in[p + 2] == '#') return p + 2;
            if (in[p + 1] == '\r' && in[p + 2] == '\n' && in[p + 3] == '#') return p + 3;
        }
    }
    return len;
}

static void *seg_worker_run(void *arg) {
    SegWorker *sw = (SegWorker *)arg;
    FwdHead *f = &sw->fwd;
    pin_this_thread(sw->cpu);

    f->nwords = (f->length >> 6) + 1;
    sl_mark_init(&f->mark);
    if (!fwd_refill(f)) return NULL;
    f->sw = f->starts[0];
    f->ew = f->ends[0];
    if (!fwd_advance(f)) return NULL;

    size_t ts, te;
    if (sw->worker_id == 0) {
        if (!fwd_consume(f, &ts, &te) || !fwd_token_is(f, ts, te, "ISO-10303-21") || !fwd_punct(f, ';')) {
            if (f->err.kind == SL_OK) fwd_fail(f, SL_ERR_SYNTAX, "expected ISO-10303-21");
            return NULL;
        }
        if (!fwd_consume(f, &ts, &te) || !fwd_token_is(f, ts, te, "HEADER") || !fwd_punct(f, ';')) {
            if (f->err.kind == SL_OK) fwd_fail(f, SL_ERR_SYNTAX, "expected HEADER");
            return NULL;
        }
        if (!fwd_open(f, HEADER)) return NULL;
        for (;;) {
            if (!fwd_consume(f, &ts, &te)) return NULL;
            if (fwd_token_is(f, ts, te, "ENDSEC") && f->cur_byte == ';') {
                if (!fwd_punct(f, ';') || !fwd_close(f)) return NULL;
                break;
            }
            size_t saved = f->frame_depth;
            if (!fwd_open(f, NAMED) || !fwd_atom(f, 2, ts, te) || !fwd_punct(f, '(') ||
                !fwd_parse_arg_tree(f, saved) || !fwd_punct(f, ';'))
                return NULL;
        }
        f->exch_slots[f->exch_slot_count++] = f->arena[f->capacity - f->depth--];

        if (!fwd_consume(f, &ts, &te) || !fwd_token_is(f, ts, te, "DATA")) {
            if (f->err.kind == SL_OK) fwd_fail(f, SL_ERR_SYNTAX, "expected DATA");
            return NULL;
        }
        if (f->cur_byte == '(') {
            size_t saved = f->frame_depth;
            if (!fwd_open(f, AGGREGATE) || !fwd_advance(f) ||
                !fwd_parse_arg_tree(f, saved) || !fwd_punct(f, ';'))
                return NULL;
            f->active_sec_params = f->arena[f->capacity - f->depth--];
        } else {
            if (!fwd_punct(f, ';')) return NULL;
            f->active_sec_params = MISSING;
        }
    }

    while (f->has_cur && f->cur_byte == '#' && f->cur_pos < sw->stop_at) {
        if (!fwd_parse_one_entity(f)) return NULL;
    }

    if (sw->worker_id == sw->num_workers - 1) {
        if (!fwd_consume(f, &ts, &te) || !fwd_token_is(f, ts, te, "ENDSEC") || !fwd_punct(f, ';')) {
            if (f->err.kind == SL_OK) fwd_fail(f, SL_ERR_SYNTAX, "expected ENDSEC");
            return NULL;
        }
        /* In single-worker mode (including fallback), support additional DATA sections cleanly. */
        for (;;) {
            if (!fwd_consume(f, &ts, &te)) return NULL;
            if (fwd_token_is(f, ts, te, "END-ISO-10303-21")) {
                if (!fwd_punct(f, ';')) return NULL;
                break;
            }
            if (sw->num_workers == 1 && fwd_token_is(f, ts, te, "DATA")) {
                if (f->cur_byte == '(') {
                    size_t saved = f->frame_depth;
                    if (!fwd_open(f, AGGREGATE) || !fwd_advance(f) ||
                        !fwd_parse_arg_tree(f, saved) || !fwd_punct(f, ';'))
                        return NULL;
                    (void)f->arena[f->capacity - f->depth--];
                } else {
                    if (!fwd_punct(f, ';')) return NULL;
                }
                while (f->has_cur && f->cur_byte == '#') {
                    if (!fwd_parse_one_entity(f)) return NULL;
                }
                if (!fwd_consume(f, &ts, &te) || !fwd_token_is(f, ts, te, "ENDSEC") || !fwd_punct(f, ';')) {
                    if (f->err.kind == SL_OK) fwd_fail(f, SL_ERR_SYNTAX, "expected ENDSEC");
                    return NULL;
                }
                continue;
            }
            if (f->err.kind == SL_OK) fwd_fail(f, SL_ERR_SYNTAX, "expected END-ISO-10303-21");
            return NULL;
        }
        if (f->has_cur || f->frame_depth || f->depth != 0) {
            fwd_fail(f, SL_ERR_SYNTAX, "trailing tokens after END-ISO-10303-21");
            return NULL;
        }
    }

    /* Convert local entity_starts to global file byte offsets */
    if (f->record_starts && sw->slice_off > 0) {
        for (size_t i = 0; i < f->sec_ent_count; ++i)
            f->sec_ent_starts[i] += (uint64_t)sw->slice_off;
    }
    sw->ended_global = sw->slice_off + f->cur_pos;
    sw->ok = true;
    return NULL;
}

bool sl_load_segmented_slab(
    const unsigned char *input,
    size_t length,
    const SlLoadOptions *options,
    SlSegmentedSlab *out,
    SlError *err)
{
    SlLoadOptions opt = options ? *options : sl_default_options();
    if (err) *err = (SlError){SL_OK, 0, NULL};
    memset(out, 0, sizeof(*out));

    if (length == 0) { set_err(err, SL_ERR_SYNTAX, 0, "empty input"); return false; }
    if (length > (WORD_LIMIT * 8 - 7) / 3) {
        set_err(err, SL_ERR_LIMIT, 0, "input exceeds 48-bit slab capacity");
        return false;
    }

    int P = opt.threads == 0 ? 2 : (int)opt.threads;
    if (P > SL_MAX_SEG_WORKERS) P = SL_MAX_SEG_WORKERS;
    if (length < 262144) P = 1;

    uint64_t t0 = now_ns();
    size_t cuts[SL_MAX_SEG_WORKERS + 1];
    cuts[0] = 0;
    cuts[P] = length;
    for (int k = 1; k < P; ++k) {
        size_t guess = (length * (size_t)k) / (size_t)P;
        size_t c = sl_find_entity_cut(input, length, guess);
        if (c <= cuts[k - 1] || c >= length) { P = k; cuts[P] = length; break; }
        cuts[k] = c;
    }

    SegWorker *W = calloc((size_t)P, sizeof(SegWorker));
    if (!W) { set_err(err, SL_ERR_ALLOC, 0, "worker array allocation failed"); return false; }

    for (int k = 0; k < P; ++k) {
        size_t chunk_bytes = cuts[k + 1] - cuts[k];
        size_t cap = (chunk_bytes * 4 + 7) / 8;
        if (cap < 4096) cap = 4096;
        uint64_t *arena = malloc(cap * 8);
        if (!arena) {
            for (int j = 0; j < k; ++j) fwd_free(&W[j].fwd);
            free(W);
            set_err(err, SL_ERR_ALLOC, 0, "segment arena allocation failed");
            return false;
        }
        int cpu = (opt.cpu0 >= 0) ? (opt.cpu0 + k) : -1;
        W[k] = (SegWorker){
            .fwd = {
                .input = input + cuts[k],
                .length = length - cuts[k],
                .arena = arena,
                .capacity = cap,
                .record_starts = opt.record_entity_starts,
            },
            .slice_off = cuts[k],
            .stop_at = (k == P - 1) ? SIZE_MAX : (cuts[k + 1] - cuts[k]),
            .worker_id = k,
            .num_workers = P,
            .cpu = cpu,
        };
    }

    pthread_t th[SL_MAX_SEG_WORKERS];
    int spawned = 0;
    for (int k = 1; k < P; ++k) {
        if (pthread_create(&th[k], NULL, seg_worker_run, &W[k]) != 0) {
            for (int j = 1; j <= spawned; ++j) pthread_join(th[j], NULL);
            for (int j = 0; j < P; ++j) fwd_free(&W[j].fwd);
            free(W);
            set_err(err, SL_ERR_THREAD, 0, "pthread_create failed");
            return false;
        }
        ++spawned;
    }
    seg_worker_run(&W[0]);
    for (int k = 1; k < P; ++k) pthread_join(th[k], NULL);

    /* Runtime-checked inductive boundary witness:
     * Worker 0 starts in true Outside at byte 0; by induction on k, if Worker k
     * succeeded and halted at exact global byte cuts[k+1] with a live '#' start,
     * then cuts[k+1] is a genuine Outside entity boundary for Worker k+1. */
    bool valid = true;
    for (int k = 0; k < P; ++k) {
        if (!W[k].ok) { valid = false; break; }
        if (k + 1 < P && (!W[k].fwd.has_cur || W[k].fwd.cur_byte != '#' ||
                          W[k].ended_global != cuts[k + 1])) {
            valid = false;
            break;
        }
    }

    if (!valid) {
        SlError first_err = W[0].fwd.err;
        for (int k = 0; k < P; ++k) fwd_free(&W[k].fwd);
        free(W);
        if (P == 1) {
            if (err) *err = first_err.kind != SL_OK
                ? first_err : (SlError){SL_ERR_SYNTAX, 0, "segmented parse failed"};
            return false;
        }
        /* Clean fallback to 1-thread exact forward parse (handles multi-DATA or
         * adversarial ";\n#" inside multi-line string/comment at a candidate cut!). */
        SlLoadOptions single = opt;
        single.threads = 1;
        return sl_load_segmented_slab(input, length, &single, out, err);
    }

    SlSegment *segs = calloc((size_t)P, sizeof(SlSegment));
    if (!segs) {
        for (int k = 0; k < P; ++k) fwd_free(&W[k].fwd);
        free(W);
        set_err(err, SL_ERR_ALLOC, 0, "segment descriptor allocation failed");
        return false;
    }

    size_t tot_ents = 0, tot_words = 0, tot_objs = 0;
    for (int k = 0; k < P; ++k) {
        FwdHead *f = &W[k].fwd;
        segs[k] = (SlSegment){
            .words = f->arena,
            .word_count = f->frontier,
            .entities = f->sec_entities,
            .entity_count = f->sec_ent_count,
            .entity_starts = f->sec_ent_starts,
            .objects = f->objects,
        };
        tot_ents  += f->sec_ent_count;
        tot_words += f->frontier;
        tot_objs  += f->objects;
        free(f->all_ent_starts);
    }
    uint64_t hdr_ref = W[0].fwd.exch_slot_count > 0 ? W[0].fwd.exch_slots[0] : MISSING;
    uint64_t sec_p   = W[0].fwd.active_sec_params;
    free(W);
    uint64_t t1 = now_ns();

    *out = (SlSegmentedSlab){
        .segments = segs,
        .segment_count = (size_t)P,
        .header_ref = hdr_ref,
        .section_params = sec_p,
        .total_entities = tot_ents,
        .total_words = tot_words,
        .total_objects = tot_objs,
        .build_ns = t1 - t0,
    };
    return true;
}

void sl_segment_free(SlSegment *seg) {
    if (!seg) return;
    free(seg->words);
    free(seg->entities);
    free(seg->entity_starts);
    memset(seg, 0, sizeof(*seg));
}

void sl_segmented_slab_free(SlSegmentedSlab *slab) {
    if (!slab) return;
    for (size_t i = 0; i < slab->segment_count; ++i)
        sl_segment_free(&slab->segments[i]);
    free(slab->segments);
    memset(slab, 0, sizeof(*slab));
}

bool sl_slabs_equivalent(
    const uint64_t *a, size_t a_words, uint64_t root_a,
    const uint64_t *b, size_t b_words, uint64_t root_b)
{
    if (a_words != b_words) return false;
    return compare_slots(a, a_words, root_a, b, b_words, root_b);
}
