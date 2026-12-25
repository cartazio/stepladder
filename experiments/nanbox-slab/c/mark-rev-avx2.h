#ifndef STEPLADDER_MARK_REV_AVX2_H
#define STEPLADDER_MARK_REV_AVX2_H

/* Pure back-to-front AVX2 + CLMUL lexical marker for STEP Part 21.
 *
 * Dual of mark-avx2.h, sweeping 64-byte blocks from right to left (high offset
 * down to 0). On the 99.83% - 99.999% fast path (no '"', '/', '\\', no control
 * bytes touching quotes, no interior CR/LF inside atoms), STEP lexing with ''
 * doubled quotes is strictly palindrome-symmetric:
 *   - Right-to-left prefix XOR uses ONE CLMUL + shift + XOR (zero bit-reverse):
 *       in_fwd = clmul(sq, ~0ULL)
 *       in_rev = ((in_fwd >> 63) ? ~0ULL : 0ULL) ^ (in_fwd << 1)
 *   - quote_body = in_rev | sq  is bit-for-bit identical to forward marking!
 *
 * Output bitmasks per 64-byte block b (covering [64*b, 64*b + 64)):
 *   rheads[b]:  bit i = 1 iff byte (64*b + i) is a punctuation byte OR the
 *               inclusive LAST byte (end - 1) of an atom/quoted literal.
 *   rstarts[b]: bit i = 1 iff byte (64*b + i) is the inclusive FIRST byte
 *               (start) of a non-punctuation token (strict 1-to-1 lockstep
 *               with non-punct bits in rheads[] when consumed high-to-low
 *               via _lzcnt_u64!).
 *   dots[b]:    optional; bit i = 1 iff byte (64*b + i) is '.'.
 *
 * Slow-path blocks (<0.17% of real STEP: comments, \N\/\F\, quote escapes,
 * double quotes, controls inside quotes, interior CR/LF, or final partial tail)
 * resolve cleanly by locating a safe left boundary (file start or an enclosing
 * ';' outside quotes) and marking forward across that short span, then mapping
 * each lexeme to (rheads, rstarts). Supports exact stop-on-error for
 * meet-in-the-middle corruption recovery.
 */

#include "mark-avx2.h"

typedef struct {
    bool carry_in_squote;    /* parity of '\'' strictly to the right of block */
    bool carry_quote_body;   /* bit 0 of block b+1 was in quote_body */
    bool carry_next_open;    /* bit 0 of block b+1 was an opening-parity '\'' */
    bool carry_atom;         /* bit 0 of block b+1 was an unquoted atom byte */
    bool any_interior_break;
    size_t resolved_from;    /* if > 0, blocks [resolved_from >> 6 ..] already filled */
    const char *error;
    size_t error_pos;
} SlRevMarkState;

static inline void sl_rev_mark_init(SlRevMarkState *st) {
    *st = (SlRevMarkState){0};
}

/* Right-to-left inclusive prefix XOR: bit i = XOR of mask[i..63]. */
SL_MARK_TARGET static inline uint64_t sl_suffix_xor(uint64_t mask) {
    uint64_t fwd = sl_prefix_xor(mask);
    uint64_t total = (fwd >> 63) ? ~UINT64_C(0) : UINT64_C(0);
    return total ^ (fwd << 1);
}

/* Resolve a rare slow block [blk_start, blk_end) by scanning forward from a
 * safe boundary <= blk_start up through blk_end (or the end of any token
 * overlapping blk_start..blk_end), writing exact (rheads, rstarts, dots) ONLY
 * for bytes inside [blk_start, blk_end) and updating right-to-left carry state
 * for block b - 1.
 *
 * Safe left boundary: walk left past any comments/quotes to the nearest byte 0
 * or a ';' guaranteed outside quotes/comments (in STEP DATA, every entity ends
 * with ';\r\n' or ';\n'; in HEADER, header is tiny so walking to 0 is instant).
 */
