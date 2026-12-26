#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <time.h>

#include "sl_presyntax.h"

extern int sl_map_file(const char *, unsigned char **, size_t *);
extern void sl_unmap_file(unsigned char *, size_t);
extern void gate(int);

static uint64_t now_ns(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) { perror("clock_gettime"); exit(EXIT_FAILURE); }
    return (uint64_t)t.tv_sec * UINT64_C(1000000000) + (uint64_t)t.tv_nsec;
}

static int run_error_suite(void) {
    struct { const char *name; const char *input; SlErrorKind want; } bad[] = {
        { "empty",            "",                                                    SL_ERR_SYNTAX  },
        { "bad-magic",        "ISO-99999-21;HEADER;ENDSEC;DATA;ENDSEC;END-ISO-10303-21;", SL_ERR_SYNTAX },
        { "missing-data",     "ISO-10303-21;HEADER;ENDSEC;END-ISO-10303-21;",        SL_ERR_SYNTAX  },
        { "unterm-quote",     "ISO-10303-21;HEADER;ENDSEC;DATA;#1=A('abc);ENDSEC;END-ISO-10303-21;", SL_ERR_LEXICAL },
        { "unterm-comment",   "ISO-10303-21;HEADER;/* oops",                         SL_ERR_LEXICAL },
        { "bare-slash",       "ISO-10303-21;HEADER;ENDSEC;DATA;#1=A(/);ENDSEC;END-ISO-10303-21;", SL_ERR_LEXICAL },
        { "bare-backslash",   "ISO-10303-21;HEADER;ENDSEC;DATA;#1=A(\\);ENDSEC;END-ISO-10303-21;", SL_ERR_LEXICAL },
        { "zero-ref",         "ISO-10303-21;HEADER;ENDSEC;DATA;#0=A();ENDSEC;END-ISO-10303-21;", SL_ERR_NUMERIC },
        { "bad-int",          "ISO-10303-21;HEADER;ENDSEC;DATA;#1=A(12x);ENDSEC;END-ISO-10303-21;", SL_ERR_NUMERIC },
        { "bad-real",         "ISO-10303-21;HEADER;ENDSEC;DATA;#1=A(1.2.3);ENDSEC;END-ISO-10303-21;", SL_ERR_NUMERIC },
        { "typed-arity-2",    "ISO-10303-21;HEADER;ENDSEC;DATA;#1=A(T(1,2));ENDSEC;END-ISO-10303-21;", SL_ERR_SYNTAX },
        { "trailing-garbage", "ISO-10303-21;HEADER;ENDSEC;DATA;#1=A();ENDSEC;END-ISO-10303-21;EXTRA", SL_ERR_SYNTAX },
    };

    SlLoadOptions opt = sl_default_options();
    opt.threads = 1;
    size_t n = sizeof(bad) / sizeof(bad[0]);
    for (size_t i = 0; i < n; ++i) {
        SlSlab slab;
        SlError err;
        bool ok = sl_load_slab((const unsigned char *)bad[i].input, strlen(bad[i].input),
                               &opt, &slab, &err);
        if (ok) {
            fprintf(stderr, "FAIL [%s]: expected error kind %d, got ok\n", bad[i].name, bad[i].want);
            sl_slab_free(&slab);
            return EXIT_FAILURE;
        }
        if (err.kind != bad[i].want || !err.message) {
            fprintf(stderr, "FAIL [%s]: got kind=%d msg=%s at byte %zu, want kind=%d\n",
                    bad[i].name, err.kind, err.message ? err.message : "(null)",
                    err.byte_offset, bad[i].want);
            return EXIT_FAILURE;
        }
    }

    /* Valid small exchange + entity_starts verification */
    const char *good =
        "ISO-10303-21;\r\nHEADER;FILE_DESCRIPTION((''),'2;1');ENDSEC;\r\n"
        "DATA;\r\n#10=CARTESIAN_POINT('',(1.,2.,3.));\r\n"
        "#20=DIRECTION('z',(0.,0.,1.));\r\nENDSEC;\r\nEND-ISO-10303-21;\r\n";
    opt.record_entity_starts = true;
    SlSlab slab;
    SlError err;
    if (!sl_load_slab((const unsigned char *)good, strlen(good), &opt, &slab, &err)) {
        fprintf(stderr, "FAIL [good]: %s at %zu\n", err.message, err.byte_offset);
        return EXIT_FAILURE;
    }
    if (slab.entities != 2 || !slab.entity_starts ||
        memcmp(good + slab.entity_starts[0], "#10=", 4) != 0 ||
        memcmp(good + slab.entity_starts[1], "#20=", 4) != 0) {
        fprintf(stderr, "FAIL [good entity_starts]\n");
        sl_slab_free(&slab);
        return EXIT_FAILURE;
    }
    sl_slab_free(&slab);

    /* Multi-DATA section + adversarial ";\n#" inside a multi-line quoted string (>256 KiB) */
    {
        const char *multi =
            "ISO-10303-21;HEADER;ENDSEC;DATA;#1=A(1);ENDSEC;DATA;#2=B(2);ENDSEC;END-ISO-10303-21;";
        SlSegmentedSlab seg;
        opt.threads = 4;
        if (!sl_load_segmented_slab((const unsigned char *)multi, strlen(multi), &opt, &seg, &err) ||
            seg.total_entities != 2) {
            fprintf(stderr, "FAIL [multi-DATA segmented]: %s\n", err.message ? err.message : "count");
            return EXIT_FAILURE;
        }
        sl_segmented_slab_free(&seg);

        /* Adversarial 300 KiB file where a quoted string spans the midpoint and contains ";\n#99=FAKE();" */
        size_t big_cap = 320000;
        char *big = malloc(big_cap);
        size_t p = 0;
        p += (size_t)snprintf(big + p, big_cap - p, "ISO-10303-21;\nHEADER;ENDSEC;\nDATA;\n#1=BIG('");
        for (size_t i = 0; i < 6000; ++i)
            p += (size_t)snprintf(big + p, big_cap - p, "padding_line_%04zu;\n#99=FAKE();\n", i);
        p += (size_t)snprintf(big + p, big_cap - p, "');\n#2=AFTER(42);\nENDSEC;\nEND-ISO-10303-21;\n");
        opt.threads = 4;
        if (!sl_load_segmented_slab((const unsigned char *)big, p, &opt, &seg, &err) ||
            seg.total_entities != 2 || seg.segment_count != 1) {
            fprintf(stderr, "FAIL [adversarial fake split]: ok-ents=%zu segs=%zu err=%s\n",
                    seg.total_entities, seg.segment_count, err.message ? err.message : "none");
            free(big);
            return EXIT_FAILURE;
        }
        sl_segmented_slab_free(&seg);
        free(big);
    }

    printf("error-suite: PASS (%zu malformed cases + multi-DATA + adversarial fake-split fallback)\n", n);
    return EXIT_SUCCESS;
}

