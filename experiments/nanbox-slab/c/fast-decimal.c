#include "fast-decimal.h"

/* Unmodified upstream C port of fast_float, with its license notices retained:
   https://github.com/kolemannix/ffc.h/tree/7e85c6d11a0289d5eead7c1404de8203c52f8cf8
   vendor/ffc.h SHA3-256:
   08f49b5e3d402af99c2f0fc6c6a2905f72d9c475d711efe2c8f0d8013c2ad8cb
   No C++ runtime, allocator, or build-time download. Only the experimental
   fast-decimal target links this translation unit. */
#define FFC_IMPL
#include "vendor/ffc.h"

bool sl_fast_double(const char *text, size_t length, double *value) {
    const ffc_parse_options options = {
        .format = FFC_PRESET_GENERAL | FFC_FORMAT_FLAG_ALLOW_LEADING_PLUS |
                  FFC_FORMAT_FLAG_NO_INFNAN,
        .decimal_point = '.'
    };
    ffc_result result = ffc_from_chars_double_options(text, text + length, value, options);
    /* Like the existing strtod path: accept overflow to signed infinity and
       underflow to signed zero. Reject partial parses from this fast path. */
    return result.ptr == text + length &&
        (result.outcome == FFC_OUTCOME_OK || result.outcome == FFC_OUTCOME_OUT_OF_RANGE);
}
