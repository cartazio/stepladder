#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include "sl_presyntax.h"

#include <stdlib.h>
#include <string.h>

/* Flat C-ABI FFI shim for Haskell (zero Storable struct-layout coupling).
 * Every returned buffer is a plain malloc() allocation safe for Haskell's
 * Foreign.Marshal.Alloc.finalizerFree (C free()), enabling zero-copy
 * ForeignPtr ownership and deterministic per-segment early release.
 */

int sl_ffi_load_segmented(
    const unsigned char *input,
    size_t length,
    uint32_t threads,
    int cpu0,
    int record_starts,
    SlSegmentedSlab **out_handle,
    int *err_kind,
    size_t *err_offset,
    const char **err_msg)
{
    SlSegmentedSlab *h = calloc(1, sizeof(SlSegmentedSlab));
    if (!h) {
        if (err_kind) *err_kind = SL_ERR_ALLOC;
        if (err_offset) *err_offset = 0;
        if (err_msg) *err_msg = "handle allocation failed";
        return 0;
    }
    SlLoadOptions opt = sl_default_options();
    opt.threads = threads;
    opt.cpu0 = cpu0;
    opt.record_entity_starts = record_starts != 0;
    SlError err = {SL_OK, 0, NULL};
    if (!sl_load_segmented_slab(input, length, &opt, h, &err)) {
        free(h);
        if (err_kind) *err_kind = (int)err.kind;
        if (err_offset) *err_offset = err.byte_offset;
        if (err_msg) *err_msg = err.message ? err.message : "unknown error";
        return 0;
    }
    *out_handle = h;
    return 1;
}

size_t sl_ffi_seg_count(const SlSegmentedSlab *h)          { return h ? h->segment_count : 0; }
uint64_t sl_ffi_seg_build_ns(const SlSegmentedSlab *h)     { return h ? h->build_ns : 0; }
size_t sl_ffi_seg_total_entities(const SlSegmentedSlab *h) { return h ? h->total_entities : 0; }
size_t sl_ffi_seg_total_words(const SlSegmentedSlab *h)    { return h ? h->total_words : 0; }
size_t sl_ffi_seg_total_objects(const SlSegmentedSlab *h)  { return h ? h->total_objects : 0; }
uint64_t sl_ffi_seg_header_ref(const SlSegmentedSlab *h)   { return h ? h->header_ref : 0; }

/* Transfer ownership of segment `idx`'s malloc'd buffers to caller (zeroes them in h). */
void sl_ffi_seg_take(
    SlSegmentedSlab *h,
    size_t idx,
    uint64_t **words_out,
    size_t *word_count_out,
    uint64_t **ents_out,
    size_t *ent_count_out,
    uint64_t **starts_out,
    size_t *objects_out)
{
    SlSegment *seg = &h->segments[idx];
    *words_out      = seg->words;
    *word_count_out = seg->word_count;
    *ents_out       = seg->entities;
    *ent_count_out  = seg->entity_count;
    *starts_out     = seg->entity_starts;
    *objects_out    = seg->objects;
    memset(seg, 0, sizeof(*seg));
}

void sl_ffi_seg_handle_free(SlSegmentedSlab *h) {
    if (!h) return;
    sl_segmented_slab_free(h);
    free(h);
}

int sl_ffi_load_unified(
    const unsigned char *input,
    size_t length,
    uint32_t threads,
    int cpu0,
    int cpu1,
    int record_starts,
    uint64_t **words_out,
    size_t *word_count_out,
    uint64_t *root_slot_out,
    size_t *entities_out,
    size_t *objects_out,
    uint64_t **starts_out,
    uint64_t *build_ns_out,
    uint64_t *finalize_ns_out,
    int *err_kind,
    size_t *err_offset,
    const char **err_msg)
{
    SlLoadOptions opt = sl_default_options();
    opt.threads = threads;
    opt.cpu0 = cpu0;
    opt.cpu1 = cpu1;
    opt.record_entity_starts = record_starts != 0;
    SlSlab slab;
    SlError err = {SL_OK, 0, NULL};
    if (!sl_load_slab(input, length, &opt, &slab, &err)) {
        if (err_kind) *err_kind = (int)err.kind;
        if (err_offset) *err_offset = err.byte_offset;
        if (err_msg) *err_msg = err.message ? err.message : "unknown error";
        return 0;
    }
    *words_out      = slab.words;
    *word_count_out = slab.word_count;
    *root_slot_out  = slab.root_slot;
    *entities_out   = slab.entities;
    *objects_out    = slab.objects;
    *starts_out     = slab.entity_starts;
    *build_ns_out   = slab.build_ns;
    *finalize_ns_out = slab.finalize_ns;
    return 1;
}
