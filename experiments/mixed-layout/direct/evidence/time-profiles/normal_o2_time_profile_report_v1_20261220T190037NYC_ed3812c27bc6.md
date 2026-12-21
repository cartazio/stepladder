# Normal -O2 CPU-time profiles and precise instruction annotations

Author: Carter Schonwald

## Exactly which binary

**No `-prof` in these perf runs.** These are the unchanged normal `-O2 -g1` binaries, verified by SHA3-256 against the earlier six-arm comparison manifest. DWARF is debug information, not GHC cost-centre instrumentation. A separate GHC `-prof -fprof-late` build was started for a distinct cost-centre time report and is not used in any result here.

## CPU-time procedure profile

| Procedure / DWARF region | Original self time | Terminal-saturated self time | Shared self time |
|---|---:|---:|---:|
| `Stepladder.Internal.DocumentStream_$wrecognize_info` | 7.91% | 10.59% | 11.75% |
| `Stepladder.Internal.Incremental_$w$sdrive_info` | 7.38% | 10.28% | 9.59% |
| `Stepladder.Model.Stream_foldExchangeWithRecords_slow` | 8.75% | 9.50% | 9.41% |
| `evacuate` | 14.48% | 8.78% | 9.33% |
| `Stepladder.Internal.Decimal_$wdecodeReal_info` | 3.52% | 4.45% | 3.64% |
| `Stepladder.Internal.Incremental_$fEqToken_$c/=_info` | 3.52% | 2.89% | 3.64% |
| `Stepladder.Internal.Structure_$wtransition_info` | 2.57% | 3.33% | 3.50% |
| `Stepladder.Internal.EventDecoder_resume1_info` | 2.33% | 2.49% | 3.14% |
| `__memcmp_avx2_movbe` | 2.68% | 2.64% | 3.12% |
| `scavenge_block` | 3.57% | 2.60% | 3.05% |
| `Stepladder.Internal.Incremental_finishM_info` | 2.16% | 2.34% | 2.36% |
| `Stepladder.Internal.EventDecoder_atom2_info` | 1.32% | 1.35% | 1.65% |
| `Stepladder.AP214.Dispatch_$wgo12_info` | 1.22% | 1.35% | 1.36% |
| `stg_upd_frame_info` | 0.89% | 1.56% | 1.34% |
| `stg_gc_noregs` | 1.27% | 1.25% | 1.32% |

These percentages are CPU-clock sampled self-time, not allocation counts, IBS micro-op shares, or elapsed wall time. Inclusive percentages are separately retained in JSON. Changes in shares are not per-procedure speedup estimates. Region names ending `_slow` do not prove execution of a slow-entry stub; GHC DWARF can encompass local blocks under a surrounding function label.

![Normal-build CPU-time flame graph](normal_o2_cpu_time_flame_v1_20261220T190037NYC_54f439f8b0dc.png)

[Full-size SVG](normal_o2_cpu_time_flame_v1_20261220T190037NYC_95ca4b3d6293.svg), [Speedscope time-order/aggregate profiles for all three binaries](normal_o2_cpu_time_profiles_v1_20261220T190037NYC_85a67c5e556b.json), [complete data, sample timestamps, weights and symbols](normal_o2_cpu_time_layers_v1_20261220T190037NYC_394847aa8ac6.json).
The static flame graph aggregates observed stacks. Speedscope's time-order view preserves sample order on a cumulative **sampled CPU-time** axis, not the wall-clock axis. Raw timestamps are separately retained.

### Measured stack coverage

- Shared: 5,089 accepted samples, 5.104313 represented CPU seconds; 3,903 samples have one recovered frame; 14 unresolved leaves.
- Terminal-saturated: 5,262 accepted samples, 5.277833 represented CPU seconds; 4,100 one-frame samples; 8 unresolved leaves.
- Original: 5,828 accepted samples, 5.845536 represented CPU seconds; 4,053 one-frame samples; 9 unresolved leaves.

Only observed native DWARF stack segments are drawn. **This is not a complete logical Haskell caller tree.** A shallow stack does not establish a failed unwind versus a tail-call/stack-boundary effect; no callers are invented. Names are resolved from bounded ELF symbols where possible, otherwise DWARF enclosing regions. Source and original names remain in the data.

## Time-sampling configuration

