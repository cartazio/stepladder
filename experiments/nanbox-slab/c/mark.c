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

#include "mark-avx2.h"

extern int sl_map_file(const char *, unsigned char **, size_t *);
extern void sl_unmap_file(unsigned char *, size_t);
extern void gate(int);

static uint64_t now_ns(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) { perror("clock_gettime"); exit(EXIT_FAILURE); }
    return (uint64_t)t.tv_sec * UINT64_C(1000000000) + (uint64_t)t.tv_nsec;
}

/* Independent reference scalar lexer matching scan.c / produce.c byte-for-byte. */
typedef struct {
    size_t start;
    size_t end;
    bool is_punct;
    bool has_dot;
} RefLexeme;

typedef struct {
    RefLexeme *items;
    size_t count;
    size_t cap;
    const char *error;
} RefList;

static void ref_push(RefList *r, RefLexeme item) {
    if (r->count == r->cap) {
        r->cap = r->cap ? r->cap * 2 : 64;
        r->items = realloc(r->items, r->cap * sizeof(RefLexeme));
        if (!r->items) { perror("realloc"); exit(EXIT_FAILURE); }
    }
    r->items[r->count++] = item;
}

static RefList ref_lex(const unsigned char *in, size_t len) {
    RefList out = {0};
    SlMarkState err = {0};
    size_t p = 0;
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
                    p = sl_mark_comment_end(&err, in, len, q + 1);
                    if (err.error) { out.error = err.error; return out; }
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
        if (p == len) break;
        unsigned char c = in[p];
        if (sl_mark_punct(c)) {
            ref_push(&out, (RefLexeme){p, p + 1, true, false});
            ++p;
            continue;
        }
        if (c == '/' || c == '\\') {
            out.error = "unexpected delimiter";
            return out;
        }
        if (c == '\'' || c == '"') {
            size_t end = sl_mark_quote_end_from(&err, in, len, c, p + 1);
            if (err.error) { out.error = err.error; return out; }
            bool dot = false;
            for (size_t k = p; k < end; ++k) if (in[k] == '.') dot = true;
            ref_push(&out, (RefLexeme){p, end, false, dot});
            p = end;
            continue;
        }
        size_t start = p, end = p;
        for (size_t q = start; q < len; ++q) {
            unsigned char ch = in[q];
            if (sl_mark_line_break(ch)) continue;
            if (sl_mark_delimiter(ch)) break;
            end = q + 1;
        }
        if (end == start) { out.error = "expected token"; return out; }
        bool dot = false;
        for (size_t k = start; k < end; ++k) if (in[k] == '.') dot = true;
        ref_push(&out, (RefLexeme){start, end, false, dot});
        p = end;
    }
    return out;
}

static bool bit_range_has_dot(const uint64_t *dots, size_t start, size_t end) {
    size_t sb = start >> 6, eb = (end - 1) >> 6;
    uint64_t lo_mask = ~UINT64_C(0) << (start & 63);
    uint64_t hi_mask = ~UINT64_C(0) >> (63 - ((end - 1) & 63));
    if (sb == eb) return (dots[sb] & lo_mask & hi_mask) != 0;
    if (dots[sb] & lo_mask) return true;
    for (size_t b = sb + 1; b < eb; ++b)
        if (dots[b]) return true;
    return (dots[eb] & hi_mask) != 0;
}

