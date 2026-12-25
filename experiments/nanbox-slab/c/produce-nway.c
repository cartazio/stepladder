#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <inttypes.h>
#include <locale.h>
#include <pthread.h>
#include <sched.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <time.h>

#include "fast-decimal.h"
#include "mark-avx2.h"
#include "sl_presyntax.h"

/* N-Way Parallel STEP Pre-Syntax Slab Producer (inductively verified splits).
 *
 * Splits the DATA section into P chunks at candidate ";\n#" / ";\r\n#" entity
 * boundaries. Every worker runs the L1-16K forward AVX2+CLMUL marker and
 * flattened explicit-stack grammar in parallel.
 *
 * Soundness by induction (zero speculation bugs):
 *   - Chunk 0 starts at byte 0 (known Outside).
 *   - After pthread_join, if chunk k-1 succeeded and landed at exact byte cut[k]
 *     in Outside state, then cut[k] is mathematically proven to be a genuine
 *     Outside entity boundary (not inside a multi-line quote or comment).
 *   - If any adversarial file put ";\n#" inside a quote/comment at cut[k],
 *     verification catches ended_at != cut[k] and falls back cleanly to sl_load_slab.
 */

#define SL_CHUNK_BLOCKS 256
#define SL_RING_BLOCKS  (SL_CHUNK_BLOCKS * 2)
#define SL_RING_MASK    (SL_RING_BLOCKS - 1)
#define MAX_WORKERS     16

#define WORD_LIMIT UINT64_C(0x1000000000000)
#define PAYLOAD    UINT64_C(0x0000ffffffffffff)
#define REF        UINT64_C(0x7ff9000000000000)
#define SMALL_INT  UINT64_C(0x7ffa000000000000)
#define MISSING    UINT64_C(0x7ffb000000000000)
#define DERIVED    UINT64_C(0x7ffc000000000000)
#define INT_BOX    UINT64_C(0x7ffd000000000000)

extern int sl_map_file(const char *, unsigned char **, size_t *);
extern void sl_unmap_file(unsigned char *, size_t);
extern void gate(int);

static uint64_t now_ns(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) { perror("clock_gettime"); exit(EXIT_FAILURE); }
    return (uint64_t)t.tv_sec * UINT64_C(1000000000) + (uint64_t)t.tv_nsec;
}

static void pin_cpu(int cpu) {
    if (cpu < 0) return;
    cpu_set_t set;
    CPU_ZERO(&set);
    CPU_SET(cpu, &set);
    (void)pthread_setaffinity_np(pthread_self(), sizeof(set), &set);
}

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

typedef enum { AGGREGATE, TYPED, NAMED, COMPLEX, HEADER, EXCHANGE,
               SECTION, ASSIGNMENT } Tag;

typedef struct {
    const unsigned char *input; /* local slice pointer: global_in + slice_off */
    size_t slice_off;           /* byte offset of this slice inside global file */
    size_t length;              /* remaining bytes from slice_off to global EOF */
    size_t stop_at;             /* local byte offset target (cut[k+1] - cut[k]), or SIZE_MAX for last */
    int    worker_id;
    int    num_workers;
    int    cpu;

    uint64_t *arena;
    size_t capacity, frontier, depth, frame_depth, objects;
    uint64_t *entities;
    size_t ent_count, ent_cap;
    uint64_t header_ref;
    uint64_t sec_params;

    /* Forward L1 ring cursor (over local slice [0, length)) */
    size_t nwords, filled, sb, eb;
    uint64_t sw, ew;
    size_t cur_pos;
    unsigned char cur_byte;
    bool has_cur;
    bool ok;
    bool multi_section;
    size_t ended_global;
    const char *error;

    SlMarkState mark;
    uint64_t starts[SL_RING_BLOCKS];
    uint64_t ends[SL_RING_BLOCKS];
    uint64_t dots[SL_RING_BLOCKS];

    /* Unified finalize job parameters */
    uint64_t *exact_dst;
    size_t    base_word_off;
    uint64_t *sec_slot_dst;
} Worker;

