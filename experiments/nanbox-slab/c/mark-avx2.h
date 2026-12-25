#ifndef STEPLADDER_MARK_AVX2_H
#define STEPLADDER_MARK_AVX2_H

/* Full non-incremental AVX2 + CLMUL lexical marker for STEP Part 21.
 *
 * Denotation: partitions the input byte stream [0, length) into the exact
 * lexeme sequence consumed by scan.c / produce.c:
 *   - single-byte punctuation: ( ) , ; =
 *   - quoted literals: '...' (with '' doubling and STEP \...\ directives)
 *     and "..." (with physical control-byte invisibility <32 || ==127)
 *   - unquoted atoms: non-delimiter spans, allowing interior CR/LF while
 *     trimming trailing CR/LF before a delimiter.
 * Block comments and formatting directives (\N\, \F\) outside quotes
 * act as whitespace delimiters and emit no marks.
 *
 * Output bitmasks (64 input bytes per word, plus 1 sentinel word for EOF):
 *   starts[b]: bit i = 1 iff byte (64*b + i) starts a lexeme (punct or token)
 *   ends[b]:   bit i = 1 iff byte (64*b + i) is the exclusive end of a
 *              non-punctuation token (strict 1-to-1 lockstep with non-punct
 *              bits in starts[]).
 *   dots[b]:   optional (pass NULL to omit); bit i = 1 iff byte is '.'.
 *
 * Can run whole-file (one non-incremental sweep) or chunk-tiled (e.g. 4 KiB
 * L1-resident windows) using the exact same sl_mark_range() kernel.
 */

#include <immintrin.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#define SL_MARK_TARGET __attribute__((target("avx2,bmi,pclmul")))

typedef struct {
    size_t skip_until;      /* scalar slow-path skip target across blocks/chunks */
    bool skip_emit_end;     /* emit an ends[] bit when reaching skip_until */
    bool carry_in_squote;   /* inside '...' parity entering next block */
    bool carry_quote_body;  /* bit 63 of previous block was inside quote_body */
    bool carry_prev_close;  /* bit 63 of previous block was a closing-parity '\'' */
    bool carry_atom;        /* bit 63 of previous block was an unquoted atom byte */
    bool any_interior_break;/* true if any unquoted atom contained interior CR/LF */
    const char *error;      /* NULL on success; error message on lexical failure */
    size_t error_pos;       /* byte position of lexical failure */
} SlMarkState;

static inline void sl_mark_init(SlMarkState *st) {
    *st = (SlMarkState){0};
}

static inline bool sl_mark_line_break(unsigned char c) {
    return c == 10 || c == 13;
}

static inline bool sl_mark_delimiter(unsigned char c) {
    return c == ' ' || c == '/' || c == '\\' || c == '(' || c == ')' ||
           c == ',' || c == ';' || c == '=';
}

static inline bool sl_mark_punct(unsigned char c) {
    return c == '(' || c == ')' || c == ',' || c == ';' || c == '=';
}

static inline size_t sl_mark_physical_next(const unsigned char *in, size_t len, size_t p) {
    while (p < len && (in[p] < 32 || in[p] == 127)) ++p;
    return p < len ? p : len;
}

static inline size_t sl_mark_comment_end(SlMarkState *st, const unsigned char *in,
                                         size_t len, size_t p) {
    for (;;) {
        p = sl_mark_physical_next(in, len, p);
        if (p == len) {
            st->error = "unterminated comment";
            st->error_pos = p;
            return len;
        }
        size_t q = sl_mark_physical_next(in, len, p + 1);
        if (in[p] == '*' && q < len && in[q] == '/') return q + 1;
        ++p;
    }
}

