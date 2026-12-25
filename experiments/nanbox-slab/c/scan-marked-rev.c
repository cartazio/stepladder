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

extern int sl_map_file(const char *, unsigned char **, size_t *);
extern void sl_unmap_file(unsigned char *, size_t);
extern void gate(int);

static uint64_t now_ns(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) { perror("clock_gettime"); exit(EXIT_FAILURE); }
    return (uint64_t)t.tv_sec * UINT64_C(1000000000) + (uint64_t)t.tv_nsec;
}

typedef enum { AGGREGATE, TYPED, NAMED, COMPLEX, HEADER, EXCHANGE,
               SECTION, ASSIGNMENT } Tag;

typedef struct {
    const unsigned char *input;
    size_t length;
    size_t entities;
    size_t total_words;

    /* Reverse bitmask cursor (scanning high -> low with _lzcnt_u64) */
    size_t nblocks;      /* (length + 63) >> 6 (at least 1 for len > 0) */
    size_t low_filled;   /* lowest block index currently marked */
    size_t hb, sb;       /* current block index for rheads, rstarts */
    uint64_t hw, sw;     /* current words for rheads, rstarts */
    size_t cur_pos;      /* byte position of current head (punct or end-1) */
    unsigned char cur_byte;
    bool has_cur;
    bool recover_mode;
    const char *error;
    size_t error_pos;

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
} RevScan;

static inline size_t rslot(size_t b) {
#if WHOLE_FILE
    return b;
#else
    return b & SL_RING_MASK;
#endif
}

static bool rev_fail(RevScan *s, const char *reason) {
    s->error = reason;
    s->error_pos = s->cur_pos;
    if (!s->recover_mode) {
        fprintf(stderr, "byte %zu: %s\n", s->cur_pos, reason);
        exit(EXIT_FAILURE);
    }
    return false;
}

SL_MARK_TARGET static bool refill_rev(RevScan *s) {
#if WHOLE_FILE
    (void)s;
    return false;
#else
    if (s->low_filled == 0) return false;
    size_t cnt = s->low_filled < SL_CHUNK_BLOCKS ? s->low_filled : SL_CHUNK_BLOCKS;
    size_t first = s->low_filled - cnt;
    /* Note: since SL_CHUNK_BLOCKS divides SL_RING_BLOCKS, align chunks on
     * SL_CHUNK_BLOCKS boundaries when possible, or fill slot-by-slot if
     * first + cnt wraps across SL_RING_BLOCKS. */
    size_t off = first & SL_RING_MASK;
    if (off + cnt <= SL_RING_BLOCKS) {
        if (!sl_mark_blocks_rev(&s->mark, s->input, s->length, first, cnt,
                                s->rheads + off, s->rstarts + off, s->dots + off)) {
            s->error = s->mark.error;
            s->error_pos = s->mark.error_pos;
            return false;
        }
    } else {
        size_t part2 = (off + cnt) - SL_RING_BLOCKS;
        size_t part1 = cnt - part2;
        /* Mark higher blocks [first + part1 .. first + cnt) FIRST (reverse order!) */
        if (!sl_mark_blocks_rev(&s->mark, s->input, s->length, first + part1, part2,
                                s->rheads, s->rstarts, s->dots)) {
            s->error = s->mark.error;
            s->error_pos = s->mark.error_pos;
            return false;
        }
        if (!sl_mark_blocks_rev(&s->mark, s->input, s->length, first, part1,
                                s->rheads + off, s->rstarts + off, s->dots + off)) {
            s->error = s->mark.error;
            s->error_pos = s->mark.error_pos;
            return false;
        }
    }
    s->low_filled = first;
    return true;
#endif
}

/* Pop highest set bit from w using hardware LZCNT (63 - lzcnt). */
SL_MARK_TARGET static inline unsigned pop_high_bit(uint64_t *w) {
    unsigned bit = 63u - (unsigned)__builtin_clzll(*w);
    *w ^= UINT64_C(1) << bit;
    return bit;
}

