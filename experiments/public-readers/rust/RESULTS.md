# Native Rust reader probes

Author: Carter Schonwald

2026-11-06 native Windows, Rust 1.99.0, release opt-level 3. Single exploratory
fresh-process observations, warm/uncontrolled cache after hashing. Timings include
file IO and eager model construction, exclude census and model destruction.
No memory measurement yet. Counts are not proof of semantic equivalence.

| Reader / constructed result | Voron 241,522,213 bytes | Scania 374,345,560 bytes |
| --- | ---: | ---: |
| step-io 0.3.0: numeric decoding, typed arenas, resolved references | 4.360118 s | 5.312652 s |
| Foxtrot 69fb3768: flattening, borrowed generated AP214 entities, sequential | 1.705213 s | 2.151208 s |
| openbim-step 0.11.4: owned generic parameters, decimal text retained | 1.968029 s | 3.076769 s |
| step-p21 0.1.1: owned generic AST | 19.983835 s | 25.653401 s |
| stepperoni 0.1.0: token tape then owned entity graph, numeric values | 4.923769 s | 7.546312 s |

Step-io read/kept 3,645,173 and 3,858,475 entities respectively; zero added,
zero dropped, zero parser warnings. It normalized 4,653 / 2,178 entities;
the individual normalization reasons still need examination.
Foxtrot occupied the same entity counts, but these include failed slots:
zero failures on Voron, **183 failures on Scania**. Its upstream preprocessing
also explicitly removes whitespace inside strings; this is not a lossless loader.

Generic runs: `dist-public-readers/rust-20261107T0230538423937Z`.
Semantic runs: `dist-public-readers/rust-20261107T0235067529615Z`.
Each directory contains input/binary SHA256 hashes, source, Cargo manifest/lock,
and raw logs. Late generic runs overlapped semantic compilation and should be
repeated without competing work before statistical comparison. Semantic runs
were after compilation completed. No parallel parser feature enabled.

The step-p21 convenience parse ignores its residual; the probe calls its public
exchange parser and checks the residual. Stepperoni uses its stock API, which
does not require EOF after the end marker. Openbim uses strict parse.

Build: `cargo +1.99.0 build --release --locked --manifest-path experiments/public-readers/rust/Cargo.toml --target-dir dist-public-readers/rust-semantic-target`.
The initial optimized step-io compilation overflowed a compiler thread stack;
setting `RUST_MIN_STACK=33554432` for the build fixed it without changing
optimization. Probe passes cargo fmt and clippy with `-D warnings`.
`Measure-RustReaders.ps1` passed PowerShell parser validation before execution.

Next: repeat semantic runs, inspect normalization and failed entities, measure
process memory consistently, and inspect construction mechanisms that account
for the difference. Haskell semantic construction remains unfinished; its
approximately 5.9 / 10.3 second results build generic Core instead.

Three semantic repeats completed in `rust-20261107T0236137737755Z`, with no
compilation overlapping. Step-io seconds: Voron 4.3443233, 4.5893473, 4.4058468;
Scania 5.2976994, 5.3208967, 5.2705863. Foxtrot seconds: Voron 1.7113716,
1.7304131, 1.7092494; Scania 2.1327478, 2.1681037, 2.1628181.
All step-io normalizations on both files were `missing required text set to empty`.
All runs repeated the same kept/drop/failure counts. Still no memory measurement.