/* Verify both whole-file marking and chunk-tiled marking against ref_lex. */
static bool verify_buffer(const char *label, const unsigned char *in, size_t len,
                          size_t chunk_blocks) {
    RefList ref = ref_lex(in, len);
    size_t nwords = (len >> 6) + 1;
    uint64_t *starts = calloc(nwords, sizeof(uint64_t));
    uint64_t *ends   = calloc(nwords, sizeof(uint64_t));
    uint64_t *dots   = calloc(nwords, sizeof(uint64_t));
    if (!starts || !ends || !dots) { perror("calloc"); exit(EXIT_FAILURE); }

    SlMarkState st;
    sl_mark_init(&st);
    bool ok = true;
    if (chunk_blocks == 0) {
        ok = sl_mark_blocks(&st, in, len, 0, nwords, starts, ends, dots) &&
             sl_mark_finish(&st, len, 0, ends);
    } else {
        for (size_t b = 0; b < nwords && ok; b += chunk_blocks) {
            size_t cnt = nwords - b < chunk_blocks ? nwords - b : chunk_blocks;
            ok = sl_mark_blocks(&st, in, len, b, cnt, starts + b, ends + b, dots + b);
        }
        if (ok) ok = sl_mark_finish(&st, len, 0, ends);
    }

    if (ref.error) {
        if (ok) {
            fprintf(stderr, "FAIL [%s chunk=%zu]: expected error '%s', got ok\n",
                    label, chunk_blocks, ref.error);
            free(ref.items); free(starts); free(ends); free(dots);
            return false;
        }
        free(ref.items); free(starts); free(ends); free(dots);
        return true;
    }
    if (!ok) {
        fprintf(stderr, "FAIL [%s chunk=%zu]: unexpected error '%s' at byte %zu\n",
                label, chunk_blocks, st.error ? st.error : "?", st.error_pos);
        free(ref.items); free(starts); free(ends); free(dots);
        return false;
    }

    /* Decode starts[] + ends[] bitstreams in lockstep and compare every lexeme. */
    size_t sb = 0, eb = 0;
    uint64_t sw = starts[0], ew = ends[0];
    size_t idx = 0;
    for (;;) {
        while (!sw && sb + 1 < nwords) sw = starts[++sb];
        if (!sw) break;
        size_t s = (sb << 6) + (size_t)__builtin_ctzll(sw);
        sw &= sw - 1;
        bool punct = sl_mark_punct(in[s]);
        size_t e = s + 1;
        if (!punct) {
            while (!ew && eb + 1 < nwords) ew = ends[++eb];
            if (!ew) {
                fprintf(stderr, "FAIL [%s chunk=%zu]: missing end bit for start=%zu\n",
                        label, chunk_blocks, s);
                free(ref.items); free(starts); free(ends); free(dots);
                return false;
            }
            e = (eb << 6) + (size_t)__builtin_ctzll(ew);
            ew &= ew - 1;
        }
        if (idx >= ref.count) {
            fprintf(stderr, "FAIL [%s chunk=%zu]: extra lexeme [%zu,%zu) at idx=%zu\n",
                    label, chunk_blocks, s, e, idx);
            free(ref.items); free(starts); free(ends); free(dots);
            return false;
        }
        RefLexeme want = ref.items[idx];
        bool got_dot = !punct && bit_range_has_dot(dots, s, e);
        if (want.start != s || want.end != e || want.is_punct != punct || want.has_dot != got_dot) {
            fprintf(stderr,
                    "FAIL [%s chunk=%zu] idx=%zu: want [%zu,%zu) punct=%d dot=%d, "
                    "got [%zu,%zu) punct=%d dot=%d\n",
                    label, chunk_blocks, idx,
                    want.start, want.end, want.is_punct, want.has_dot,
                    s, e, punct, got_dot);
            free(ref.items); free(starts); free(ends); free(dots);
            return false;
        }
        ++idx;
    }
    while (!ew && eb + 1 < nwords) ew = ends[++eb];
    if (ew || idx != ref.count) {
        fprintf(stderr, "FAIL [%s chunk=%zu]: count mismatch got=%zu want=%zu leftover_ew=%" PRIx64 "\n",
                label, chunk_blocks, idx, ref.count, ew);
        free(ref.items); free(starts); free(ends); free(dots);
        return false;
    }

    free(ref.items); free(starts); free(ends); free(dots);
    return true;
}

