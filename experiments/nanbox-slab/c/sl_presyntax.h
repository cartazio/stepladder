#ifndef STEPLADDER_PRESYNTAX_H
#define STEPLADDER_PRESYNTAX_H

/* Stepladder C Pre-Syntax Library (cbits-ready, exit-free, thread-safe).
 *
 * Loads ISO-10303-21 (STEP Part 21) exchange files directly from a byte buffer
 * into NaN-boxed 64-bit word slabs matching Stepladder.Syntax.Slot / Slab.hs.
 *
 * Two strict output shapes + one bi-directional recovery shape:
 *   1. sl_load_slab()         -> single standard 0-based SlSlab (unified)
 *   2. sl_load_dual_slab()    -> zero-copy 2-segment SlDualSlab (no finalize copy)
 *   3. sl_load_slab_recover() -> Complete or Damaged { prefix, suffix, [lo, hi) }
 *
 * No exit(), no stderr prints, no global setlocale() mutation (uses strtod_l).
 * Every error returns a structured SlError and releases all internal allocations.
 */

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef enum {
    SL_OK = 0,
    SL_ERR_LEXICAL = 1,   /* unterminated quote/comment, bare '/' or '\\' */
    SL_ERR_SYNTAX  = 2,   /* unexpected punctuation/keyword, bad arity, incomplete */
    SL_ERR_NUMERIC = 3,   /* invalid decimal/real, overflow, NaN, #0 reference */
    SL_ERR_LIMIT   = 4,   /* 48-bit word offset or 56-bit header count overflow */
    SL_ERR_ALLOC   = 5,   /* memory allocation failure */
    SL_ERR_THREAD  = 6    /* pthread creation failure */
} SlErrorKind;

typedef struct {
    SlErrorKind kind;
    size_t      byte_offset;
    const char *message;  /* static NUL-terminated string, never owned by caller */
} SlError;

typedef struct {
    uint32_t threads;              /* 1 = 1-core fwd L1-16K; 2 = 2-head dragon (0 -> 2) */
    int      cpu0;                 /* >= 0 pins thread 0; < 0 leaves unpinned */
    int      cpu1;                 /* >= 0 pins thread 1; < 0 leaves unpinned */
    bool     record_entity_starts; /* populate entity_starts[entities] sidecar */
    bool     hint_hugepage;        /* MADV_HUGEPAGE on finalized unified slab */
} SlLoadOptions;

static inline SlLoadOptions sl_default_options(void) {
    return (SlLoadOptions){
        .threads = 2,
        .cpu0 = -1,
        .cpu1 = -1,
        .record_entity_starts = false,
        .hint_hugepage = false,
    };
}

/* Standard unified 0-based Stepladder.Syntax.Slab. */
typedef struct {
    uint64_t *words;         /* 0-based NaN-boxed slab [0 .. word_count) */
    size_t    word_count;
    uint64_t  root_slot;
    size_t    entities;
    size_t    objects;
    size_t    fwd_entities;  /* entities parsed by Head 0 */
    size_t    rev_entities;  /* entities parsed by Head 1 */
    uint64_t *entity_starts; /* NULL unless options.record_entity_starts; len = entities */
    uint64_t  build_ns;
    uint64_t  finalize_ns;
} SlSlab;

/* Zero-copy 2-segment DualSlab: eliminates the final unified copy + relocation.
 * Forward segment uses standard 0-based offsets in fwd_words[0 .. fwd_word_count).
 * Reverse segment uses end-based offsets `d` addressing rev_words[rev_word_count - d]. */
typedef struct {
    uint64_t       *fwd_words;
    size_t          fwd_word_count;
    uint64_t       *rev_buf;          /* owning base allocation (freed by sl_dual_slab_free) */
    const uint64_t *rev_words;        /* view: rev_buf + rev_cap - rev_word_count */
    size_t          rev_word_count;
    uint64_t       *fwd_entities;     /* fwd_entity_count ASSIGNMENT refs (0-based) */
    size_t          fwd_entity_count;
    uint64_t       *rev_entities;     /* rev_entity_count ASSIGNMENT refs (end-based, rev order) */
    size_t          rev_entity_count;
    uint64_t        header_ref;       /* 0-based in fwd_words */
    uint64_t        section_params;   /* 0-based in fwd_words or MISSING */
    size_t          objects;
    uint64_t       *entity_starts;    /* NULL unless options.record_entity_starts; forward order */
    uint64_t        build_ns;
} SlDualSlab;