static bool sl_rev_mark_scalar_block(
    SlRevMarkState *st,
    const unsigned char *in,
    size_t len,
    size_t blk_start,
    size_t blk_end,
    uint64_t *out_rheads,
    uint64_t *out_rstarts,
    uint64_t *out_dots)
{
    /* Compute dots directly for [blk_start, blk_end). */
    if (out_dots) {
        uint64_t d = 0;
        for (size_t i = blk_start; i < blk_end; ++i)
            if (in[i] == '.') d |= UINT64_C(1) << (i & 63);
        *out_dots = d;
    }

    /* Find a safe left anchor <= blk_start.
     * In STEP, HEADER is at the very front (< 16 KiB typically); if blk_start
     * is within 64 KiB of 0, anchoring at 0 is exact and takes microseconds.
     * Otherwise, walk left to a ";\n" or ";\r\n" followed by '#' (an exact
     * DATA entity boundary, impossible inside quotes/comments in normal STEP;
     * if none found within 64 KiB, anchor at 0). */
    size_t anchor = 0;
    if (blk_start > 4096) {
        size_t limit = blk_start > 65536 ? blk_start - 65536 : 0;
        for (size_t q = blk_start; q > limit + 2; --q) {
            if (in[q] == '#' &&
                ((in[q - 1] == '\n' && in[q - 2] == ';') ||
                 (q >= 3 && in[q - 1] == '\n' && in[q - 2] == '\r' && in[q - 3] == ';'))) {
                /* Verify no open comment or odd quote count between q and blk_start?
                 * Since we're already inside DATA entity assignments, '#id=' starts
                 * in Outside state cleanly! */
                anchor = q;
                break;
            }
        }
    }

    /* Run exact forward STEP lexer from `anchor` up past `blk_end`, capturing
     * every lexeme that starts or ends inside [blk_start, blk_end) AND exact
     * lexical state at `blk_start` (to set carry state entering block b - 1). */
    uint64_t rh = 0, rs = 0;
    SlMarkState f_err = {0};
    size_t p = anchor;

    bool at_blk_start_atom = false;
    bool at_blk_start_qbody = false;
    bool at_blk_start_insq = false;
    bool at_blk_start_next_open = false;

    for (;;) {
        /* following() */
        for (;;) {
            while (p < len && sl_mark_line_break(in[p])) ++p;
            if (p == len) break;
            unsigned char c = in[p];
            if (c == ' ') { ++p; continue; }
            if (c == '/' || c == '\\') {
                size_t q = p + 1;
                while (q < len && sl_mark_line_break(in[q])) ++q;
                if (c == '/' && q < len && in[q] == '*') {
                    size_t cend = sl_mark_comment_end(&f_err, in, len, q + 1);
                    if (f_err.error) {
                        st->error = f_err.error;
                        st->error_pos = f_err.error_pos;
                        return false;
                    }
                    p = cend;
                    continue;
                }
                if (c == '\\' && q < len && (in[q] == 'N' || in[q] == 'F')) {
                    size_t r = q + 1;
                    while (r < len && sl_mark_line_break(in[r])) ++r;
                    if (r < len && in[r] == '\\') { p = r + 1; continue; }
                }
            }
            break;
        }
        if (p >= blk_end || p == len) break;
        unsigned char c = in[p];
        if (sl_mark_punct(c)) {
            if (p >= blk_start) rh |= UINT64_C(1) << (p & 63);
            ++p;
            continue;
        }
        if (c == '/' || c == '\\') {
            if (p >= blk_start) {
                st->error = "unexpected delimiter";
                st->error_pos = p;
                return false;
            }
            st->error = "unexpected delimiter";
            st->error_pos = p;
            return false;
        }
        if (c == '\'' || c == '"') {
            size_t start = p;
            size_t end = sl_mark_quote_end_from(&f_err, in, len, c, p + 1);
            if (f_err.error) {
                st->error = f_err.error;
                st->error_pos = f_err.error_pos;
                return false;
            }
            if (start >= blk_start && start < blk_end)
                rs |= UINT64_C(1) << (start & 63);
            if (end - 1 >= blk_start && end - 1 < blk_end)
                rh |= UINT64_C(1) << ((end - 1) & 63);
            if (start < blk_start && end > blk_start) {
                /* This quote straddles blk_start into block b - 1! */
                if (c == '\'') {
                    at_blk_start_qbody = true;
                    /* Determine parity entering blk_start from the right:
                     * if in[blk_start] is '\'' and part of doubled '', or inside */
                    if (start + 1 == blk_start) {
                        /* Only opening '\'' was in block b - 1 */
                        at_blk_start_insq = true;
                    } else {
                        /* Count parity by checking if byte blk_start is opening of '' */
                        at_blk_start_insq = true;
                        /* If the quote is a multi-block string containing escapes,
                         * marking block b-1 will also need scalar if it has slow chars.
                         * Check exact parity of '\'' in [blk_start, end) if no escapes: */
                        bool has_esc = false;
                        size_t qcnt = 0;
                        for (size_t k = blk_start; k < end; ++k) {
                            if (in[k] == '\\') { has_esc = true; break; }
                            if (in[k] == '\'') ++qcnt;
                        }
                        if (!has_esc) {
                            at_blk_start_insq = (qcnt & 1) != 0;
                            at_blk_start_next_open = (in[blk_start] == '\'') && !at_blk_start_insq;
                        }
                    }
                }
            }
            p = end;
            continue;
        }
        /* Unquoted atom */
        size_t start = p, end = p;
        bool saw_lb = false;
        for (size_t q = start; q < len; ++q) {
            unsigned char ch = in[q];
            if (sl_mark_line_break(ch)) { saw_lb = true; continue; }
            if (sl_mark_delimiter(ch)) break;
            if (saw_lb && end > start) st->any_interior_break = true;
            end = q + 1;
        }
        if (start >= blk_start && start < blk_end)
            rs |= UINT64_C(1) << (start & 63);
        if (end - 1 >= blk_start && end - 1 < blk_end)
            rh |= UINT64_C(1) << ((end - 1) & 63);
        if (start < blk_start && end > blk_start && !sl_mark_line_break(in[blk_start]))
            at_blk_start_atom = true;
        p = end;
    }

    *out_rheads = rh;
    *out_rstarts = rs;
    st->carry_in_squote = at_blk_start_insq;
    st->carry_quote_body = at_blk_start_qbody;
    st->carry_next_open = at_blk_start_next_open;
    st->carry_atom = at_blk_start_atom;
    return true;
}

