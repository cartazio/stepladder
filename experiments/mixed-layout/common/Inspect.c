#include "Rts.h"
#if !defined(TABLES_NEXT_TO_CODE) || defined(PROFILING) || WORD_SIZE_IN_BITS != 64
#error Unsupported closure ABI
#endif
// Independent observer: called via unsafe FFI; never retains an address.
HsInt inspect_rep(StgClosure *arg, StgClosure *expected, HsInt w, HsInt h, HsInt cell, HsWord x)
{
    if (GET_CLOSURE_TAG(arg) != 1) return 1;
    StgClosure *p = UNTAG_CLOSURE(arg);
    const StgInfoTable *i = get_itbl(p);
    switch (i->type) {
    case CONSTR: case CONSTR_1_0: case CONSTR_2_0: case CONSTR_1_1: break;
    default: return 2;
    }
    if (i->srt != 0 || i->layout.payload.ptrs != h+1 || i->layout.payload.nptrs != w) return 3;
    if (GET_INFO(UNTAG_CLOSURE(p->payload[0])) != GET_INFO(UNTAG_CLOSURE(expected))) return 4;
    for (HsInt k=1;k<=h;++k) {
        StgClosure *q=UNTAG_CLOSURE(p->payload[k]);
        if (q != UNTAG_CLOSURE(p->payload[1]) ||
            (HsInt)(StgWord)q->payload[0] != cell) return 5;
    }
    for (HsInt k=0;k<w;++k) if ((StgWord)p->payload[h+1+k] != x) return 6;
    return 0;
}