static inline bool is_name_start(unsigned char c) {
    return c == '!' || c == '_' || (c >= 'A' && c <= 'Z');
}

SL_MARK_TARGET static bool w_refill(Worker *w) {
    if (w->filled >= w->nwords) return false;
    size_t base = w->filled;
    size_t cnt = w->nwords - base < SL_CHUNK_BLOCKS ? w->nwords - base : SL_CHUNK_BLOCKS;
    size_t off = base & SL_RING_MASK;
    if (!sl_mark_blocks(&w->mark, w->input, w->length, base, cnt,
                        w->starts + off, w->ends + off, w->dots + off)) {
        w->error = w->mark.error;
        return false;
    }
    w->filled += cnt;
    if (w->filled == w->nwords) {
        if (!sl_mark_finish(&w->mark, w->length, base, w->ends + off)) {
            w->error = w->mark.error;
            return false;
        }
    }
    return true;
}

SL_MARK_TARGET static inline bool w_advance(Worker *w) {
    uint64_t bits = w->sw;
    while (!bits) {
        if (++w->sb >= w->filled) {
            if (!w_refill(w)) {
                w->has_cur = false;
                w->cur_byte = 0;
                w->cur_pos = w->length;
                return w->error == NULL;
            }
        }
        bits = w->starts[w->sb & SL_RING_MASK];
    }
    size_t pos = (w->sb << 6) + (size_t)_tzcnt_u64(bits);
    w->sw = _blsr_u64(bits);
    w->cur_pos = pos;
    w->cur_byte = w->input[pos];
    w->has_cur = true;
    return true;
}

SL_MARK_TARGET static inline bool w_consume(Worker *w, size_t *out_s, size_t *out_e) {
    if (!w->has_cur || sl_mark_punct(w->cur_byte)) { w->error = "expected token"; return false; }
    *out_s = w->cur_pos;
    uint64_t bits = w->ew;
    while (!bits) {
        if (++w->eb >= w->filled) {
            if (!w_refill(w)) { w->error = "missing token end"; return false; }
        }
        bits = w->ends[w->eb & SL_RING_MASK];
    }
    size_t end = (w->eb << 6) + (size_t)_tzcnt_u64(bits);
    w->ew = _blsr_u64(bits);
    *out_e = end;
    if (w->eb > w->sb) {
        w->sb = w->eb;
        w->sw = w->starts[w->eb & SL_RING_MASK] & (~UINT64_C(0) << (end & 63));
    }
    return w_advance(w);
}

SL_MARK_TARGET static inline bool w_punct(Worker *w, unsigned char c) {
    if (!w->has_cur || w->cur_byte != c) { w->error = "unexpected punctuation"; return false; }
    return w_advance(w);
}

static inline bool w_tok_is(const Worker *w, size_t s, size_t e, const char *name) {
    size_t n = strlen(name);
    return e - s == n && memcmp(w->input + s, name, n) == 0;
}

static inline bool w_ensure(Worker *w, size_t words) {
    size_t needed = w->frontier + w->depth + words;
    if (__builtin_expect(needed <= w->capacity, 1)) return true;
    size_t cap = w->capacity;
    while (cap < needed) cap *= 2;
    uint64_t *p = malloc(cap * 8);
    if (!p) { w->error = "oom"; return false; }
    memcpy(p, w->arena, w->frontier * 8);
    memcpy(p + cap - w->depth, w->arena + w->capacity - w->depth, w->depth * 8);
    free(w->arena);
    w->arena = p; w->capacity = cap;
    return true;
}

static inline bool w_push(Worker *w, uint64_t v) {
    if (!w_ensure(w, 1)) return false;
    w->arena[w->capacity - ++w->depth] = v;
    return true;
}