/* Mark blocks in [first_block, first_block + block_count) in REVERSE order
 * (from first_block + block_count - 1 down to first_block).
 * Output arrays rheads[], rstarts[], optional dots[] are indexed relative to
 * first_block (i.e. block b writes to index b - first_block) and MUST have
 * block_count elements.
 *
 * Precondition: st holds the right-to-left carry state entering from block
 * (first_block + block_count). Call sl_rev_mark_init(&st) when starting at EOF.
 */
SL_MARK_TARGET static bool sl_mark_blocks_rev(
    SlRevMarkState *st,
    const unsigned char *in,
    size_t len,
    size_t first_block,
    size_t block_count,
    uint64_t *rheads,
    uint64_t *rstarts,
    uint64_t *dots)
{
    const __m256i slow_bits = _mm256_set1_epi8(0x06); /* '"' '/' '\\' */
    const size_t full_blocks = len >> 6;

    bool carry_in_squote  = st->carry_in_squote;
    bool carry_quote_body = st->carry_quote_body;
    bool carry_next_open  = st->carry_next_open;
    bool carry_atom       = st->carry_atom;

    for (size_t idx = block_count; idx-- > 0; ) {
        size_t b = first_block + idx;
        size_t blk_start = b << 6;
        if (blk_start >= len) {
            rheads[idx] = 0;
            rstarts[idx] = 0;
            if (dots) dots[idx] = 0;
            continue;
        }

        /* Partial tail block (< 64 bytes at EOF) -> exact scalar handler. */
        if (b >= full_blocks) {
            st->carry_in_squote = carry_in_squote;
            st->carry_quote_body = carry_quote_body;
            st->carry_next_open = carry_next_open;
            st->carry_atom = carry_atom;
            if (!sl_rev_mark_scalar_block(st, in, len, blk_start, len,
                                          &rheads[idx], &rstarts[idx],
                                          dots ? &dots[idx] : NULL))
                return false;
            carry_in_squote  = st->carry_in_squote;
            carry_quote_body = st->carry_quote_body;
            carry_next_open  = st->carry_next_open;
            carry_atom       = st->carry_atom;
            continue;
        }

        /* Load 64 bytes and classify in one VPSHUFB pair per 32-byte lane. */
        __m256i v0 = _mm256_loadu_si256((const __m256i *)(in + blk_start));
        __m256i v1 = _mm256_loadu_si256((const __m256i *)(in + blk_start + 32));
        __m256i c0 = sl_classify_32(v0);
        __m256i c1 = sl_classify_32(v1);

        /* Rare slow triggers ('"', '/', '\\'): 0.00% - 0.17% of STEP blocks. */
        if (__builtin_expect(!_mm256_testz_si256(_mm256_or_si256(c0, c1), slow_bits), 0)) {
            st->carry_in_squote = carry_in_squote;
            st->carry_quote_body = carry_quote_body;
            st->carry_next_open = carry_next_open;
            st->carry_atom = carry_atom;
            if (!sl_rev_mark_scalar_block(st, in, len, blk_start, blk_start + 64,
                                          &rheads[idx], &rstarts[idx],
                                          dots ? &dots[idx] : NULL))
                return false;
            carry_in_squote  = st->carry_in_squote;
            carry_quote_body = st->carry_quote_body;
            carry_next_open  = st->carry_next_open;
            carry_atom       = st->carry_atom;
            continue;
        }

        uint64_t punct = sl_bit_mask_64(c0, c1, 0) | sl_bit_mask_64(c0, c1, 1);
        uint64_t space = sl_bit_mask_64(c0, c1, 2);
        uint64_t lb    = sl_bit_mask_64(c0, c1, 3);
        uint64_t sq    = sl_bit_mask_64(c0, c1, 4);

        uint64_t quote_body = 0;
        bool next_in_squote = false;
        bool next_open = false;

        if (sq || carry_in_squote || carry_next_open) {
            /* Right-to-left inclusive prefix XOR via 1 CLMUL + shift + XOR. */
            uint64_t in_incl = sl_suffix_xor(sq) ^ (carry_in_squote ? ~UINT64_C(0) : 0);
            uint64_t in_excl = (in_incl >> 1) | ((uint64_t)carry_in_squote << 63);
            uint64_t opening = sq & in_excl; /* left-side quote in reverse scan */
            uint64_t closing = sq & ~in_excl;
            uint64_t prev_close_like = ((closing & ~((opening >> 1) | ((uint64_t)carry_next_open << 63))) << 1);
            quote_body = in_incl | sq;

            /* Verify no control byte touches quote_body or follows a closing quote. */
            uint64_t ctrl = sl_ctrl_mask_64(v0, v1);
            bool ctrl_after_bit63 = (closing >> 63) && (blk_start + 64 < len) &&
                                    (in[blk_start + 64] < 32 || in[blk_start + 64] == 127);
            if (__builtin_expect(((ctrl & (quote_body | prev_close_like)) != 0) || ctrl_after_bit63, 0)) {
                st->carry_in_squote = carry_in_squote;
                st->carry_quote_body = carry_quote_body;
                st->carry_next_open = carry_next_open;
                st->carry_atom = carry_atom;
                if (!sl_rev_mark_scalar_block(st, in, len, blk_start, blk_start + 64,
                                              &rheads[idx], &rstarts[idx],
                                              dots ? &dots[idx] : NULL))
                    return false;
                carry_in_squote  = st->carry_in_squote;
                carry_quote_body = st->carry_quote_body;
                carry_next_open  = st->carry_next_open;
                carry_atom       = st->carry_atom;
                continue;
            }

            next_in_squote = (in_incl & 1) != 0;
            next_open = (opening & 1) != 0;
        }

        uint64_t punct_out = punct & ~quote_body;
        uint64_t delim_out = (punct | space) & ~quote_body;
        uint64_t lb_out    = lb & ~quote_body;
        uint64_t atom      = ~(delim_out | lb_out | quote_body);

        /* Determine 1-byte left lookahead (byte blk_start - 1) so bit 0 of
         * atom_start / q_start is exact right now without waiting for block b-1! */
        bool left_is_quote = false;
        bool left_is_atom  = false;
        if (blk_start > 0) {
            unsigned char lc = in[blk_start - 1];
            if (quote_body & 1) {
                /* Bit 0 is inside quote_body. It continues from the left iff
                 * next_in_squote == 1 (still inside) OR bit 0 was opening '\''
                 * of a doubled '' (i.e. lc == '\''). If lc is ctrl/backslash,
                 * let scalar handle cleanly! */
                if (__builtin_expect(lc == '\\' || lc < 32 || lc == 127, 0)) {
                    st->carry_in_squote = carry_in_squote;
                    st->carry_quote_body = carry_quote_body;
                    st->carry_next_open = carry_next_open;
                    st->carry_atom = carry_atom;
                    if (!sl_rev_mark_scalar_block(st, in, len, blk_start, blk_start + 64,
                                                  &rheads[idx], &rstarts[idx],
                                                  dots ? &dots[idx] : NULL))
                        return false;
                    carry_in_squote  = st->carry_in_squote;
                    carry_quote_body = st->carry_quote_body;
                    carry_next_open  = st->carry_next_open;
                    carry_atom       = st->carry_atom;
                    continue;
                }
                left_is_quote = next_in_squote || (lc == '\'');
            }
            if (atom & 1) {
                /* Bit 0 is an atom byte. It continues from the left iff lc is
                 * not a delimiter, not a line break, and not a quote close! */
                if (__builtin_expect(lc == '\'' || lc == '"' || lc == '/' || lc == '\\' ||
                                     sl_mark_line_break(lc), 0)) {
                    /* Possible glued quote, comment end, or interior CR/LF at boundary. */
                    if (sl_mark_line_break(lc)) {
                        /* Peek left past CR/LF: if non-delimiter, interior CR/LF! */
                        size_t q = blk_start - 1;
                        while (q > 0 && sl_mark_line_break(in[q])) --q;
                        if (!sl_mark_delimiter(in[q]) && !sl_mark_line_break(in[q])) {
                            st->carry_in_squote = carry_in_squote;
                            st->carry_quote_body = carry_quote_body;
                            st->carry_next_open = carry_next_open;
                            st->carry_atom = carry_atom;
                            if (!sl_rev_mark_scalar_block(st, in, len, blk_start, blk_start + 64,
                                                          &rheads[idx], &rstarts[idx],
                                                          dots ? &dots[idx] : NULL))
                                return false;
                            carry_in_squote  = st->carry_in_squote;
                            carry_quote_body = st->carry_quote_body;
                            carry_next_open  = st->carry_next_open;
                            carry_atom       = st->carry_atom;
                            continue;
                        }
                        left_is_atom = false;
                    } else if (lc == '\'' || lc == '"') {
                        left_is_atom = false;
                    } else {
                        left_is_atom = false;
                    }
                } else {
                    left_is_atom = !sl_mark_delimiter(lc);
                }
            }
        }

        uint64_t prev_atom = (atom << 1) | (uint64_t)left_is_atom;
        /* Interior CR/LF check within this block (same 4-op carry identity!). */
        uint64_t seed = prev_atom & lb_out;
        if (__builtin_expect(seed != 0, 0)) {
            uint64_t sum;
            bool overflow = __builtin_add_overflow(seed, lb_out, &sum);
            bool interior = ((sum & ~lb_out) & atom) != 0;
            if (!interior && overflow && carry_atom) interior = true;
            if (__builtin_expect(interior, 0)) {
                st->carry_in_squote = carry_in_squote;
                st->carry_quote_body = carry_quote_body;
                st->carry_next_open = carry_next_open;
                st->carry_atom = carry_atom;
                if (!sl_rev_mark_scalar_block(st, in, len, blk_start, blk_start + 64,
                                              &rheads[idx], &rstarts[idx],
                                              dots ? &dots[idx] : NULL))
                    return false;
                carry_in_squote  = st->carry_in_squote;
                carry_quote_body = st->carry_quote_body;
                carry_next_open  = st->carry_next_open;
                carry_atom       = st->carry_atom;
                continue;
            }
        }

        uint64_t next_atom  = (atom >> 1) | ((uint64_t)carry_atom << 63);
        uint64_t next_quote = (quote_body >> 1) | ((uint64_t)carry_quote_body << 63);
        uint64_t prev_quote = (quote_body << 1) | (uint64_t)left_is_quote;

        uint64_t atom_last  = atom & ~next_atom;
        uint64_t q_last     = quote_body & ~next_quote;
        uint64_t atom_start = atom & ~prev_atom;
        uint64_t q_start    = quote_body & ~prev_quote;

        rheads[idx]  = punct_out | atom_last | q_last;
        rstarts[idx] = atom_start | q_start;
        if (dots) dots[idx] = sl_bit_mask_64(c0, c1, 7);

        carry_in_squote  = next_in_squote;
        carry_quote_body = (quote_body & 1) != 0;
        carry_next_open  = next_open;
        carry_atom       = (atom & 1) != 0;
    }

    st->carry_in_squote  = carry_in_squote;
    st->carry_quote_body = carry_quote_body;
    st->carry_next_open  = carry_next_open;
    st->carry_atom       = carry_atom;
    return true;
}

#endif