/* Scan from byte p already inside a quote opened with `quote` ('\'' or '"'). */
static inline size_t sl_mark_quote_end_from(SlMarkState *st, const unsigned char *in,
                                            size_t len, unsigned char quote, size_t p) {
    for (;;) {
        p = sl_mark_physical_next(in, len, p);
        if (p == len) {
            st->error = "unterminated quoted literal";
            st->error_pos = p;
            return len;
        }
        size_t q = sl_mark_physical_next(in, len, p + 1);
        if (quote == '\'' && in[p] == '\\') {
            size_t r = sl_mark_physical_next(in, len, q + 1);
            size_t t = sl_mark_physical_next(in, len, r + 1);
            unsigned width = 1;
            if (q < len && in[q] == '\\') width = 2;
            else if (t < len && in[q] == 'S' && in[r] == '\\') width = 4;
            else if (t < len && in[t] == '\\' &&
                     ((in[q] == 'P' && in[r] >= 'A' && in[r] <= 'I') ||
                      (in[q] == 'X' && (in[r] == '0' || in[r] == '2' || in[r] == '4')))) width = 4;
            else if (r < len && in[r] == '\\' &&
                     (in[q] == 'N' || in[q] == 'F' || in[q] == 'X')) width = 3;
            while (width--) {
                p = sl_mark_physical_next(in, len, p);
                if (p == len) break;
                ++p;
            }
        } else if (in[p] == quote) {
            if (quote == '\'' && q < len && in[q] == '\'') p = q + 1;
            else return p + 1;
        } else {
            ++p;
        }
    }
}

/* Emit bit at absolute byte position `pos` into block-relative bitmask array
 * covering [base_block, base_block + out_blocks). */
static inline void sl_mark_set_bit(uint64_t *arr, size_t base_block, size_t pos) {
    arr[(pos >> 6) - base_block] |= UINT64_C(1) << (pos & 63);
}

/* Exact scalar fallback for a single block [blk_start, blk_end) where
 * blk_end <= range_end <= len. Handles all rare STEP constructs: comments,
 * \N\/\F\ directives, quote escapes, double quotes, control bytes touching
 * quotes, glued quotes, interior CR/LF in atoms, and final partial block. */