static int run_verify_file(const char *path) {
    unsigned char *in = NULL;
    size_t len = 0;
    if (sl_map_file(path, &in, &len)) { perror("mmap"); return EXIT_FAILURE; }

    SlLoadOptions o1 = sl_default_options();
    o1.threads = 1;
    o1.cpu0 = 8;
    SlSlab s1;
    SlError err;
    if (!sl_load_slab(in, len, &o1, &s1, &err)) {
        fprintf(stderr, "FAIL 1c: kind=%d byte=%zu msg=%s\n", err.kind, err.byte_offset, err.message);
        return EXIT_FAILURE;
    }

    SlLoadOptions o2 = sl_default_options();
    o2.threads = 2;
    o2.cpu0 = 8;
    o2.cpu1 = 9;
    o2.record_entity_starts = true;
    SlSlab s2;
    if (!sl_load_slab(in, len, &o2, &s2, &err)) {
        fprintf(stderr, "FAIL 2c: kind=%d byte=%zu msg=%s\n", err.kind, err.byte_offset, err.message);
        return EXIT_FAILURE;
    }

    if (!sl_slabs_equivalent(s1.words, s1.word_count, s1.root_slot,
                             s2.words, s2.word_count, s2.root_slot)) {
        fprintf(stderr, "FAIL: 1c vs 2c slabs NOT equivalent!\n");
        return EXIT_FAILURE;
    }

    /* Verify ALL entity_starts[i] point to '#' and are strictly increasing! */
    if (!s2.entity_starts) { fprintf(stderr, "FAIL: missing entity_starts\n"); return EXIT_FAILURE; }
    for (size_t i = 0; i < s2.entities; ++i) {
        size_t pos = (size_t)s2.entity_starts[i];
        if (pos >= len || in[pos] != '#') {
            fprintf(stderr, "FAIL: entity_starts[%zu]=%zu is not '#'\n", i, pos);
            return EXIT_FAILURE;
        }
        if (i > 0 && s2.entity_starts[i] <= s2.entity_starts[i - 1]) {
            fprintf(stderr, "FAIL: entity_starts not strictly increasing at %zu\n", i);
            return EXIT_FAILURE;
        }
    }

    /* Also verify sl_load_dual_slab + sl_load_slab_recover on healthy input */
    SlDualSlab dual;
    if (!sl_load_dual_slab(in, len, &o2, &dual, &err)) {
        fprintf(stderr, "FAIL dual: %s\n", err.message);
        return EXIT_FAILURE;
    }
    if (dual.fwd_entity_count + dual.rev_entity_count != s1.entities) {
        fprintf(stderr, "FAIL dual entity count mismatch\n");
        return EXIT_FAILURE;
    }

    SlRecoverResult rec;
    if (!sl_load_slab_recover(in, len, &o2, &rec, &err) || rec.status != SL_RECOVER_COMPLETE ||
        rec.slab.fwd_entity_count + rec.slab.rev_entity_count != s1.entities) {
        fprintf(stderr, "FAIL recover healthy: status=%d count=%zu want=%zu\n",
                rec.status, rec.slab.fwd_entity_count + rec.slab.rev_entity_count, s1.entities);
        return EXIT_FAILURE;
    }

    /* Verify 8-thread zero-copy sl_load_segmented_slab + global entity_starts + early segment free */
    SlLoadOptions o8 = o2;
    o8.threads = 8;
    o8.cpu0 = 8;
    SlSegmentedSlab seg;
    if (!sl_load_segmented_slab(in, len, &o8, &seg, &err) ||
        seg.total_entities != s1.entities || seg.segment_count != 8) {
        fprintf(stderr, "FAIL 8c segmented: segs=%zu ents=%zu want=%zu err=%s\n",
                seg.segment_count, seg.total_entities, s1.entities, err.message ? err.message : "none");
        return EXIT_FAILURE;
    }
    size_t gidx = 0;
    for (size_t k = 0; k < seg.segment_count; ++k) {
        for (size_t j = 0; j < seg.segments[k].entity_count; ++j, ++gidx) {
            if (seg.segments[k].entity_starts[j] != s2.entity_starts[gidx]) {
                fprintf(stderr, "FAIL 8c entity_starts mismatch at %zu\n", gidx);
                return EXIT_FAILURE;
            }
        }
        sl_segment_free(&seg.segments[k]); /* test incremental early segment release! */
    }
    sl_segmented_slab_free(&seg);
    printf("verify-file: PASS (%zu bytes, %zu entities, %zu words, 1c==2c tree eq, "
           "all %zu entity_starts exact across 2c & 8c-segmented, dual + recover PASS)\n",
           len, s2.entities, s2.word_count, s2.entities);

    sl_slab_free(&s1);
    sl_slab_free(&s2);
    sl_dual_slab_free(&dual);
    sl_recover_result_free(&rec);
    sl_unmap_file(in, len);
    return EXIT_SUCCESS;
}