static bool run_case(const char *label, const unsigned char *buf, size_t len) {
    return verify_buffer(label, buf, len, 0) &&
           verify_buffer(label, buf, len, 1) &&
           verify_buffer(label, buf, len, 64);
}

static int run_self_test(void) {
    const char *cases[] = {
        "ISO-10303-21;\r\nHEADER;ENDSEC;DATA;#1=A('',1,2.5,(3,4));ENDSEC;END-ISO-10303-21;\r\n",
        "#1=FOO('','''','''a','a''b','a''''b','(;,=)',\"0F1A\");",
        "#1=ESC('a\\\\b','a\\S\\'b','\\PA\\','\\X2\\0041\\X0\\','\\N\\','\\F\\','not\\'escape');",
        "/* c1 */ #1=/* multi\r\n * line *\r\n/ comment */FOO(\\N\\1,\\F\\2,\\\r\nN\r\n\\3);",
        "#1=CTRL('a\r\nb','a'\r\n'b','a'\r\n,1,'x\x01y\x7fz');",
        "#1=SPLIT(#12\r\n34,1.2\r\n345,foo\r\nbar,999\r\n,888);",
        "#1=GLUED(foo'bar',123);",
        "ISO-10303-21;HEADER;ENDSEC;DATA;#1=NO_SEMI_AT_EOF",
        /* Error cases */
        "#1=UNTERM('abc",
        "#1=UNTERM_DQ(\"0F",
        "#1=UNTERM_CMT(/* abc",
        "#1=BARE_SLASH(/);",
        "#1=BARE_BS(\\);",
    };
    size_t ncases = sizeof(cases) / sizeof(cases[0]);
    for (size_t i = 0; i < ncases; ++i) {
        char label[64];
        snprintf(label, sizeof(label), "fixed-%zu", i);
        if (!run_case(label, (const unsigned char *)cases[i], strlen(cases[i])))
            return EXIT_FAILURE;
    }

    /* Boundary-sweeping tests: slide every tricky pattern across byte 63/64 and 127/128! */
    const char *patterns[] = {
        "''",
        "''''",
        "'a''b'",
        "'a'\r\n'b'",
        "'a'\r\n,",
        "'a\\S\\'b'",
        "\"0A1B\"",
        "/* *\r\n/ */",
        "\\\r\nN\r\n\\",
        "#12\r\n34,",
        "#1234\r\n,",
        "foo'bar',",
        "123.456,",
    };
    size_t npat = sizeof(patterns) / sizeof(patterns[0]);
    unsigned char buf[256];
    for (size_t p = 0; p < npat; ++p) {
        size_t plen = strlen(patterns[p]);
        for (size_t pad = 48; pad <= 72; ++pad) {
            memset(buf, ' ', pad);
            memcpy(buf + pad, patterns[p], plen);
            size_t total = pad + plen;
            char label[96];
            snprintf(label, sizeof(label), "slide-p%zu-pad%zu-eof", p, pad);
            if (!run_case(label, buf, total)) return EXIT_FAILURE;
            /* Also with trailing tokens so pattern is strictly interior. */
            const char *tail = ",#99=END(0.,1.);\r\n";
            size_t tlen = strlen(tail);
            memcpy(buf + total, tail, tlen);
            snprintf(label, sizeof(label), "slide-p%zu-pad%zu-mid", p, pad);
            if (!run_case(label, buf, total + tlen)) return EXIT_FAILURE;
        }
    }
    /* Exact lengths 0, 1, 63, 64, 65, 127, 128, 129 */
    size_t lens[] = {0, 1, 63, 64, 65, 127, 128, 129};
    for (size_t i = 0; i < sizeof(lens)/sizeof(lens[0]); ++i) {
        size_t L = lens[i];
        for (size_t j = 0; j < L; ++j) buf[j] = (j % 5 == 4) ? ',' : 'A';
        char label[64];
        snprintf(label, sizeof(label), "exact-len-%zu", L);
        if (!run_case(label, buf, L)) return EXIT_FAILURE;
    }

    printf("self-test: PASS (%zu fixed + %zu boundary-slide + %zu exact-len cases, x3 chunk modes)\n",
           ncases, npat * 25 * 2, sizeof(lens)/sizeof(lens[0]));
    return EXIT_SUCCESS;
}