__attribute__((unused)) static size_t sl_mark_scalar_block(SlMarkState *st, const unsigned char *in, size_t len,
                                   size_t blk_start, size_t blk_end, size_t base_block,
                                   uint64_t *starts, uint64_t *ends, uint64_t *dots) {
    size_t p = blk_start;

    /* Populate dots for this block if requested. */
    if (dots) {
        uint64_t d = 0;
        for (size_t i = blk_start; i < blk_end; ++i)
            if (in[i] == '.') d |= UINT64_C(1) << (i & 63);
        dots[(blk_start >> 6) - base_block] = d;
    }

    /* 1. Handle any pending carry from the previous block. */
    if (st->skip_until > p) {
        if (st->skip_until > blk_end) return blk_end;
        p = st->skip_until;
        st->skip_until = 0;
        if (st->skip_emit_end) {
            st->skip_emit_end = false;
            if (p < blk_end) {
                sl_mark_set_bit(ends, base_block, p);
            } else {
                /* End lands right on blk_end (bit 0 of next block). */
                st->skip_until = p;
                st->skip_emit_end = true;
                return blk_end;
            }
        }
    } else if (st->skip_until == p && st->skip_emit_end) {
        st->skip_emit_end = false;
        st->skip_until = 0;
        sl_mark_set_bit(ends, base_block, p);
    } else if (st->carry_in_squote) {
        st->carry_in_squote = false;
        st->carry_quote_body = false;
        st->carry_prev_close = false;
        size_t qend = sl_mark_quote_end_from(st, in, len, '\'', p);
        if (st->error) return blk_end;
        if (qend >= blk_end) {
            st->skip_until = qend;
            st->skip_emit_end = true;
            return blk_end;
        }
        sl_mark_set_bit(ends, base_block, qend);
        p = qend;
    } else if (st->carry_prev_close) {
        st->carry_prev_close = false;
        st->carry_quote_body = false;
        size_t q = sl_mark_physical_next(in, len, p);
        if (q < len && in[q] == '\'') {
            size_t qend = sl_mark_quote_end_from(st, in, len, '\'', q + 1);
            if (st->error) return blk_end;
            if (qend >= blk_end) {
                st->skip_until = qend;
                st->skip_emit_end = true;
                return blk_end;
            }
            sl_mark_set_bit(ends, base_block, qend);
            p = qend;
        } else {
            sl_mark_set_bit(ends, base_block, p);
        }
    } else if (st->carry_atom) {
        st->carry_atom = false;
        /* Continue the open unquoted atom from p until the next delimiter. */
        size_t scan = p;
        size_t last_non_lb = p; /* atom had a non-lb byte at p-1 */
        bool saw_lb = false;
        while (scan < len && !sl_mark_delimiter(in[scan])) {
            if (sl_mark_line_break(in[scan])) {
                saw_lb = true;
            } else {
                if (saw_lb) st->any_interior_break = true;
                last_non_lb = scan + 1;
            }
            ++scan;
        }
        if (last_non_lb >= blk_end) {
            st->skip_until = last_non_lb;
            st->skip_emit_end = true;
            return blk_end;
        }
        sl_mark_set_bit(ends, base_block, last_non_lb);
        if (scan > blk_end) {
            st->skip_until = scan;
            st->skip_emit_end = false;
            return blk_end;
        }
        p = scan;
    }

    /* 2. Scan remaining bytes in [p, blk_end) starting in Outside state. */
    while (p < blk_end) {
        unsigned char c = in[p];
        if (c == ' ' || sl_mark_line_break(c)) {
            ++p;
            continue;
        }
        if (sl_mark_punct(c)) {
            sl_mark_set_bit(starts, base_block, p);
            ++p;
            continue;
        }
        if (c == '/' || c == '\\') {
            size_t q = p + 1;
            while (q < len && sl_mark_line_break(in[q])) ++q;
            if (c == '/' && q < len && in[q] == '*') {
                size_t cend = sl_mark_comment_end(st, in, len, q + 1);
                if (st->error) return blk_end;
                if (cend >= blk_end) {
                    st->skip_until = cend;
                    st->skip_emit_end = false;
                    return blk_end;
                }
                p = cend;
                continue;
            }
            if (c == '\\' && q < len && (in[q] == 'N' || in[q] == 'F')) {
                size_t r = q + 1;
                while (r < len && sl_mark_line_break(in[r])) ++r;
                if (r < len && in[r] == '\\') {
                    size_t dend = r + 1;
                    if (dend >= blk_end) {
                        st->skip_until = dend;
                        st->skip_emit_end = false;
                        return blk_end;
                    }
                    p = dend;
                    continue;
                }
            }
            /* Bare '/' or '\' outside quotes/comments/directives is never valid
             * in STEP; match scan.c/produce.c by surfacing a lexical error. */
            st->error = "unexpected delimiter";
            st->error_pos = p;
            return blk_end;
        }
        if (c == '\'' || c == '"') {
            sl_mark_set_bit(starts, base_block, p);
            size_t qend = sl_mark_quote_end_from(st, in, len, c, p + 1);
            if (st->error) return blk_end;
            if (qend >= blk_end) {
                st->skip_until = qend;
                st->skip_emit_end = true;
                return blk_end;
            }
            sl_mark_set_bit(ends, base_block, qend);
            p = qend;
            continue;
        }
        /* Unquoted atom starting at p. */
        sl_mark_set_bit(starts, base_block, p);
        size_t scan = p + 1;
        size_t last_non_lb = p + 1;
        bool saw_lb = false;
        while (scan < len && !sl_mark_delimiter(in[scan])) {
            if (sl_mark_line_break(in[scan])) {
                saw_lb = true;
            } else {
                if (saw_lb) st->any_interior_break = true;
                last_non_lb = scan + 1;
            }
            ++scan;
        }
        if (last_non_lb >= blk_end) {
            st->skip_until = last_non_lb;
            st->skip_emit_end = true;
            return blk_end;
        }
        sl_mark_set_bit(ends, base_block, last_non_lb);
        if (scan > blk_end) {
            st->skip_until = scan;
            st->skip_emit_end = false;
            return blk_end;
        }
        p = scan;
    }

    return blk_end;
}

/* Prefix XOR of a 64-bit mask via hardware carryless multiply (CLMUL). */
SL_MARK_TARGET static inline uint64_t sl_prefix_xor(uint64_t mask) {
    return (uint64_t)_mm_cvtsi128_si64(
        _mm_clmulepi64_si128(_mm_cvtsi64_si128((long long)mask),
                             _mm_set1_epi8((char)0xFF), 0));
}