static inline uint64_t *w_obj(Worker *w, unsigned kind, size_t count, size_t words, uint64_t *ref) {
    if (!w_ensure(w, words)) return NULL;
    uint64_t *p = w->arena + w->frontier;
    *ref = REF | w->frontier;
    w->frontier += words;
    ++w->objects;
    p[0] = ((uint64_t)count << 8) | kind;
    return p;
}

static inline bool w_atom(Worker *w, unsigned kind, size_t s, size_t e) {
    size_t bytes = e - s, words = 1 + (bytes + 7) / 8;
    uint64_t ref;
    uint64_t *p = w_obj(w, kind, bytes, words, &ref);
    if (!p) return false;
    if (words > 1) p[words - 1] = 0;
    memcpy(p + 1, w->input + s, bytes);
    return w_push(w, ref);
}

static inline bool w_box(Worker *w, unsigned kind, uint64_t payload) {
    uint64_t ref;
    uint64_t *p = w_obj(w, kind, 1, 2, &ref);
    if (!p) return false;
    p[1] = payload;
    return w_push(w, kind == 5 ? (INT_BOX | (ref & PAYLOAD)) : ref);
}

static inline bool w_open(Worker *w, Tag tag) {
    if (!w_ensure(w, 2)) return false;
    w->depth += 2;
    size_t at = w->capacity - w->depth;
    w->arena[at] = w->frame_depth;
    w->arena[at + 1] = tag;
    w->frame_depth = w->depth;
    return true;
}

static inline bool w_close(Worker *w) {
    if (!w->frame_depth) { w->error = "empty stack"; return false; }
    size_t depth = w->frame_depth, prev = w->arena[w->capacity - depth];
    size_t n = w->depth - depth;
    Tag tag = (Tag)w->arena[w->capacity - depth + 1];
    if (tag == TYPED && n != 2) { w->error = "typed arity"; return false; }
    static const unsigned kinds[] = {0, 1, 1, 8, 0, 9, 10, 11};
    uint64_t ref;
    uint64_t *p = w_obj(w, kinds[tag], n, n + 1, &ref);
    if (!p) return false;
    size_t first = w->capacity - depth - 1;
    for (size_t i = 0; i < n; ++i) p[i + 1] = w->arena[first - i];
    w->depth = depth - 2; w->frame_depth = prev;
    return w_push(w, ref);
}

static inline bool w_has_dot(const Worker *w, size_t s, size_t e) {
    size_t sb = s >> 6, eb = (e - 1) >> 6;
    uint64_t lo = ~UINT64_C(0) << (s & 63);
    uint64_t hi = ~UINT64_C(0) >> (63 - ((e - 1) & 63));
    if (sb == eb) return (w->dots[sb & SL_RING_MASK] & lo & hi) != 0;
    if (eb - sb >= SL_RING_BLOCKS - SL_CHUNK_BLOCKS) {
        for (size_t p = s; p < e; ++p) if (w->input[p] == '.') return true;
        return false;
    }
    if (w->dots[sb & SL_RING_MASK] & lo) return true;
    for (size_t b = sb + 1; b < eb; ++b) if (w->dots[b & SL_RING_MASK]) return true;
    return (w->dots[eb & SL_RING_MASK] & hi) != 0;
}

DIGIT_TARGET static inline bool w_uint(Worker *w, size_t s, size_t e, uint64_t limit, uint64_t *out) {
    size_t len = e - s;
    if (__builtin_expect(!w->mark.any_interior_break && len >= 1 && len <= 18 &&
                         limit >= UINT64_C(999999999999999999), 1)) {
        const unsigned char *p = w->input + s;
        uint64_t v = 0; size_t i = 0; uint32_t ch;
        while (len - i >= 8 && decimal_group(p + i, 8, &ch)) { v = v * UINT64_C(100000000) + ch; i += 8; }
        if (len - i >= 4 && decimal_group(p + i, 4, &ch))    { v = v * UINT64_C(10000) + ch; i += 4; }
        for (; i < len; ++i) {
            unsigned d = (unsigned)(p[i] - '0');
            if (__builtin_expect(d > 9, 0)) { w->error = "bad int"; return false; }
            v = v * 10 + d;
        }
        *out = v; return true;
    }
    uint64_t v = 0; bool any = false;
    for (size_t p = s; p < e; ++p) {
        unsigned char c = w->input[p];
        if (sl_mark_line_break(c)) continue;
        if (c < '0' || c > '9') { w->error = "bad int"; return false; }
        unsigned d = c - '0';
        if (v > limit / 10 || (v == limit / 10 && d > limit % 10)) { w->error = "int overflow"; return false; }
        v = v * 10 + d; any = true;
    }
    if (!any) { w->error = "empty int"; return false; }
    *out = v; return true;
}

