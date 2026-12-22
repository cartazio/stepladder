#ifndef STEPLADDER_FAST_DECIMAL_H
#define STEPLADDER_FAST_DECIMAL_H
#include <stdbool.h>
#include <stddef.h>

/* Bounded round-to-nearest binary64 conversion. False asks the caller to
   preserve its legacy handling of spellings outside the decimal fast path. */
bool sl_fast_double(const char *text, size_t length, double *value);
#endif