```text
perf record -D -1 --control fifo:CONTROL,ACK -k mono -T -P --sample-cpu \
  -m 64M -e cpu-clock -F 997 --call-graph dwarf,32768 \
  -- taskset -c 2 LOADER --load-only INPUT +RTS -T -s
```

- `cpu-clock`: scheduled CPU time, including kernel execution; not a cycles-to-seconds conversion.
- `-F 997`: frequency-mode **timer sampling, not randomized sampling**. The number 997 does not confer randomization. This complements the separately retained hardware-randomized IBS captures; it does not replace them.
- `--call-graph dwarf,32768`: capture user registers and up to 32 KiB of user stack for native unwinding. No frame-pointer assumption is imposed on optimized GHC code.
- `-k mono`, nanosecond `perf script --ns` timestamps: filter accepted samples to the exact logged load interval; all three captures have zero excluded boundary samples.
- Only loader pinned to CPU 2. Perf unpinned. The concurrent diagnostic Cabal build and its child processes were suspended for these captures, then resumed.
- Raw record audit: zero lost or throttle records; every sample on CPU 2; exact record count equals parsed sample count. Acknowledged phase control excludes post-load accounting GC.

[perf record options](https://man7.org/linux/man-pages/man1/perf-record.1.html), [perf event semantics](https://man7.org/linux/man-pages/man2/perf_event_open.2.html).
Timer IPs are not asserted to have precise instruction-level attribution. The instruction analysis below uses **IBS Op**, not the timer interrupt IP.

## Instruction-level profile

[Annotated instructions, JSON](precise_ibs_instruction_annotations_v1_20261220T190037NYC_4ce6d20bb79f.json), [address-sorted text listing](precise_ibs_instruction_annotations_v1_20261220T190037NYC_ca83f175deed.txt).
These preserve every locally resolved accepted Op/Fetch address and its count. The counts are not time percentages. Fetch positions are not assumed to identify an executed instruction start.

GHC puts info tables among code. A linear disassembler can decode table bytes as instructions and lose alignment. The annotator detected this, then restarted disassembly at validated precise Op addresses where needed. Fetch-only positions without a decoded instruction remain explicitly null rather than invented instructions. The original per-address source and symbol resolution is preserved.

The most sampled Op addresses include:

| Address | Instruction | Op samples | Meaning |
|---|---|---:|---|
| `0x19b4834` | `jmp *0x0(%rbp)` | 176 | RTS closure-entry return/continuation path |
| `0x13bc45b` | `mov (%rcx,%rsi,1),%dil` | 117 | Read source byte in physical-control filtering/copy |
| `0x13bc46f` | `mov %dil,(%rax,%rdx,1)` | 105 | Write retained byte |
| `0x19b4810` | `test $0x7,%bl` | 89 | Closure pointer tag test |
| `0x13bc479` | `jmp 0x13bc456` | 65 | Copy-loop backedge |
| `0x13b3fe0` | `mov (%rsi,%r8,1),%al` | 61 | Lexical scan byte read |

The two RTS addresses are within `stg_ap_0_fast`, not evidence of PAP application. The byte-copy loop lies at `Incremental.hs:96`; lexical scanning at `Incremental.hs:206`. The exact target PAP census remains separately pending capabilities.

## Reproduction and validation

The capture mode is `perf-phase.sh cpu-time PREFIX EXE --load-only INPUT +RTS -T -s` in a fresh directory. Run `perf script --ns -F comm,pid,tid,cpu,time,event,period,ip,sym,dso -i PREFIX.data` to retain nanosecond timestamps.

`time-profile.py CAPTURE_DIRECTORY NEW_DIRECTORY` resolves stacks, checks sample/weight/tree invariants, and emits SVG, JSON, and Speedscope. `annotate-ibs.py COMPARISON_DIRECTORY SYMBOLIZED_DIRECTORY ARM NEW_PREFIX` creates the instruction listing. Inputs are immutable existing captures; no benchmark is rerun by rendering.

Python syntax, shell syntax, binary hashes, raw perf record counts, phase bounds, flame-node weight conservation, and all Speedscope frame/weight references were checked. Speedscope format follows its [published schema](https://www.speedscope.app/file-format-schema.json); automated remote-schema download returned HTTP 403, so a JSON-schema-validator pass is **not claimed**. Rendered PNG inspected; native SVG remains zoomable with hover details.
