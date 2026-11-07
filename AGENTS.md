# Inlining policy

Author: Carter Schonwald

Do not add `INLINE` or `INLINABLE` pragmas to this codebase, including generators
and generated code, without Carter's explicit approval of the proposed exception.
Present the actual simplification enabled and measured compiler/runtime effects
when proposing an exception. Performance-oriented style is not justification.

# Performance scope

Track end-to-end loading and saving of actual semantic CAD STEP models. Generic
syntax/Core construction and isolated component benchmarks are not substitutes.
Use smaller probes only to investigate a concrete bottleneck in that end-to-end
workload; do not maintain them as independent performance goals.