/* Classic simdjson-style Stage-1 extraction of set bits into uint32_t offsets. */
SL_MARK_TARGET static inline size_t extract_bits_u32(uint64_t bits, uint32_t base, uint32_t *out) {
    size_t n = 0;
    while (bits) {
        out[n++] = base + (uint32_t)_tzcnt_u64(bits);
        bits = _blsr_u64(bits);
    }
    return n;
}

int main(int argc, char **argv) {
    if (argc == 2 && strcmp(argv[1], "--self-test") == 0) {
        return run_self_test();
    }
    if (argc != 3) {
        fprintf(stderr,
                "usage:\n"
                "  %s --self-test\n"
                "  %s --verify INPUT\n"
                "  %s --bench-bits INPUT\n"
                "  %s --bench-bits-dots INPUT\n"
                "  %s --bench-idx INPUT\n",
                argv[0], argv[0], argv[0], argv[0], argv[0]);
        return EXIT_FAILURE;
    }

    const char *mode = argv[1];
    unsigned char *input = NULL;
    size_t length = 0;

    if (strcmp(mode, "--verify") == 0) {
        if (sl_map_file(argv[2], &input, &length)) { perror("mmap"); return EXIT_FAILURE; }
        bool ok = verify_buffer("whole-file", input, length, 0) &&
                  verify_buffer("chunk-64blk", input, length, 64);
        sl_unmap_file(input, length);
        if (!ok) return EXIT_FAILURE;
        printf("verify: PASS (%zu bytes, whole-file + 4KiB-chunked exact parity)\n", length);
        return EXIT_SUCCESS;
    }

    bool with_dots = strcmp(mode, "--bench-bits-dots") == 0;
    bool mode_bits = strcmp(mode, "--bench-bits") == 0 || with_dots;
    bool mode_idx  = strcmp(mode, "--bench-idx") == 0;
    if (!mode_bits && !mode_idx) {
        fprintf(stderr, "unknown mode: %s\n", mode);
        return EXIT_FAILURE;
    }

    gate(1);
    uint64_t t0 = now_ns();
    if (sl_map_file(argv[2], &input, &length)) { perror("mmap"); return EXIT_FAILURE; }
    uint64_t t_map = now_ns();

    size_t nwords = (length >> 6) + 1;
    uint64_t total_starts = 0, total_ends = 0;

    if (mode_bits) {
        uint64_t *starts = malloc(nwords * sizeof(uint64_t));
        uint64_t *ends   = malloc(nwords * sizeof(uint64_t));
        uint64_t *dots   = with_dots ? malloc(nwords * sizeof(uint64_t)) : NULL;
        if (!starts || !ends || (with_dots && !dots)) { perror("malloc"); return EXIT_FAILURE; }
        SlMarkState st;
        sl_mark_init(&st);
        if (!sl_mark_blocks(&st, input, length, 0, nwords, starts, ends, dots) ||
            !sl_mark_finish(&st, length, 0, ends)) {
            fprintf(stderr, "byte %zu: %s\n", st.error_pos, st.error);
            return EXIT_FAILURE;
        }
        uint64_t t1 = now_ns();
        gate(0);
        for (size_t b = 0; b < nwords; ++b) {
            total_starts += (uint64_t)__builtin_popcountll(starts[b]);
            total_ends   += (uint64_t)__builtin_popcountll(ends[b]);
        }
        double mark_s = (double)(t1 - t_map) / 1e9;
        double load_s = (double)(t1 - t0) / 1e9;
        printf("kernel=C-mark-bits; dots=%d\n", with_dots ? 1 : 0);
        printf("load_seconds=%.9f\nmmap_seconds=%.9f\nmark_seconds=%.9f\n",
               load_s, (double)(t_map - t0) / 1e9, mark_s);
        printf("input_bytes=%zu\nmark_GB_per_second=%.3f\n",
               length, (double)length / (double)(t1 - t_map));
        printf("output_bytes=%zu\nlexeme_starts=%" PRIu64 "\ntoken_ends=%" PRIu64 "\ninterior_breaks=%d\n",
               nwords * sizeof(uint64_t) * (with_dots ? 3 : 2),
               total_starts, total_ends, st.any_interior_break ? 1 : 0);
        free(starts); free(ends); free(dots);
    } else {
        /* Chunk-mark 64 blocks (4 KiB) in L1, then extract uint32_t structural offsets. */
        enum { CHUNK = 64 };
        uint64_t c_starts[CHUNK], c_ends[CHUNK];
        /* Worst case: every byte is a start and an end (cap = length + 1).
         * For STEP (~17 marks/64B), allocate length/2 initially and grow if needed. */
        size_t scap = length / 2 + 1024;
        size_t ecap = length / 4 + 1024;
        uint32_t *s_idx = malloc(scap * sizeof(uint32_t));
        uint32_t *e_idx = malloc(ecap * sizeof(uint32_t));
        if (!s_idx || !e_idx) { perror("malloc"); return EXIT_FAILURE; }
        size_t sn = 0, en = 0;

        SlMarkState st;
        sl_mark_init(&st);
        for (size_t b = 0; b < nwords; b += CHUNK) {
            size_t cnt = nwords - b < CHUNK ? nwords - b : CHUNK;
            if (!sl_mark_blocks(&st, input, length, b, cnt, c_starts, c_ends, NULL)) {
                fprintf(stderr, "byte %zu: %s\n", st.error_pos, st.error);
                return EXIT_FAILURE;
            }
            if (b + cnt == nwords) {
                if (!sl_mark_finish(&st, length, b, c_ends)) {
                    fprintf(stderr, "byte %zu: %s\n", st.error_pos, st.error);
                    return EXIT_FAILURE;
                }
            }
            if (sn + cnt * 64 > scap) {
                scap = scap * 2 + cnt * 64;
                s_idx = realloc(s_idx, scap * sizeof(uint32_t));
                if (!s_idx) { perror("realloc"); return EXIT_FAILURE; }
            }
            if (en + cnt * 64 > ecap) {
                ecap = ecap * 2 + cnt * 64;
                e_idx = realloc(e_idx, ecap * sizeof(uint32_t));
                if (!e_idx) { perror("realloc"); return EXIT_FAILURE; }
            }
            for (size_t i = 0; i < cnt; ++i) {
                uint32_t base = (uint32_t)((b + i) << 6);
                sn += extract_bits_u32(c_starts[i], base, s_idx + sn);
                en += extract_bits_u32(c_ends[i], base, e_idx + en);
            }
        }
        uint64_t t1 = now_ns();
        gate(0);
        double mark_s = (double)(t1 - t_map) / 1e9;
        double load_s = (double)(t1 - t0) / 1e9;
        printf("kernel=C-mark-u32-idx\n");
        printf("load_seconds=%.9f\nmmap_seconds=%.9f\nmark_seconds=%.9f\n",
               load_s, (double)(t_map - t0) / 1e9, mark_s);
        printf("input_bytes=%zu\nmark_GB_per_second=%.3f\n",
               length, (double)length / (double)(t1 - t_map));
        printf("output_bytes=%zu\nlexeme_starts=%zu\ntoken_ends=%zu\ninterior_breaks=%d\n",
               (sn + en) * sizeof(uint32_t), sn, en, st.any_interior_break ? 1 : 0);
        free(s_idx); free(e_idx);
    }

    sl_unmap_file(input, length);
    return EXIT_SUCCESS;
}