/* Single VPSHUFB nibble-table classifier:
 *   bit 7 (0x80): ( ) ,       (hi=2, lo in {8,9,C})
 *   bit 6 (0x40): ; =         (hi=3, lo in {B,D})
 *   bit 5 (0x20): ' '         (hi=2, lo=0)
 *   bit 4 (0x10): \n \r       (hi=0, lo in {A,D})
 *   bit 3 (0x08): '\''        (hi=2, lo=7)
 *   bit 2 (0x04): '"' '/'     (hi=2, lo in {2,F})
 *   bit 1 (0x02): '\\'        (hi=5, lo=C)
 *   bit 0 (0x01): '.'         (hi=2, lo=E)
 */
SL_MARK_TARGET static inline __m256i sl_classify_32(__m256i bytes) {
    const __m256i low_lut = _mm256_setr_epi8(
        /* 0 */ 0x20, /* 1 */ 0x00, /* 2 */ 0x04, /* 3 */ 0x00,
        /* 4 */ 0x00, /* 5 */ 0x00, /* 6 */ 0x00, /* 7 */ 0x08,
        /* 8 */ (char)0x80, /* 9 */ (char)0x80, /* A */ 0x10, /* B */ 0x40,
        /* C */ (char)0x82, /* D */ 0x50, /* E */ 0x01, /* F */ 0x04,
        /* duplicate for upper 128-bit lane */
        /* 0 */ 0x20, /* 1 */ 0x00, /* 2 */ 0x04, /* 3 */ 0x00,
        /* 4 */ 0x00, /* 5 */ 0x00, /* 6 */ 0x00, /* 7 */ 0x08,
        /* 8 */ (char)0x80, /* 9 */ (char)0x80, /* A */ 0x10, /* B */ 0x40,
        /* C */ (char)0x82, /* D */ 0x50, /* E */ 0x01, /* F */ 0x04);
    const __m256i high_lut = _mm256_setr_epi8(
        /* 0 */ 0x10, /* 1 */ 0x00, /* 2 */ (char)0xAD, /* 3 */ 0x40,
        /* 4 */ 0x00, /* 5 */ 0x02, /* 6 */ 0x00, /* 7 */ 0x00,
        /* 8..F */ 0, 0, 0, 0, 0, 0, 0, 0,
        /* duplicate for upper 128-bit lane */
        /* 0 */ 0x10, /* 1 */ 0x00, /* 2 */ (char)0xAD, /* 3 */ 0x40,
        /* 4 */ 0x00, /* 5 */ 0x02, /* 6 */ 0x00, /* 7 */ 0x00,
        /* 8..F */ 0, 0, 0, 0, 0, 0, 0, 0);
    const __m256i nib = _mm256_set1_epi8(0x0F);
    __m256i lo = _mm256_shuffle_epi8(low_lut, _mm256_and_si256(bytes, nib));
    __m256i hi = _mm256_shuffle_epi8(high_lut,
        _mm256_and_si256(_mm256_srli_epi16(bytes, 4), nib));
    return _mm256_and_si256(lo, hi);
}

/* Extract bit (7 - k) of every byte across two 32-byte classification vectors. */
SL_MARK_TARGET static inline uint64_t sl_bit_mask_64(__m256i c0, __m256i c1, int shift) {
    __m256i s0 = shift ? _mm256_slli_epi16(c0, shift) : c0;
    __m256i s1 = shift ? _mm256_slli_epi16(c1, shift) : c1;
    uint32_t m0 = (uint32_t)_mm256_movemask_epi8(s0);
    uint32_t m1 = (uint32_t)_mm256_movemask_epi8(s1);
    return (uint64_t)m0 | ((uint64_t)m1 << 32);
}