SL_MARK_TARGET static inline bool rev_advance(RevScan *s) {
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
            if (!refill_rev(s)) {
                s->has_cur = false;
                s->cur_byte = 0;
                return false;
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
    return true;
}

/* Consume a non-punctuation token going right-to-left: returns [start, end). */
SL_MARK_TARGET static inline bool rev_consume_token(RevScan *s, size_t *out_start, size_t *out_end) {
    if (!s->has_cur) return rev_fail(s, "unexpected start of input");
    if (sl_mark_punct(s->cur_byte)) return rev_fail(s, "expected token");
    size_t end = s->cur_pos + 1;

    uint64_t w = s->sw;
    while (!w) {
        if (s->sb == 0) return rev_fail(s, "missing token start");
        --s->sb;
        if (s->sb < s->low_filled) {
            if (!refill_rev(s)) return false;
        }
        w = s->rstarts[rslot(s->sb)];
    }
    unsigned bit = pop_high_bit(&w);
    s->sw = w;
    size_t start = (s->sb << 6) + bit;
    *out_start = start;
    *out_end = end;

    /* Keep hb synchronized with sb across multi-block tokens (exact mirror of forward!). */
    if (s->sb < s->hb) {
        s->hb = s->sb;
        unsigned low_bits = (unsigned)(start & 63);
        uint64_t mask = low_bits ? ((UINT64_C(1) << low_bits) - 1) : UINT64_C(0);
        s->hw = s->rheads[rslot(s->sb)] & mask;
    }
    return rev_advance(s);
}

SL_MARK_TARGET static inline bool rev_punct(RevScan *s, unsigned char c) {
    if (!s->has_cur || s->cur_byte != c) return rev_fail(s, "unexpected punctuation");
    return rev_advance(s);
}

static inline bool rev_has_dot(const RevScan *s, size_t start, size_t end) {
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

static inline bool rev_is_name_start(unsigned char c) {
    return c == '!' || c == '_' || (c >= 'A' && c <= 'Z');
}

static inline size_t rev_atom_words(size_t bytes) {
    return 1 + (bytes + 7) / 8;
}

static inline bool rev_token_is(const RevScan *s, size_t start, size_t end, const char *name) {
    size_t n = strlen(name);
    return end - start == n && memcmp(s->input + start, name, n) == 0;
}

static bool rev_init_cursor(RevScan *s) {
    if (s->length == 0) {
        s->has_cur = false;
        return true;
    }
    s->nblocks = (s->length + 63) >> 6;
    sl_rev_mark_init(&s->mark);
#if WHOLE_FILE
    s->rheads  = malloc(s->nblocks * sizeof(uint64_t));
    s->rstarts = malloc(s->nblocks * sizeof(uint64_t));
    s->dots    = malloc(s->nblocks * sizeof(uint64_t));
    if (!s->rheads || !s->rstarts || !s->dots) { perror("malloc"); exit(EXIT_FAILURE); }
    if (!sl_mark_blocks_rev(&s->mark, s->input, s->length, 0, s->nblocks,
                            s->rheads, s->rstarts, s->dots)) {
        s->error = s->mark.error;
        s->error_pos = s->mark.error_pos;
        return false;
    }
    s->low_filled = 0;
#else
    s->low_filled = s->nblocks;
    if (!refill_rev(s)) return false;
#endif
    s->hb = s->nblocks - 1;
    s->sb = s->nblocks - 1;
    s->hw = s->rheads[rslot(s->hb)];
    s->sw = s->rstarts[rslot(s->sb)];
    return rev_advance(s);
}

/* Size one scalar token [start, end) (already consumed). */
static size_t rev_size_scalar(const RevScan *s, size_t start, size_t end) {
    unsigned char c = s->input[start];
    if (c == '$' || c == '*') return 0;
    if (c == '#') return 2;
    if (c == '\'' || c == '"' || (c == '.' && end - start >= 3 && s->input[end - 1] == '.'))
        return rev_atom_words(end - start);
    if (c == '.') return 0; /* real like .5 */
    bool real = rev_has_dot(s, start, end);
    if (real || end - start < 15) return 0;
    const unsigned char *bound = (const unsigned char *)
        (c == '-' ? "140737488355328" : "140737488355327");
    size_t p = start + (c == '+' || c == '-' ? 1 : 0);
    unsigned digits = 0;
    int order = 0;
    for (; p < end; ++p) {
        unsigned char ch = s->input[p];
        if (ch >= '0' && ch <= '9' && (digits || ch != '0')) {
            if (digits < 15 && !order) order = (ch > bound[digits]) - (ch < bound[digits]);
            if (digits < 16) ++digits;
        }
    }
    return (digits > 15 || (digits == 15 && order > 0)) ? 2 : 0;
}

/* Parse a parenthesized argument list right-to-left: ')' [val (',' val)*] '('
 * Returns true on success and adds object payload words to s->total_words;
 * sets *out_arity to the number of arguments inside the parentheses. */
SL_MARK_TARGET static bool rev_parse_arglist(RevScan *s, size_t *out_arity) {
    if (!rev_punct(s, ')')) return false;
    size_t arity = 0;
    if (s->has_cur && s->cur_byte == '(') {
        if (!rev_advance(s)) return false;
        *out_arity = 0;
        return true;
    }
    for (;;) {
        if (!s->has_cur) return rev_fail(s, "unexpected start inside arglist");
        if (s->cur_byte == ')') {
            /* Either a nested AGGREGATE (...) or a TYPED value NAME(arg)! */
            size_t inner_arity = 0;
            if (!rev_parse_arglist(s, &inner_arity)) return false;
            if (s->has_cur && !sl_mark_punct(s->cur_byte)) {
                /* Token immediately to the left of '(' -> TYPED value NAME(arg)! */
                size_t nstart, nend;
                if (!rev_consume_token(s, &nstart, &nend)) return false;
                if (!rev_is_name_start(s->input[nstart]))
                    return rev_fail(s, "invalid typed value name");
                if (inner_arity != 1)
                    return rev_fail(s, "typed value needs one argument");
                s->total_words += rev_atom_words(nend - nstart) + 3; /* atom + TYPED(2) header+2 slots */
            } else {
                /* Plain AGGREGATE */
                s->total_words += 1 + inner_arity;
            }
        } else {
            size_t tstart, tend;
            if (!rev_consume_token(s, &tstart, &tend)) return false;
            s->total_words += rev_size_scalar(s, tstart, tend);
        }
        ++arity;
        if (!s->has_cur) return rev_fail(s, "unclosed arglist");
        if (s->cur_byte == ',') {
            if (!rev_advance(s)) return false;
            continue;
        }
        if (s->cur_byte == '(') {
            if (!rev_advance(s)) return false;
            *out_arity = arity;
            return true;
        }
        return rev_fail(s, "expected ',' or '('");
    }
}

/* Parse a NAMED record right-to-left: ')' args '(' NAME */
SL_MARK_TARGET static bool rev_parse_named(RevScan *s) {
    size_t arity = 0;
    if (!rev_parse_arglist(s, &arity)) return false;
    size_t nstart, nend;
    if (!rev_consume_token(s, &nstart, &nend)) return false;
    s->total_words += rev_atom_words(nend - nstart) + (1 + 1 + arity);
    return true;
}

/* Parse one DATA entity assignment right-to-left:
 *   ';' (NAMED | '(' NAMED+ ')') '=' '#'id
 * Returns true on success and stores the starting byte of '#id' in *out_entity_start. */
SL_MARK_TARGET static bool rev_parse_assignment(RevScan *s, size_t *out_entity_start) {
    if (!rev_punct(s, ';')) return false;
    if (!s->has_cur || s->cur_byte != ')') return rev_fail(s, "expected ')' closing record");

    /* Look inside ')' to distinguish simple NAME(...) vs complex (NAME(...) ...):
     * Parse the rightmost arglist ')...(' and see what is to its left! */
    /*Wait: in complex (A(1) B(2)), after outer ')' is inner ')' of B(2), NOT an arglist of outer!
     * Check: if we parse rev_parse_arglist on outer ')' of (A(1) B(2)), inner B(2)
     * has no ',' after B — it has ')' of A(1)!
     * So handle complex directly: consume outer ')'; if next is ')' we check if
     * it's complex vs simple whose last arg is an aggregate/typed!
     * Actually even simpler: consume outer ')'; if inner ')' parses a NAMED whose
     * left neighbour is ')' or '(' followed by '=', it's COMPLEX! */
    if (!rev_advance(s)) return false; /* consumed outer ')' */

    /* Empty simple record NAME() */
    if (s->has_cur && s->cur_byte == '(') {
        if (!rev_advance(s)) return false;
        size_t nstart, nend;
        if (!rev_consume_token(s, &nstart, &nend)) return false;
        s->total_words += rev_atom_words(nend - nstart) + 2; /* header + name */
        goto expect_eq;
    }

    size_t arity = 0;
    for (;;) {
        if (!s->has_cur) return rev_fail(s, "unexpected start in record");
        if (s->cur_byte == ')') {
            size_t inner_arity = 0;
            if (!rev_parse_arglist(s, &inner_arity)) return false;
            if (s->has_cur && !sl_mark_punct(s->cur_byte)) {
                size_t nstart, nend;
                if (!rev_consume_token(s, &nstart, &nend)) return false;
                if (!rev_is_name_start(s->input[nstart]))
                    return rev_fail(s, "invalid name");
                /* Distinguish COMPLEX component vs TYPED argument!
                 * In COMPLEX: left of NAME is ')' (another component) OR '(' followed by '='!
                 * In TYPED:   left of NAME is ',' OR '(' followed by outer record NAME! */
                if (arity == 0 && s->has_cur && s->cur_byte == ')') {
                    /* Definitely COMPLEX with >= 2 components! */
                    size_t comp_count = 1;
                    s->total_words += rev_atom_words(nend - nstart) + (2 + inner_arity);
                    while (s->has_cur && s->cur_byte == ')') {
                        if (!rev_parse_named(s)) return false;
                        ++comp_count;
                    }
                    if (!rev_punct(s, '(')) return false;
                    s->total_words += 1 + comp_count; /* COMPLEX object */
                    goto expect_eq;
                }
                if (arity == 0 && s->has_cur && s->cur_byte == '(') {
                    /* Could be 1-component COMPLEX `(A(...))` OR simple `FOO(TYPED(x))`! */
                    if (!rev_advance(s)) return false;
                    if (s->has_cur && s->cur_byte == '=') {
                        /* 1-component COMPLEX */
                        s->total_words += rev_atom_words(nend - nstart) + (2 + inner_arity) + 2;
                        goto expect_eq;
                    }
                    /* Simple record `FOO(TYPED(x))`! */
                    if (inner_arity != 1) return rev_fail(s, "typed value needs one argument");
                    s->total_words += rev_atom_words(nend - nstart) + 3;
                    size_t onstart, onend;
                    if (!rev_consume_token(s, &onstart, &onend)) return false;
                    s->total_words += rev_atom_words(onend - onstart) + 3; /* header + name + 1 arg */
                    goto expect_eq;
                }
                /* Normal TYPED argument inside simple record */
                if (inner_arity != 1) return rev_fail(s, "typed value needs one argument");
                s->total_words += rev_atom_words(nend - nstart) + 3;
            } else {
                s->total_words += 1 + inner_arity;
            }
        } else {
            size_t tstart, tend;
            if (!rev_consume_token(s, &tstart, &tend)) return false;
            s->total_words += rev_size_scalar(s, tstart, tend);
        }
        ++arity;
        if (!s->has_cur) return rev_fail(s, "unclosed record");
        if (s->cur_byte == ',') {
            if (!rev_advance(s)) return false;
            continue;
        }
        if (s->cur_byte == '(') {
            if (!rev_advance(s)) return false;
            size_t nstart, nend;
            if (!rev_consume_token(s, &nstart, &nend)) return false;
            s->total_words += rev_atom_words(nend - nstart) + (2 + arity);
            goto expect_eq;
        }
        return rev_fail(s, "expected ',' or '(' in record");
    }

expect_eq:
    if (!rev_punct(s, '=')) return false;
    size_t id_start, id_end;
    if (!rev_consume_token(s, &id_start, &id_end)) return false;
    if (s->input[id_start] != '#') return rev_fail(s, "expected '#' entity id");
    s->total_words += 2 + 3; /* boxed #id (2 words) + ASSIGNMENT object (header + id + rec = 3 words) */
    ++s->entities;
    if (out_entity_start) *out_entity_start = id_start;
    return true;
}

/* Full back-to-front STEP file sizing scan (from END-ISO-10303-21; to ISO-10303-21;). */
SL_MARK_TARGET static bool rev_scan_full(RevScan *s) {
    if (!rev_init_cursor(s)) return false;

    /* END-ISO-10303-21 ; */
    if (!rev_punct(s, ';')) return false;
    size_t tstart, tend;
    if (!rev_consume_token(s, &tstart, &tend)) return false;
    if (!rev_token_is(s, tstart, tend, "END-ISO-10303-21"))
        return rev_fail(s, "expected END-ISO-10303-21");

    size_t section_count = 0;
    /* One or more DATA sections in reverse, followed by HEADER section! */
    for (;;) {
        if (!rev_punct(s, ';')) return false;
        if (!rev_consume_token(s, &tstart, &tend)) return false;
        if (!rev_token_is(s, tstart, tend, "ENDSEC"))
            return rev_fail(s, "expected ENDSEC");

        /* Peek right-to-left: after ';' is either:
         *   - a DATA entity ending in ')' (followed eventually by '#id='), OR
         *   - a HEADER entity ending in ')' (followed by ';', NOT '='), OR
         *   - empty DATA/HEADER section (`DATA;` or `HEADER;`)! */
        size_t sec_entities = 0;
        bool is_header = false;
        for (;;) {
            if (!rev_punct(s, ';')) return false;
            if (!s->has_cur) return rev_fail(s, "unexpected start of file");
            if (s->cur_byte != ')') {
                /* Must be DATA or HEADER keyword (or DATA(...))! */
                if (!rev_consume_token(s, &tstart, &tend)) return false;
                if (rev_token_is(s, tstart, tend, "DATA")) {
                    s->total_words += 1 + 1 + sec_entities; /* SECTION(missing_params + entities) */
                    ++section_count;
                    break;
                }
                if (rev_token_is(s, tstart, tend, "HEADER")) {
                    if (section_count == 0) return rev_fail(s, "missing DATA section");
                    s->total_words += 1 + sec_entities; /* HEADER aggregate */
                    is_header = true;
                    break;
                }
                return rev_fail(s, "expected DATA or HEADER");
            }

            /* Saw ')' before ';': could be DATA(params); OR a DATA assignment OR a HEADER entity!
             * Parse one record/arglist and inspect what's to its left! */
            /* Save cur state? No need — check if we're in a DATA section or HEADER!
             * Actually: in HEADER, every entity is NAME(...); with NO '=' before NAME!
             * In DATA, every entity is #id = ...; WITH '='!
             * And DATA(params); has 'DATA' immediately before '('!
             * Let's parse the ')'...group and check the token to the left! */
            /* Re-push virtual ';' by handling ')' directly: */
            size_t arity = 0;
            if (!rev_advance(s)) return false; /* consumed ')' */
            if (s->has_cur && s->cur_byte == '(') {
                if (!rev_advance(s)) return false;
                size_t nstart, nend;
                if (!rev_consume_token(s, &nstart, &nend)) return false;
                if (rev_token_is(s, nstart, nend, "DATA")) {
                    s->total_words += 1 + (1 + 1 + sec_entities); /* empty params AGG(0) + SECTION */
                    ++section_count;
                    break;
                }
                s->total_words += rev_atom_words(nend - nstart) + 2;
                if (s->has_cur && s->cur_byte == '=') {
                    if (!rev_advance(s)) return false;
                    size_t id_s, id_e;
                    if (!rev_consume_token(s, &id_s, &id_e)) return false;
                    if (s->input[id_s] != '#') return rev_fail(s, "expected #id");
                    s->total_words += 2 + 3;
                    ++s->entities;
                }
                ++sec_entities;
                continue;
            }
            bool was_complex = false;
            for (;;) {
                if (!s->has_cur) return rev_fail(s, "unexpected start in entity");
                if (s->cur_byte == ')') {
                    size_t inner_arity = 0;
                    if (!rev_parse_arglist(s, &inner_arity)) return false;
                    if (s->has_cur && !sl_mark_punct(s->cur_byte)) {
                        size_t nstart, nend;
                        if (!rev_consume_token(s, &nstart, &nend)) return false;
                        if (!rev_is_name_start(s->input[nstart]))
                            return rev_fail(s, "invalid name");
                        if (arity == 0 && s->has_cur && s->cur_byte == ')') {
                            size_t comp_count = 1;
                            s->total_words += rev_atom_words(nend - nstart) + (2 + inner_arity);
                            while (s->has_cur && s->cur_byte == ')') {
                                if (!rev_parse_named(s)) return false;
                                ++comp_count;
                            }
                            if (!rev_punct(s, '(')) return false;
                            s->total_words += 1 + comp_count;
                            was_complex = true;
                            break;
                        }
                        if (arity == 0 && s->has_cur && s->cur_byte == '(') {
                            if (!rev_advance(s)) return false;
                            if (s->has_cur && s->cur_byte == '=') {
                                s->total_words += rev_atom_words(nend - nstart) + (2 + inner_arity) + 2;
                                was_complex = true;
                                break;
                            }
                            if (inner_arity != 1) return rev_fail(s, "typed value needs one argument");
                            s->total_words += rev_atom_words(nend - nstart) + 3;
                            size_t onstart, onend;
                            if (!rev_consume_token(s, &onstart, &onend)) return false;
                            s->total_words += rev_atom_words(onend - onstart) + 3;
                            goto check_eq_or_header;
                        }
                        if (inner_arity != 1) return rev_fail(s, "typed value needs one argument");
                        s->total_words += rev_atom_words(nend - nstart) + 3;
                    } else {
                        s->total_words += 1 + inner_arity;
                    }
                } else {
                    size_t xs, xe;
                    if (!rev_consume_token(s, &xs, &xe)) return false;
                    s->total_words += rev_size_scalar(s, xs, xe);
                }
                ++arity;
                if (!s->has_cur) return rev_fail(s, "unclosed parens");
                if (s->cur_byte == ',') { if (!rev_advance(s)) return false; continue; }
                if (s->cur_byte == '(') {
                    if (!rev_advance(s)) return false;
                    size_t nstart, nend;
                    if (!rev_consume_token(s, &nstart, &nend)) return false;
                    if (rev_token_is(s, nstart, nend, "DATA")) {
                        s->total_words += (1 + arity) + (1 + 1 + sec_entities);
                        ++section_count;
                        goto next_section;
                    }
                    s->total_words += rev_atom_words(nend - nstart) + (2 + arity);
                    break;
                }
                return rev_fail(s, "expected ',' or '('");
            }
        check_eq_or_header:
            if (was_complex || (s->has_cur && s->cur_byte == '=')) {
                if (!rev_punct(s, '=')) return false;
                size_t id_s, id_e;
                if (!rev_consume_token(s, &id_s, &id_e)) return false;
                if (s->input[id_s] != '#') return rev_fail(s, "expected #id");
                s->total_words += 2 + 3;
                ++s->entities;
            }
            ++sec_entities;
        }
    next_section:
        if (is_header) break;
    }

    /* ISO-10303-21 ; */
    if (!rev_punct(s, ';')) return false;
    if (!rev_consume_token(s, &tstart, &tend)) return false;
    if (!rev_token_is(s, tstart, tend, "ISO-10303-21"))
        return rev_fail(s, "expected ISO-10303-21");
    if (s->has_cur) return rev_fail(s, "unexpected leading tokens");

    /* EXCHANGE object: header + section_count + 1 header word */
    s->total_words += 1 + 1 + section_count;
    return true;
}

/* Verify that sl_mark_blocks_rev produces the exact reverse of forward sl_mark_blocks. */
static int verify_rev_marks(const char *path) {
    unsigned char *in = NULL;
    size_t len = 0;
    if (sl_map_file(path, &in, &len)) { perror("mmap"); return EXIT_FAILURE; }

    size_t nwords = (len >> 6) + 1;
    uint64_t *f_starts = calloc(nwords, sizeof(uint64_t));
    uint64_t *f_ends   = calloc(nwords, sizeof(uint64_t));
    SlMarkState fst;
    sl_mark_init(&fst);
    if (!sl_mark_blocks(&fst, in, len, 0, nwords, f_starts, f_ends, NULL) ||
        !sl_mark_finish(&fst, len, 0, f_ends)) {
        fprintf(stderr, "forward mark failed: %s at %zu\n", fst.error, fst.error_pos);
        return EXIT_FAILURE;
    }

    /* Collect forward lexemes into two compact arrays (start, end). */
    size_t cap = len / 3 + 1024;
    uint32_t *fs = malloc(cap * sizeof(uint32_t));
    uint32_t *fe = malloc(cap * sizeof(uint32_t));
    size_t fn = 0;
    size_t sb = 0, eb = 0;
    uint64_t sw = f_starts[0], ew = f_ends[0];
    for (;;) {
        while (!sw && sb + 1 < nwords) sw = f_starts[++sb];
        if (!sw) break;
        size_t s = (sb << 6) + (size_t)__builtin_ctzll(sw);
        sw &= sw - 1;
        size_t e = s + 1;
        if (!sl_mark_punct(in[s])) {
            while (!ew && eb + 1 < nwords) ew = f_ends[++eb];
            e = (eb << 6) + (size_t)__builtin_ctzll(ew);
            ew &= ew - 1;
        }
        if (fn == cap) { cap *= 2; fs = realloc(fs, cap * 4); fe = realloc(fe, cap * 4); }
        fs[fn] = (uint32_t)s;
        fe[fn] = (uint32_t)e;
        ++fn;
    }
    free(f_starts); free(f_ends);

    /* Now walk pure reverse L1-chunked marker and compare lexeme-for-lexeme! */
    RevScan rs = {.input = in, .length = len};
    if (!rev_init_cursor(&rs)) {
        fprintf(stderr, "rev init failed: %s at %zu\n", rs.error, rs.error_pos);
        return EXIT_FAILURE;
    }
    size_t idx = fn;
    while (rs.has_cur) {
        if (idx == 0) {
            fprintf(stderr, "FAIL: extra reverse lexeme at byte %zu\n", rs.cur_pos);
            return EXIT_FAILURE;
        }
        --idx;
        size_t gs, ge;
        if (sl_mark_punct(rs.cur_byte)) {
            gs = rs.cur_pos;
            ge = gs + 1;
            rev_advance(&rs);
        } else {
            rev_consume_token(&rs, &gs, &ge);
        }
        if (gs != fs[idx] || ge != fe[idx]) {
            fprintf(stderr, "FAIL idx=%zu: fwd=[%u,%u) rev=[%zu,%zu)\n",
                    idx, fs[idx], fe[idx], gs, ge);
            return EXIT_FAILURE;
        }
    }
    if (idx != 0) {
        fprintf(stderr, "FAIL: missing %zu reverse lexemes\n", idx);
        return EXIT_FAILURE;
    }
    printf("verify-rev: PASS (%zu bytes, %zu lexemes 100%% exact reverse parity)\n", len, fn);
    free(fs); free(fe);
#if WHOLE_FILE
    free(rs.rheads); free(rs.rstarts); free(rs.dots);
#endif
    sl_unmap_file(in, len);
    return EXIT_SUCCESS;
}

/* Meet-in-the-middle corruption recovery demo:
 * Eats valid DATA entities forward from byte 0 until first error (K_L),
 * AND eats valid DATA entities backward from EOF until first error (K_R)! */
static int run_recover(const char *path) {
    unsigned char *in = NULL;
    size_t len = 0;
    if (sl_map_file(path, &in, &len)) { perror("mmap"); return EXIT_FAILURE; }

    /* 1. Forward pass: count cleanly terminated entities in DATA until error. */
    size_t fwd_entities = 0, fwd_safe_end = 0;
    const char *fwd_err = NULL;
    {
        /* Use forward mark-avx2.h in 16 KiB chunks to tolerate mid-file lexical errors! */
        enum { FCHUNK = 256 };
        uint64_t fstarts[FCHUNK], fends[FCHUNK];
        SlMarkState st;
        sl_mark_init(&st);
        size_t nwords = (len >> 6) + 1;
        bool in_data = false;
        int paren_depth = 0;
        bool saw_hash_eq = false;
        size_t cur_ent_start = 0;
        bool prev_was_semi_or_start = true;

        for (size_t b = 0; b < nwords && !fwd_err; b += FCHUNK) {
            size_t cnt = nwords - b < FCHUNK ? nwords - b : FCHUNK;
            if (!sl_mark_blocks(&st, in, len, b, cnt, fstarts, fends, NULL)) {
                fwd_err = st.error;
                break;
            }
            if (b + cnt == nwords && !sl_mark_finish(&st, len, b, fends)) {
                fwd_err = st.error;
                break;
            }
            for (size_t i = 0; i < cnt && !fwd_err; ++i) {
                uint64_t w = fstarts[i];
                while (w) {
                    size_t pos = ((b + i) << 6) + (size_t)__builtin_ctzll(w);
                    w &= w - 1;
                    unsigned char c = in[pos];
                    if (!in_data) {
                        if (pos + 4 <= len && memcmp(in + pos, "DATA", 4) == 0 && prev_was_semi_or_start)
                            in_data = true;
                        prev_was_semi_or_start = (c == ';');
                        continue;
                    }
                    if (c == '(') { ++paren_depth; }
                    else if (c == ')') {
                        --paren_depth;
                        if (paren_depth < 0) { fwd_err = "unmatched ')'"; break; }
                    } else if (c == '=' && paren_depth == 0) {
                        saw_hash_eq = true;
                    } else if (c == ';' && paren_depth == 0) {
                        if (saw_hash_eq) {
                            ++fwd_entities;
                            fwd_safe_end = pos + 1;
                            saw_hash_eq = false;
                            (void)cur_ent_start;
                        } else if (pos >= 6 && memcmp(in + pos - 6, "ENDSEC", 6) == 0) {
                            in_data = false;
                        }
                    } else if (c == '#' && paren_depth == 0 && !saw_hash_eq) {
                        cur_ent_start = pos;
                    }
                }
            }
        }
    }

    /* 2. Backward pass: eat valid entities from EOF right-to-left until first error! */
    RevScan rs = {.input = in, .length = len, .recover_mode = true};
    size_t rev_entities = 0, rev_safe_start = len;
    if (rev_init_cursor(&rs)) {
        /* Skip END-ISO-10303-21; ENDSEC; */
        size_t ts, te;
        if (rev_punct(&rs, ';') &&
            rev_consume_token(&rs, &ts, &te) && rev_token_is(&rs, ts, te, "END-ISO-10303-21") &&
            rev_punct(&rs, ';') &&
            rev_consume_token(&rs, &ts, &te) && rev_token_is(&rs, ts, te, "ENDSEC")) {
            while (rs.has_cur && rs.cur_pos >= fwd_safe_end) {
                size_t ent_start = 0;
                if (!rev_parse_assignment(&rs, &ent_start)) break;
                if (ent_start < fwd_safe_end) break;
                ++rev_entities;
                rev_safe_start = ent_start;
            }
        }
    }

    printf("file=%s\ninput_bytes=%zu\n", path, len);
    printf("forward_recovered_entities=%zu\nforward_safe_end=%zu\nforward_stop=%s\n",
           fwd_entities, fwd_safe_end, fwd_err ? fwd_err : "eof");
    printf("backward_recovered_entities=%zu\nbackward_safe_start=%zu\nbackward_stop=%s\n",
           rev_entities, rev_safe_start, rs.error ? rs.error : "met-forward");
    printf("total_recovered_entities=%zu\ndamaged_span=[%zu, %zu) (%zu bytes)\n",
           fwd_entities + rev_entities, fwd_safe_end, rev_safe_start,
           rev_safe_start > fwd_safe_end ? rev_safe_start - fwd_safe_end : 0);

#if WHOLE_FILE
    free(rs.rheads); free(rs.rstarts); free(rs.dots);
#endif
    sl_unmap_file(in, len);
    return EXIT_SUCCESS;
}

int main(int argc, char **argv) {
    if (argc != 3) {
        fprintf(stderr,
                "usage:\n"
                "  %s --verify-rev INPUT\n"
                "  %s --scan-only INPUT\n"
                "  %s --recover INPUT\n",
                argv[0], argv[0], argv[0]);
        return EXIT_FAILURE;
    }
    if (strcmp(argv[1], "--verify-rev") == 0) return verify_rev_marks(argv[2]);
    if (strcmp(argv[1], "--recover") == 0) return run_recover(argv[2]);
    if (strcmp(argv[1], "--scan-only") != 0) {
        fprintf(stderr, "unknown mode: %s\n", argv[1]);
        return EXIT_FAILURE;
    }

    unsigned char *input = NULL;
    size_t length = 0;
    gate(1); uint64_t t0 = now_ns();
    if (sl_map_file(argv[2], &input, &length)) { perror("mmap"); return EXIT_FAILURE; }
    uint64_t t_map = now_ns();
    RevScan s = {.input = input, .length = length};
    if (!rev_scan_full(&s)) return EXIT_FAILURE;
    uint64_t t1 = now_ns(); gate(0);

    printf("kernel=C-sizing-marked-rev; mode=%s\n", WHOLE_FILE ? "whole-file" : "l1-chunk");
    printf("load_start_ns=%" PRIu64 "\nload_stop_ns=%" PRIu64 "\n", t0, t1);
    printf("load_seconds=%.9f\nmmap_seconds=%.9f\nscan_seconds=%.9f\n",
           (t1 - t0) / 1e9, (t_map - t0) / 1e9, (t1 - t_map) / 1e9);
    printf("input_bytes=%zu\nscan_MB_per_second=%.9f\nentities=%zu\n", length,
           (double)length * 1000.0 / (double)(t1 - t_map), s.entities);
    printf("sized_slab_words=%zu\n", s.total_words);
#if WHOLE_FILE
    free(s.rheads); free(s.rstarts); free(s.dots);
#endif
    sl_unmap_file(input, length);
    return EXIT_SUCCESS;
}