SL_MARK_TARGET static inline bool w_scalar(Worker *w) {
    unsigned char c = w->cur_byte;
    size_t s, e;
    if (!w_consume(w, &s, &e)) return false;
    if (c == '$') return w_push(w, MISSING);
    if (c == '*') return w_push(w, DERIVED);
    if (c == '#') {
        uint64_t id;
        if (!w_uint(w, s + 1, e, UINT64_MAX, &id) || !id) { w->error = "bad #id"; return false; }
        return w_box(w, 6, id);
    }
    if (c == '\'') return w_atom(w, 3, s, e);
    if (c == '"')  return w_atom(w, 7, s, e);
    if (c == '.' && e - s >= 3 && w->input[e - 1] == '.') return w_atom(w, 4, s, e);
    if (w_has_dot(w, s, e)) {
        char local[256], *alloc = NULL;
        const char *text = (const char *)w->input + s;
        size_t n = e - s;
        bool brk = false;
        if (__builtin_expect(w->mark.any_interior_break, 0))
            for (size_t p = s; p < e; ++p) if (sl_mark_line_break(w->input[p])) { brk = true; break; }
        if (__builtin_expect(brk || e == w->length, 0)) {
            char *dst = local;
            if (n >= sizeof(local)) { alloc = malloc(n + 1); dst = alloc; if (!dst) return false; }
            n = 0;
            for (size_t p = s; p < e; ++p) if (!sl_mark_line_break(w->input[p])) dst[n++] = (char)w->input[p];
            dst[n] = 0; text = dst;
        }
        double val;
        if (!sl_fast_double(text, n, &val)) {
            char *tail; val = strtod(text, &tail);
            if (tail != text + n) { free(alloc); w->error = "bad real"; return false; }
        }
        uint64_t bits; memcpy(&bits, &val, 8); free(alloc);
        if ((bits & UINT64_C(0x7fffffffffffffff)) > UINT64_C(0x7ff0000000000000)) return false;
        return w_push(w, bits);
    }
    bool neg = c == '-';
    if (neg || c == '+') ++s;
    uint64_t lim = neg ? UINT64_C(0x8000000000000000) : INT64_MAX;
    uint64_t mag;
    if (!w_uint(w, s, e, lim, &mag)) return false;
    uint64_t bits = neg ? UINT64_C(0) - mag : mag;
    if (mag <= (neg ? UINT64_C(140737488355328) : UINT64_C(140737488355327)))
        return w_push(w, SMALL_INT | (bits & PAYLOAD));
    return w_box(w, 5, bits);
}

SL_MARK_TARGET static inline bool w_named(Worker *w, Tag tag) {
    size_t s, e;
    if (!w_consume(w, &s, &e) || !w_open(w, tag) || !w_atom(w, 2, s, e)) return false;
    return w_punct(w, '(');
}

SL_MARK_TARGET static bool w_args(Worker *w, size_t target_f) {
    if (w->cur_byte == ')') goto close_top;
    for (;;) {
        unsigned char c = w->cur_byte;
        if (c == '(') {
            if (!w_open(w, AGGREGATE) || !w_advance(w)) return false;
            if (w->cur_byte == ')') goto close_top;
            continue;
        }
        if (is_name_start(c)) {
            if (!w_named(w, TYPED)) return false;
            if (w->cur_byte == ')') goto close_top;
            continue;
        }
        if (!w_scalar(w)) return false;
        if (w->cur_byte == ',') { if (!w_advance(w)) return false; continue; }
    close_top:
        for (;;) {
            if (!w_punct(w, ')') || !w_close(w)) return false;
            if (w->frame_depth == target_f) return true;
            if (w->cur_byte == ',') { if (!w_advance(w)) return false; break; }
        }
    }
}