typedef enum {
    SL_RECOVER_COMPLETE = 0,
    SL_RECOVER_DAMAGED  = 1
} SlRecoverStatus;

typedef struct {
    SlRecoverStatus status;
    SlDualSlab      slab;        /* valid prefix (fwd_*) + valid suffix (rev_*) */
    size_t          damaged_lo;  /* byte offset immediately after last valid fwd entity */
    size_t          damaged_hi;  /* byte offset of earliest valid rev entity */
    SlError         fwd_error;
    SlError         rev_error;
} SlRecoverResult;

/* Strict load into a single unified 0-based SlSlab.
 * Returns true on success (fills *out); false on error (fills *err, no leaks). */
bool sl_load_slab(
    const unsigned char *input,
    size_t length,
    const SlLoadOptions *options,
    SlSlab *out,
    SlError *err);

void sl_slab_free(SlSlab *slab);

/* Strict load into a zero-copy 2-segment SlDualSlab (skips unified finalize copy).
 * Returns true on success; false on error (fills *err, no leaks). */
bool sl_load_dual_slab(
    const unsigned char *input,
    size_t length,
    const SlLoadOptions *options,
    SlDualSlab *out,
    SlError *err);

void sl_dual_slab_free(SlDualSlab *slab);

/* Meet-in-the-middle bi-directional recovery load.
 * Always returns true unless allocation/thread setup itself fails (fills *err).
 * On damaged input, sets out->status = SL_RECOVER_DAMAGED with valid prefix and
 * suffix entity trees cleanly separated from [damaged_lo, damaged_hi). */
bool sl_load_slab_recover(
    const unsigned char *input,
    size_t length,
    const SlLoadOptions *options,
    SlRecoverResult *out,
    SlError *err);

void sl_recover_result_free(SlRecoverResult *res);

/* One independent 0-based forward segment (all REFs are standard 0-based offsets
 * into `words`). Each segment owns its own buffers so managed callers (e.g. GHC
 * ForeignPtr) can decode segment-by-segment and call sl_segment_free() early to
 * smear managed allocation and release C memory incrementally. */
typedef struct {
    uint64_t *words;         /* 0-based NaN-boxed slab [0 .. word_count) */
    size_t    word_count;
    uint64_t *entities;      /* entity_count ASSIGNMENT refs (0-based into words) */
    size_t    entity_count;
    uint64_t *entity_starts; /* NULL unless record_entity_starts; global byte offsets */
    size_t    objects;
} SlSegment;

typedef struct {
    SlSegment *segments;
    size_t     segment_count;
    uint64_t   header_ref;     /* 0-based in segments[0].words */
    uint64_t   section_params; /* 0-based in segments[0].words or MISSING */
    size_t     total_entities;
    size_t     total_words;
    size_t     total_objects;
    uint64_t   build_ns;
} SlSegmentedSlab;

/* Strict N-way parallel zero-copy segmented load (options->threads in 1..16).
 * Uses candidate ";\n#" / ";\r\n#" splits with inductive Outside verification;
 * automatically falls back to single-segment forward load if an adversarial split
 * or multi-DATA-section file is encountered. */
bool sl_load_segmented_slab(
    const unsigned char *input,
    size_t length,
    const SlLoadOptions *options,
    SlSegmentedSlab *out,
    SlError *err);

/* Release a single segment's buffers (idempotent; safe before sl_segmented_slab_free). */
void sl_segment_free(SlSegment *seg);

/* Release all remaining segments and the segments[] array. */
void sl_segmented_slab_free(SlSegmentedSlab *slab);

/* Deep semantic equivalence check between two standard 0-based slabs. */
bool sl_slabs_equivalent(
    const uint64_t *a, size_t a_words, uint64_t root_a,
    const uint64_t *b, size_t b_words, uint64_t root_b);

#ifdef __cplusplus
}
#endif

#endif