SL_MARK_TARGET static inline uint64_t sl_ctrl_mask_64(__m256i v0, __m256i v1) {
    const __m256i mask_hi = _mm256_set1_epi8((char)0xE0);
    const __m256i zero = _mm256_setzero_si256();
    const __m256i del = _mm256_set1_epi8(0x7F);
    __m256i c0 = _mm256_or_si256(
        _mm256_cmpeq_epi8(_mm256_and_si256(v0, mask_hi), zero),
        _mm256_cmpeq_epi8(v0, del));
    __m256i c1 = _mm256_or_si256(
        _mm256_cmpeq_epi8(_mm256_and_si256(v1, mask_hi), zero),
        _mm256_cmpeq_epi8(v1, del));
    uint32_t m0 = (uint32_t)_mm256_movemask_epi8(c0);
    uint32_t m1 = (uint32_t)_mm256_movemask_epi8(c1);
    return (uint64_t)m0 | ((uint64_t)m1 << 32);
}

/* Mark blocks [base_block, base_block + block_count) from input[0..len).
 * Output arrays starts[], ends[] (and optional dots[]) are indexed relative
 * to base_block and MUST have at least block_count elements.
 * When covering EOF (base_block + block_count > len / 64), pass one extra
 * block if len % 64 == 0 and call sl_mark_finish() to flush an EOF token end.
 * Returns true on success, false on lexical error (see st->error). */