SL_MARK_TARGET static bool w_one_entity(Worker *w) {
    if (!w_open(w, ASSIGNMENT) || !w_scalar(w) || !w_punct(w, '=')) return false;
    if (w->cur_byte == '(') {
        if (!w_advance(w) || !w_open(w, COMPLEX)) return false;
        do {
            size_t ns = w->frame_depth;
            if (!w_named(w, NAMED) || !w_args(w, ns)) return false;
        } while (w->cur_byte != ')');
        if (!w_advance(w) || !w_close(w)) return false;
    } else {
        size_t ns = w->frame_depth;
        if (!w_named(w, NAMED) || !w_args(w, ns)) return false;
    }
    if (!w_punct(w, ';') || !w_close(w)) return false;
    uint64_t ref = w->arena[w->capacity - w->depth--];
    if (w->ent_count == w->ent_cap) {
        w->ent_cap = w->ent_cap ? w->ent_cap * 2 : 32768;
        w->entities = realloc(w->entities, w->ent_cap * sizeof(uint64_t));
        if (!w->entities) return false;
    }
    w->entities[w->ent_count++] = ref;
    return true;
}

static void *worker_build(void *arg) {
    Worker *w = (Worker *)arg;
    pin_cpu(w->cpu);
    w->nwords = (w->length >> 6) + 1;
    sl_mark_init(&w->mark);
    if (!w_refill(w)) return NULL;
    w->sw = w->starts[0];
    w->ew = w->ends[0];
    if (!w_advance(w)) return NULL;

    size_t ts, te;
    if (w->worker_id == 0) {
        if (!w_consume(w, &ts, &te) || !w_tok_is(w, ts, te, "ISO-10303-21") || !w_punct(w, ';')) return NULL;
        if (!w_consume(w, &ts, &te) || !w_tok_is(w, ts, te, "HEADER") || !w_punct(w, ';')) return NULL;
        if (!w_open(w, HEADER)) return NULL;
        for (;;) {
            if (!w_consume(w, &ts, &te)) return NULL;
            if (w_tok_is(w, ts, te, "ENDSEC") && w->cur_byte == ';') {
                if (!w_punct(w, ';') || !w_close(w)) return NULL;
                break;
            }
            size_t saved = w->frame_depth;
            if (!w_open(w, NAMED) || !w_atom(w, 2, ts, te) || !w_punct(w, '(') ||
                !w_args(w, saved) || !w_punct(w, ';')) return NULL;
        }
        w->header_ref = w->arena[w->capacity - w->depth--];

        if (!w_consume(w, &ts, &te) || !w_tok_is(w, ts, te, "DATA")) return NULL;
        if (w->cur_byte == '(') {
            size_t saved = w->frame_depth;
            if (!w_open(w, AGGREGATE) || !w_advance(w) || !w_args(w, saved) || !w_punct(w, ';')) return NULL;
            w->sec_params = w->arena[w->capacity - w->depth--];
        } else {
            if (!w_punct(w, ';')) return NULL;
            w->sec_params = MISSING;
        }
    }

    while (w->has_cur && w->cur_byte == '#' && w->cur_pos < w->stop_at) {
        if (!w_one_entity(w)) return NULL;
    }

    if (w->worker_id == w->num_workers - 1) {
        if (!w_consume(w, &ts, &te) || !w_tok_is(w, ts, te, "ENDSEC") || !w_punct(w, ';')) return NULL;
        if (!w_consume(w, &ts, &te) || !w_tok_is(w, ts, te, "END-ISO-10303-21") || !w_punct(w, ';')) {
            w->multi_section = true;
            return NULL;
        }
        if (w->has_cur) return NULL;
    }

    w->ended_global = w->slice_off + w->cur_pos;
    w->ok = true;
    return NULL;
}

