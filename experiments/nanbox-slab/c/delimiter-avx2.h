#ifndef STEPLADDER_DELIMITER_AVX2_H
#define STEPLADDER_DELIMITER_AVX2_H
#include <stdint.h>
#include <immintrin.h>
#define AVX2_TARGET __attribute__((target("avx2,bmi")))

/* Exactly the scalar delimiter set. High nibbles 2, 3 and 5 identify
   disjoint groups; low-nibble entries carry membership bits for those groups.
   VPSHUFB has two independent 128-bit lanes, hence duplicate each table. */
AVX2_TARGET static inline uint32_t delimiter_mask(__m256i bytes) {
    const __m256i low = _mm256_setr_epi8(
        1,0,0,0,0,0,0,0,1,1,0,2,5,2,0,1,
        1,0,0,0,0,0,0,0,1,1,0,2,5,2,0,1);
    const __m256i high = _mm256_setr_epi8(
        0,0,1,2,0,4,0,0,0,0,0,0,0,0,0,0,
        0,0,1,2,0,4,0,0,0,0,0,0,0,0,0,0);
    __m256i nibble = _mm256_set1_epi8(15);
    __m256i a = _mm256_shuffle_epi8(low, _mm256_and_si256(bytes, nibble));
    __m256i b = _mm256_shuffle_epi8(high,
        _mm256_and_si256(_mm256_srli_epi16(bytes, 4), nibble));
    return ~(uint32_t)_mm256_movemask_epi8(_mm256_cmpeq_epi8(
        _mm256_and_si256(a, b), _mm256_setzero_si256()));
}
#endif