int main(int argc, char **argv) {
    if (argc == 2 && strcmp(argv[1], "--self-test") == 0) {
        return run_error_suite();
    }
    if (argc == 3 && strcmp(argv[1], "--verify") == 0) {
        return run_verify_file(argv[2]);
    }
    if (argc == 3 && strncmp(argv[1], "--bench-", 8) == 0) {
        const char *mode = argv[1] + 8;
        SlLoadOptions opt = sl_default_options();
        opt.cpu0 = getenv("SL_CPU0") ? atoi(getenv("SL_CPU0")) : 8;
        opt.cpu1 = getenv("SL_CPU1") ? atoi(getenv("SL_CPU1")) : 9;
        if (getenv("SL_THREADS")) opt.threads = (uint32_t)atoi(getenv("SL_THREADS"));

        unsigned char *in = NULL;
        size_t len = 0;
        gate(1);
        uint64_t t0 = now_ns();
        if (sl_map_file(argv[2], &in, &len)) { perror("mmap"); return EXIT_FAILURE; }
        SlError err;

        if (strcmp(mode, "dual") == 0 || strcmp(mode, "dual-starts") == 0) {
            opt.record_entity_starts = (strcmp(mode, "dual-starts") == 0);
            SlDualSlab dual;
            if (!sl_load_dual_slab(in, len, &opt, &dual, &err)) {
                fprintf(stderr, "err %d at %zu: %s\n", err.kind, err.byte_offset, err.message);
                return EXIT_FAILURE;
            }
            uint64_t t1 = now_ns();
            gate(0);
            struct rusage ru; getrusage(RUSAGE_SELF, &ru);
            printf("mode=%s\nload_seconds=%.9f\nbuild_seconds=%.9f\nfinalize_seconds=0.000000000\n",
                   mode, (t1 - t0) / 1e9, dual.build_ns / 1e9);
            printf("entities=%zu\nwords=%zu\npeak_rss_kib=%ld\n",
                   dual.fwd_entity_count + dual.rev_entity_count,
                   dual.fwd_word_count + dual.rev_word_count, ru.ru_maxrss);
            sl_dual_slab_free(&dual);
        } else {
            opt.hint_hugepage = (strcmp(mode, "unified-hp") == 0);
            opt.record_entity_starts = (strcmp(mode, "unified-starts") == 0);
            SlSlab slab;
            if (!sl_load_slab(in, len, &opt, &slab, &err)) {
                fprintf(stderr, "err %d at %zu: %s\n", err.kind, err.byte_offset, err.message);
                return EXIT_FAILURE;
            }
            uint64_t t1 = now_ns();
            gate(0);
            struct rusage ru; getrusage(RUSAGE_SELF, &ru);
            printf("mode=%s\nload_seconds=%.9f\nbuild_seconds=%.9f\nfinalize_seconds=%.9f\n",
                   mode, (t1 - t0) / 1e9, slab.build_ns / 1e9, slab.finalize_ns / 1e9);
            printf("entities=%zu\nwords=%zu\npeak_rss_kib=%ld\n",
                   slab.entities, slab.word_count, ru.ru_maxrss);
            sl_slab_free(&slab);
        }
        sl_unmap_file(in, len);
        return EXIT_SUCCESS;
    }

    fprintf(stderr,
            "usage:\n"
            "  %s --self-test\n"
            "  %s --verify INPUT\n"
            "  %s --bench-{unified|unified-hp|unified-starts|dual|dual-starts} INPUT\n",
            argv[0], argv[0], argv[0]);
    return EXIT_FAILURE;
}