SL_MARK_TARGET __attribute__((unused)) static bool sl_mark_blocks(
    SlMarkState *st,
    const unsigned char *in,
    size_t len,
    size_t base_block,
    size_t block_count,
    uint64_t *starts,
    uint64_t *ends,
    uint64_t *dots)
{
    const __m256i slow_bits = _mm256_set1_epi8(0x06); /* '"' '/' '\\' */
    const size_t full_blocks = len >> 6;

    bool carry_in_squote = st->carry_in_squote;
    bool carry_quote_body = st->carry_quote_body;
    bool carry_prev_close = st->carry_prev_close;
    bool carry_atom = st->carry_atom;

    for (size_t i = 0; i < block_count; ++i) {
        size_t b = base_block + i;
        size_t blk_start = b << 6;
        if (blk_start >= len) {
            starts[i] = 0;
            ends[i] = 0;
            if (dots) dots[i] = 0;
            continue;
        }

        /* Final partial block (< 64 bytes) goes through exact scalar handler. */
        if (b >= full_blocks) {
            starts[i] = 0;
            ends[i] = 0;
            st->carry_in_squote = carry_in_squote;
            st->carry_quote_body = carry_quote_body;
            st->carry_prev_close = carry_prev_close;
            st->carry_atom = carry_atom;
            sl_mark_scalar_block(st, in, len, blk_start, len, base_block, starts, ends, dots);
            if (st->error) return false;
            carry_in_squote = st->carry_in_squote;
            carry_quote_body = st->carry_quote_body;
            carry_prev_close = st->carry_prev_close;
            carry_atom = st->carry_atom;
            continue;
        }

        /* If scalar skip covers this entire block, emit zeros and advance. */
        if (__builtin_expect(st->skip_until >= blk_start + 64, 0)) {
            starts[i] = 0;
            ends[i] = 0;
            if (dots) {
                __m256i v0 = _mm256_loadu_si256((const __m256i *)(in + blk_start));
                __m256i v1 = _mm256_loadu_si256((const __m256i *)(in + blk_start + 32));
                __m256i dotv = _mm256_set1_epi8('.');
                uint32_t d0 = (uint32_t)_mm256_movemask_epi8(_mm256_cmpeq_epi8(v0, dotv));
                uint32_t d1 = (uint32_t)_mm256_movemask_epi8(_mm256_cmpeq_epi8(v1, dotv));
                dots[i] = (uint64_t)d0 | ((uint64_t)d1 << 32);
            }
            continue;
        }
        /* If scalar skip ends strictly inside this block, finish block in scalar. */
        if (__builtin_expect(st->skip_until > blk_start ||
                             (st->skip_until == blk_start && st->skip_emit_end), 0)) {
            starts[i] = 0;
            ends[i] = 0;
            st->carry_in_squote = carry_in_squote;
            st->carry_quote_body = carry_quote_body;
            st->carry_prev_close = carry_prev_close;
            st->carry_atom = carry_atom;
            sl_mark_scalar_block(st, in, len, blk_start, blk_start + 64,
                                 base_block, starts, ends, dots);
            if (st->error) return false;
            carry_in_squote = st->carry_in_squote;
            carry_quote_body = st->carry_quote_body;
            carry_prev_close = st->carry_prev_close;
            carry_atom = st->carry_atom;
            continue;
        }

        /* Load 64 bytes and classify in one VPSHUFB pair per 32-byte lane. */
        __m256i v0 = _mm256_loadu_si256((const __m256i *)(in + blk_start));
        __m256i v1 = _mm256_loadu_si256((const __m256i *)(in + blk_start + 32));
        __m256i c0 = sl_classify_32(v0);
        __m256i c1 = sl_classify_32(v1);

        /* Rare slow-trigger check ('"', '/', '\\'): 0.00% - 0.17% of real STEP blocks. */
        if (__builtin_expect(!_mm256_testz_si256(_mm256_or_si256(c0, c1), slow_bits), 0)) {
            starts[i] = 0;
            ends[i] = 0;
            st->carry_in_squote = carry_in_squote;
            st->carry_quote_body = carry_quote_body;
            st->carry_prev_close = carry_prev_close;
            st->carry_atom = carry_atom;
            sl_mark_scalar_block(st, in, len, blk_start, blk_start + 64,
                                 base_block, starts, ends, dots);
            if (st->error) return false;
            carry_in_squote = st->carry_in_squote;
            carry_quote_body = st->carry_quote_body;
            carry_prev_close = st->carry_prev_close;
            carry_atom = st->carry_atom;
            continue;
        }

        uint64_t punct = sl_bit_mask_64(c0, c1, 0) | sl_bit_mask_64(c0, c1, 1);
        uint64_t space = sl_bit_mask_64(c0, c1, 2);
        uint64_t lb    = sl_bit_mask_64(c0, c1, 3);
        uint64_t sq    = sl_bit_mask_64(c0, c1, 4);

        uint64_t quote_body = 0;
        bool next_in_squote = false;
        bool next_prev_close = false;

        if (sq || carry_in_squote || carry_prev_close) {
            uint64_t in_incl = sl_prefix_xor(sq) ^ (carry_in_squote ? ~UINT64_C(0) : 0);
            uint64_t in_excl = (in_incl << 1) | (uint64_t)carry_in_squote;
            uint64_t closing = sq & in_excl;
            uint64_t prev_close = (closing << 1) | (uint64_t)carry_prev_close;
            quote_body = in_incl | sq;

            /* Verify physical_next() is the identity on all quotes in this block:
             * no control byte (<32 || ==127) inside quote_body or right after a
             * closing-parity quote. */
            uint64_t ctrl = sl_ctrl_mask_64(v0, v1);
            if (__builtin_expect((ctrl & (quote_body | prev_close)) != 0, 0)) {
                starts[i] = 0;
                ends[i] = 0;
                st->carry_in_squote = carry_in_squote;
                st->carry_quote_body = carry_quote_body;
                st->carry_prev_close = carry_prev_close;
                st->carry_atom = carry_atom;
                sl_mark_scalar_block(st, in, len, blk_start, blk_start + 64,
                                     base_block, starts, ends, dots);
                if (st->error) return false;
                carry_in_squote = st->carry_in_squote;
                carry_quote_body = st->carry_quote_body;
                carry_prev_close = st->carry_prev_close;
                carry_atom = st->carry_atom;
                continue;
            }

            /* Check for invalid/glued quote immediately after an atom byte (foo'bar'). */
            uint64_t q_open = (sq & ~in_excl) & ~prev_close;
            uint64_t delim_tmp = (punct | space) & ~quote_body;
            uint64_t lb_tmp = lb & ~quote_body;
            uint64_t atom_tmp = ~(delim_tmp | lb_tmp | quote_body);
            uint64_t prev_atom_bits = (atom_tmp << 1) | (uint64_t)carry_atom;
            if (__builtin_expect((q_open & prev_atom_bits) != 0, 0)) {
                starts[i] = 0;
                ends[i] = 0;
                st->carry_in_squote = carry_in_squote;
                st->carry_quote_body = carry_quote_body;
                st->carry_prev_close = carry_prev_close;
                st->carry_atom = carry_atom;
                sl_mark_scalar_block(st, in, len, blk_start, blk_start + 64,
                                     base_block, starts, ends, dots);
                if (st->error) return false;
                carry_in_squote = st->carry_in_squote;
                carry_quote_body = st->carry_quote_body;
                carry_prev_close = st->carry_prev_close;
                carry_atom = st->carry_atom;
                continue;
            }

            next_in_squote = (in_incl >> 63) != 0;
            next_prev_close = (closing >> 63) != 0;
        }

        uint64_t punct_out = punct & ~quote_body;
        uint64_t delim_out = (punct | space) & ~quote_body;
        uint64_t lb_out    = lb & ~quote_body;
        uint64_t atom      = ~(delim_out | lb_out | quote_body);

        uint64_t prev_atom = (atom << 1) | (uint64_t)carry_atom;

        /* 4-op interior-CR/LF carry test:
         * seed marks every lb_out run that starts right after an atom byte.
         * Adding seed + lb_out propagates carry across each such lb_out run.
         * If any carry lands on an atom byte (or overflows bit 63 into an atom
         * in the next block), an unquoted atom contains an interior CR/LF. */
        uint64_t seed = prev_atom & lb_out;
        if (__builtin_expect(seed != 0, 0)) {
            uint64_t sum;
            bool overflow = __builtin_add_overflow(seed, lb_out, &sum);
            bool interior = ((sum & ~lb_out) & atom) != 0;
            if (!interior && overflow) {
                /* Trailing lb_out run reached bit 63; peek past CR/LF to see
                 * whether the atom actually resumes in the next block. */
                size_t peek = blk_start + 64;
                while (peek < len && sl_mark_line_break(in[peek])) ++peek;
                if (peek < len && !sl_mark_delimiter(in[peek])) interior = true;
            }
            if (__builtin_expect(interior, 0)) {
                starts[i] = 0;
                ends[i] = 0;
                st->carry_in_squote = carry_in_squote;
                st->carry_quote_body = carry_quote_body;
                st->carry_prev_close = carry_prev_close;
                st->carry_atom = carry_atom;
                sl_mark_scalar_block(st, in, len, blk_start, blk_start + 64,
                                     base_block, starts, ends, dots);
                if (st->error) return false;
                carry_in_squote = st->carry_in_squote;
                carry_quote_body = st->carry_quote_body;
                carry_prev_close = st->carry_prev_close;
                carry_atom = st->carry_atom;
                continue;
            }
        }

        uint64_t prev_quote = (quote_body << 1) | (uint64_t)carry_quote_body;
        uint64_t atom_start = atom & ~prev_atom;
        uint64_t atom_end   = ~atom & prev_atom;
        uint64_t q_start    = quote_body & ~prev_quote;
        uint64_t q_end      = ~quote_body & prev_quote;

        starts[i] = punct_out | atom_start | q_start;
        ends[i]   = atom_end | q_end;
        if (dots) dots[i] = sl_bit_mask_64(c0, c1, 7);

        carry_in_squote = next_in_squote;
        carry_quote_body = (quote_body >> 63) != 0;
        carry_prev_close = next_prev_close;
        carry_atom = (atom >> 63) != 0;
    }

    st->carry_in_squote = carry_in_squote;
    st->carry_quote_body = carry_quote_body;
    st->carry_prev_close = carry_prev_close;
    st->carry_atom = carry_atom;
    return true;
}

/* Flush EOF state after marking through the end of input[0..len).
 * Requires ends[] to have word ((len >> 6) - base_block) valid when EOF lands
 * inside this output buffer. Returns false on unterminated quote/comment. */
static inline bool sl_mark_finish(SlMarkState *st, size_t len,
                                  size_t base_block, uint64_t *ends) {
    if (st->error) return false;
    if (st->carry_in_squote) {
        st->error = "unterminated quoted literal";
        st->error_pos = len;
        return false;
    }
    if (st->skip_until == len && st->skip_emit_end) {
        st->skip_emit_end = false;
        st->skip_until = 0;
        sl_mark_set_bit(ends, base_block, len);
    } else if (st->carry_atom || st->carry_quote_body) {
        st->carry_atom = false;
        st->carry_quote_body = false;
        st->carry_prev_close = false;
        sl_mark_set_bit(ends, base_block, len);
    }
    return true;
}

#endif
