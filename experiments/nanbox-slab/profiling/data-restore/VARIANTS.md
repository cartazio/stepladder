# Variants and source provenance

Author: Carter Schonwald

All variants use DATA/exchange arena objects. The writer was restored to follow that representation; the workload uses --load-only and does not execute the writer.

| Key | Variant | Parser stack | Lexer | Handoffs | Source commit | Branch |
|---|---|---|---|---|---|---|
| O | [original](variants/original/Slab.hs) | packed | original branches + rescan | ordinary | `cb38c4348a23cd92dabe819ce79428cedf3f4b9b` | `experiment/nanbox-streaming-doubling` |
| P | [packed-table-rescan](variants/packed-table-rescan/Slab.hs) | packed | table + rescan | ordinary | `d53ad31b3bac3ac04d7a53f0d4cc72a5dba9beae` | `experiment/nanbox-bitset-classifier` |
| S | [strict-rescan](variants/strict-rescan/Slab.hs) | strict list | table + rescan | ordinary | `7ecd6c81e0c5b67facba30b7931e4af7759b5d4d` | `experiment/nanbox-data-strict-rescan` |
| T | [strict-table](variants/strict-table/Slab.hs) | strict list | table + raw/CRLF | ordinary | `eb5cbba6145d5e6d4d2afec2a905747d34e16728` | `experiment/nanbox-data-strict-table` |
| A | [strict-arithmetic](variants/strict-arithmetic/Slab.hs) | strict list | arithmetic + raw/CRLF | ordinary | `4440ebe74e351118ad8f67a1bce5bd3d17f41464` | `experiment/nanbox-data-strict-arithmetic` |
| U | [strict-unboxed](variants/strict-unboxed/Slab.hs) | strict list | arithmetic + raw/CRLF | unboxed | `04846c1a52e2137451d84ef38fac9ae9301299fd` | `experiment/nanbox-data-strict-unboxed` |
| PA | [packed-arithmetic](variants/packed-arithmetic/Slab.hs) | packed | arithmetic + raw/CRLF | ordinary | `556277b1f4a47c2651e1d91aa8a52005ee04c8d5` | `experiment/nanbox-data-packed-arithmetic` |

The active restored branch is `experiment/nanbox-data-strict`, with the T source (`eb5cbba`) retained. The original baseline here is the pre-bitset streaming/doubling slab loader, not an earlier schema-typed loader. All refs are in `/home/carter/local_dev/stepladder/.git`; main was not moved and nothing was pushed.