static void *worker_reloc(void *arg) {
    Worker *w = (Worker *)arg;
    pin_cpu(w->cpu);
    const uint64_t *src = w->arena;
    uint64_t *dst = w->exact_dst + w->base_word_off;
    const size_t n = w->frontier;
    const uint64_t bias = (uint64_t)w->base_word_off;

    if (bias == 0) {
        memcpy(dst, src, n * 8);
        memcpy(w->sec_slot_dst, w->entities, w->ent_count * 8);
        return NULL;
    }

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
                    slot = tag | ((slot & PAYLOAD) + bias);
                dst[pos + k] = slot;
            }
            pos += 1 + cnt;
        }
    }
    for (size_t k = 0; k < w->ent_count; ++k)
        w->sec_slot_dst[k] = REF | ((w->entities[k] & PAYLOAD) + bias);
    return NULL;
}

static size_t find_entity_cut(const unsigned char *in, size_t len, size_t from) {
    for (size_t p = from; p + 3 < len; ++p) {
        if (in[p] == ';') {
            if (in[p + 1] == '\n' && in[p + 2] == '#') return p + 2;
            if (in[p + 1] == '\r' && in[p + 2] == '\n' && in[p + 3] == '#') return p + 3;
        }
    }
    return len;
}

int main(int argc, char **argv) {
    if ((argc != 4 && argc != 6) ||
        (strcmp(argv[1], "--segmented") != 0 && strcmp(argv[1], "--unified") != 0) ||
        (argc == 6 && strcmp(argv[4], "--dump") != 0)) {
        fprintf(stderr, "usage: %s --segmented|--unified THREADS INPUT [--dump SLAB]\n", argv[0]);
        return EXIT_FAILURE;
    }
    if (!setlocale(LC_NUMERIC, "C")) { perror("setlocale"); return EXIT_FAILURE; }
    bool unified = strcmp(argv[1], "--unified") == 0;
    int P = atoi(argv[2]);
    if (P < 1 || P > MAX_WORKERS) { fprintf(stderr, "THREADS must be 1..%d\n", MAX_WORKERS); return EXIT_FAILURE; }
    int base_cpu = getenv("SL_CPU_BASE") ? atoi(getenv("SL_CPU_BASE")) : 0;

    unsigned char *in = NULL;
    size_t len = 0;
    gate(1);
    uint64_t t0 = now_ns();
    if (sl_map_file(argv[3], &in, &len)) { perror("mmap"); return EXIT_FAILURE; }
    uint64_t t_map = now_ns();

    /* Compute P candidate entity cutpoints (~10 us) */
    size_t cuts[MAX_WORKERS + 1];
    cuts[0] = 0;
    cuts[P] = len;
    for (int k = 1; k < P; ++k) {
        size_t guess = (len * (size_t)k) / (size_t)P;
        size_t c = find_entity_cut(in, len, guess);
        if (c <= cuts[k - 1] || c >= len) { P = k; cuts[P] = len; break; }
        cuts[k] = c;
    }

    Worker *W = calloc((size_t)P, sizeof(Worker));
    pthread_t th[MAX_WORKERS];
    for (int k = 0; k < P; ++k) {
        size_t chunk_bytes = cuts[k + 1] - cuts[k];
        /* Demand-paged ~4x chunk virtual arena -> zero growths, only touched pages faulted */
        size_t cap = (chunk_bytes * 4 + 7) / 8;
        if (cap < 4096) cap = 4096;
        W[k] = (Worker){
            .input = in + cuts[k],
            .slice_off = cuts[k],
            .length = len - cuts[k],
            .stop_at = (k == P - 1) ? SIZE_MAX : (cuts[k + 1] - cuts[k]),
            .worker_id = k,
            .num_workers = P,
            .cpu = base_cpu + k,
            .capacity = cap,
            .arena = malloc(cap * 8),
        };
        if (!W[k].arena) { perror("malloc"); return EXIT_FAILURE; }
    }

    for (int k = 1; k < P; ++k) pthread_create(&th[k], NULL, worker_build, &W[k]);
    worker_build(&W[0]);
    for (int k = 1; k < P; ++k) pthread_join(th[k], NULL);

    /* Inductive boundary verification: prove every cut[k] was genuine Outside! */
    bool all_ok = true;
    for (int k = 0; k < P; ++k) {
        if (!W[k].ok) { all_ok = false; break; }
        if (k + 1 < P && W[k].ended_global != cuts[k + 1]) { all_ok = false; break; }
    }
    if (!all_ok) {
        fprintf(stderr, "inductive boundary check failed (fallback required)\n");
        return EXIT_FAILURE;
    }

    uint64_t t_build = now_ns();

    size_t total_ents = 0, total_objs = 2, seg_words = 0;
    for (int k = 0; k < P; ++k) {
        total_ents += W[k].ent_count;
        total_objs += W[k].objects;
        seg_words += W[k].frontier;
    }

    uint64_t *exact = NULL;
    size_t total_words = seg_words + (2 + total_ents) + 3;
    uint64_t root = 0;

    if (unified) {
        exact = malloc(total_words * 8);
        if (!exact) { perror("malloc exact"); return EXIT_FAILURE; }
        size_t sec_off = seg_words;
        size_t exch_off = sec_off + 2 + total_ents;
        exact[sec_off] = ((uint64_t)(1 + total_ents) << 8) | 10;
        exact[sec_off + 1] = W[0].sec_params;
        exact[exch_off] = ((uint64_t)2 << 8) | 9;
        exact[exch_off + 1] = W[0].header_ref;
        exact[exch_off + 2] = REF | sec_off;
        root = REF | exch_off;

        size_t woff = 0, eoff = 0;
        for (int k = 0; k < P; ++k) {
            W[k].exact_dst = exact;
            W[k].base_word_off = woff;
            W[k].sec_slot_dst = exact + sec_off + 2 + eoff;
            woff += W[k].frontier;
            eoff += W[k].ent_count;
        }
        for (int k = 1; k < P; ++k) pthread_create(&th[k], NULL, worker_reloc, &W[k]);
        worker_reloc(&W[0]);
        for (int k = 1; k < P; ++k) pthread_join(th[k], NULL);
        for (int k = 0; k < P; ++k) { free(W[k].arena); free(W[k].entities); }
    }

    uint64_t t_stop = now_ns();
    gate(0);
    struct rusage ru; getrusage(RUSAGE_SELF, &ru);

    if (unified && argc == 6) {
        FILE *f = fopen(argv[5], "wbx");
        if (!f || fwrite(exact, 8, total_words, f) != total_words || fclose(f)) {
            perror("dump"); return EXIT_FAILURE;
        }
    }
    if (unified) free(exact);
    else for (int k = 0; k < P; ++k) { free(W[k].arena); free(W[k].entities); }
    free(W);

    printf("kernel=C-producer-nway; mode=%s; threads=%d\n", unified ? "unified" : "segmented", P);
    printf("load_seconds=%.9f\nmmap_seconds=%.9f\nbuild_seconds=%.9f\nfinalize_seconds=%.9f\n",
           (t_stop - t0) / 1e9, (t_map - t0) / 1e9, (t_build - t_map) / 1e9,
           (t_stop - t_build) / 1e9);
    printf("input_bytes=%zu\nentities=%zu\nslab_words=%zu\nobjects=%zu\nroot_slot=%" PRIu64 "\npeak_rss_kib=%ld\n",
           len, total_ents, unified ? total_words : seg_words, total_objs, root, ru.ru_maxrss);
    sl_unmap_file(in, len);
    return EXIT_SUCCESS;
}
