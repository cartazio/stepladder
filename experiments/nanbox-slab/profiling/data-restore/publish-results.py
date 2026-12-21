#!/usr/bin/env python3
"""Publish the already recorded profiles and compiler evidence; never run a workload."""
from pathlib import Path
from string import Template
import collections,csv,datetime,gzip,hashlib,json,shutil,subprocess,sys,zoneinfo
work=Path(sys.argv[1]).resolve();out=Path(__file__).resolve().parent
if (out/'README.md').exists() or (out/'README.md').is_symlink():
 raise RuntimeError('Published evidence already exists; use a fresh output directory, never overwrite it.')
profiles=json.loads((work/'render/profiles.json').read_text());results=json.loads((work/'results.json').read_text());plan=json.loads((work/'comparison/plan.json').read_text())
arms=list(plan['arms']);byarm={d['arm']:d for d in profiles}
meta={
 'original':('O','packed','original branches + rescan','ordinary','experiment/nanbox-streaming-doubling'),
 'packed-table-rescan':('P','packed','table + rescan','ordinary','experiment/nanbox-bitset-classifier'),
 'strict-rescan':('S','strict list','table + rescan','ordinary','experiment/nanbox-data-strict-rescan'),
 'strict-table':('T','strict list','table + raw/CRLF','ordinary','experiment/nanbox-data-strict-table'),
 'strict-arithmetic':('A','strict list','arithmetic + raw/CRLF','ordinary','experiment/nanbox-data-strict-arithmetic'),
 'strict-unboxed':('U','strict list','arithmetic + raw/CRLF','unboxed','experiment/nanbox-data-strict-unboxed'),
 'packed-arithmetic':('PA','packed','arithmetic + raw/CRLF','ordinary','experiment/nanbox-data-packed-arithmetic')}
def write(name,lines):
 p=out/name;p.parent.mkdir(parents=True,exist_ok=True);p.write_text('\n'.join(lines).rstrip()+'\n')
def gzcopy(src,dst):
 dst.parent.mkdir(parents=True,exist_ok=True)
 with src.open('rb') as inp,dst.open('wb') as raw:
  with gzip.GzipFile(fileobj=raw,mode='wb',mtime=0) as gz:shutil.copyfileobj(inp,gz)
def header(title):return ['# '+title,'','Author: Carter Schonwald','']
# Exact frozen source, build provenance and compact compiler evidence.
for arm in arms:
 d=out/'variants'/arm;d.mkdir(parents=True,exist_ok=True)
 for name in ['Slab.hs','provenance.json','ghc-command.json']:
  p=work/arm/name
  if p.exists():shutil.copy2(p,d/name)
 for name in ['build.log','lint-dumps.log']:
  p=work/arm/name
  if p.exists():gzcopy(p,d/(name+'.gz'))
 for p in (work/arm).glob('*.stg'):gzcopy(p,d/(p.name+'.gz'))
 for p in (work/arm/'dumps').rglob('*.dump-*'):
  if p.name.startswith('Slab.'):
   gzcopy(p,d/(p.name+'.gz'))
 for p in (work/'render'/arm).iterdir():
  target=out/'profiles'/arm/p.name;target.parent.mkdir(parents=True,exist_ok=True)
  if p.name in ['cpu.ns.script','ibs-op.symbols.json','ibs-fetch.symbols.json']:gzcopy(p,target.with_name(p.name+'.gz'))
  elif p.suffix=='.csv':
   with p.open(newline='') as src,target.open('w',newline='') as dst:
    writer=csv.writer(dst,lineterminator='\n')
    writer.writerows(row[:2] for row in csv.reader(src))
  else:shutil.copy2(p,target)
# Raw capture binaries remain in the content-hashed archive, not the Git tree.
runs=out/'runs';runs.mkdir(exist_ok=True)
for p in (work/'comparison').iterdir():
 if p.suffix in ['.out','.err','.stat','.evlist'] or p.name in ['plan.json','commands.jsonl']:
  if p.suffix=='.err':gzcopy(p,runs/(p.name+'.gz'))
  else:shutil.copy2(p,runs/p.name)
for name in ['results.json','TIMINGS.md','stg-sites.json','machine.json','final-build.json','build-variants.py']:
 shutil.copy2(work/name,out/name)
for name in ['build-variants.log','final-build.log']:gzcopy(work/name,out/(name+'.gz'))
for name in ['profiles.json','analysis-manifest.json','CURRENT-PROFILE.md']:
 shutil.copy2(work/'render'/name,out/name)
# Source/commit map, with all branch refs in the shared stepladder Git repository.
lines=header('Variants and source provenance')+['All variants use DATA/exchange arena objects. The writer was restored to follow that representation; the workload uses --load-only and does not execute the writer.','',
 '| Key | Variant | Parser stack | Lexer | Handoffs | Source commit | Branch |','|---|---|---|---|---|---|---|']
for arm in arms:
 key,stack,lexer,handoff,branch=meta[arm];p=json.loads((work/arm/'provenance.json').read_text())
 lines.append('| {} | [{}](variants/{}/Slab.hs) | {} | {} | {} | `{}` | `{}` |'.format(key,arm,arm,stack,lexer,handoff,p['commit'],branch))
lines+=['','The active restored branch is `experiment/nanbox-data-strict`, with the T source (`eb5cbba`) retained. The original baseline here is the pre-bitset streaming/doubling slab loader, not an earlier schema-typed loader. All refs are in `/home/carter/local_dev/stepladder/.git`; main was not moved and nothing was pushed.']
write('VARIANTS.md',lines)
# Additive function matrix: union of the ten hottest functions in each arm.
functions={arm:{x['operation']:round(x['cpu_seconds']*1e9) for x in byarm[arm]['source_operations']} for arm in arms}
selected=set(x['operation'] for d in profiles for x in d['source_operations'][:10])
selected=sorted(selected,key=lambda k:max(functions[a].get(k,0) for a in arms),reverse=True)
lines=header('Hot functions — absolute sampled CPU seconds')+[
 'Separate whole-file CPU-clock captures, not the seven-repetition timing medians. These are exclusive recorded-period-weighted samples, not exact function stopwatches or logical inclusive Haskell call-tree times. Zero means no samples attributed to that operation in this capture.',
 'Slab labels come from each frozen source and DWARF line information. Enclosing ELF names such as renderRecord/EnumFrame are not silently treated as the executing function. The original baseline has a hash-scoped Cmm/assembly correction for its normalization scan.',
 '', '[Variant keys and sources](VARIANTS.md). Complete operation lists and native flame graphs are linked below.','',
 '| Function / source operation | '+' | '.join(meta[a][0] for a in arms)+' |','|---|'+'---:|'*len(arms)]
for name in selected:
 label=name.replace('Stepladder.Syntax.Slab.','Slab.').replace('Stepladder.Internal.Decimal_','Decimal.').replace('Stepladder.Internal.Label_','Label.')
 lines.append('| `{}` | {} |'.format(label,' | '.join('{:.6f}'.format(functions[a].get(name,0)/1e9) for a in arms)))
other={a:round(byarm[a]['sampled_cpu_seconds']*1e9)-sum(functions[a].get(k,0) for k in selected) for a in arms}
lines.append('| Other functions, runtime, kernel and libraries | '+' | '.join('{:.6f}'.format(other[a]/1e9) for a in arms)+' |')
for title,fn in [
 ('**Sampled CPU total**',lambda d:d['sampled_cpu_seconds']),
 ('Same-capture wall time',lambda d:(int(d['phase']['load_stop_ns'])-int(d['phase']['load_start_ns']))/1e9),
 ('Wall minus sampled CPU',lambda d:(int(d['phase']['load_stop_ns'])-int(d['phase']['load_start_ns']))/1e9-d['sampled_cpu_seconds'])]:
 lines.append('| '+title+' | '+' | '.join('{:.6f}'.format(fn(byarm[a])) for a in arms)+' |')
lines+=['','Each column accounts for its sampled CPU total; adding the displayed residual gives that same capture’s wall time (within printed rounding). The residual includes coverage/quantization error and any descheduling, not a separately measured wait category. No rescaling of samples to the faster timing median.','',
 '## Each variant against the original baseline','',
 'Each row below is one of that variant’s five hottest source operations. Baseline seconds refer to the same operation in the separate original capture.','',
 '| Variant | Operation | CPU s | Original CPU s | Difference s |','|---|---|---:|---:|---:|']
for arm in arms:
 for row in byarm[arm]['source_operations'][:5]:
  original=functions['original'].get(row['operation'],0)/1e9
  lines.append('| {} | `{}` | {:.6f} | {:.6f} | {:+.6f} |'.format(meta[arm][0],row['operation'].replace('Stepladder.Syntax.Slab.','Slab.'),row['cpu_seconds'],original,row['cpu_seconds']-original))
lines+=['','## Source and visual outputs','', '| Variant | Source | Function table | Observed-native flame graph | Speedscope |','|---|---|---|---|---|']
for arm in arms:
 lines.append('| {} | [Slab.hs](variants/{}/Slab.hs) | [CSV](profiles/{}/source-operation-times.csv) | [SVG](profiles/{}/source-flame.svg) | [JSON](profiles/{}/source-time.speedscope.json) |'.format(arm,arm,arm,arm,arm))
write('HOT-FUNCTIONS.md',lines)
# Per-module time accounting, including runtime/kernel/library remainder as observed.
modules={a:{r['module']:round(r['cpu_seconds']*1e9) for r in byarm[a]['modules']} for a in arms}
names=sorted(set(k for m in modules.values() for k in m),key=lambda k:max(m.get(k,0) for m in modules.values()),reverse=True)
lines=header('Module and native-library CPU seconds')+['The same CPU captures as HOT-FUNCTIONS.md. Native/unclassified executable time includes RTS/C routines without Haskell module attribution; it is not silently all labelled GC.','',
 '| Module / native image | '+' | '.join(meta[a][0] for a in arms)+' |','|---|'+'---:|'*len(arms)]
for name in names:lines.append('| `{}` | {} |'.format(name,' | '.join('{:.6f}'.format(modules[a].get(name,0)/1e9) for a in arms)))
lines.append('| **Sampled CPU total** | '+' | '.join('{:.6f}'.format(byarm[a]['sampled_cpu_seconds']) for a in arms)+' |')
write('MODULES.md',lines)
# Precise instruction addresses and sample counts: not execution counts or durations.
lines=header('Precise IBS Op instruction samples')+[
 'Accepted exact samples only. Counts are sampled positions, not dynamic execution counts, retired-instruction counts, or instruction elapsed times. Each disassembly starts at the exact sampled PC to avoid decoding interleaved GHC info-table data as instructions.','']
for arm in arms:
 lines+=['## '+arm,'','| PC | Op samples | Instruction | Source operation |','|---|---:|---|---|']
 for row in byarm[arm]['hot_instructions'][:12]:
  lines.append('| `{}` | {} | `{}` | `{}` |'.format(row['ip'],row['samples'],row['instruction'],row['source_operation'] or row['source']))
write('HOT-INSTRUCTIONS.md',lines)
# Counter and stack-capture audit.
lines=header('Capture and resource audit')+[
 'All 77 full-file executions exited 0: 49 timing/counter runs and four additional captures per executable. All observed outputs reported 3,645,173 entities and a 639,858,192-byte slab. Timing runs reported 639,899,840 live bytes after the accounting GC. These are observed output metrics, not a semantic correctness proof; no tests were run.','',
 '| Variant | CPU samples | Haskell-position samples | Haskell stack word captured | Accepted Op | Rejected Op | Accepted Fetch | Out-of-phase samples |','|---|---:|---:|---:|---:|---:|---:|---:|']
for arm in arms:
 d=byarm[arm];op=d['audits']['ibs-op'];fetch=d['audits']['ibs-fetch'];stack=d['stack']
 lines.append('| {} | {} | {} | {} | {} | {} | {} | {} |'.format(arm,d['cpu_samples'],stack['haskell_samples'],stack['haskell_bp_word_captured'],op['accepted_samples'],op['samples']-op['accepted_samples'],fetch['accepted_samples'],d['outside_phase']+op['outside_phase']+fetch['outside_phase']))
lines+=['','The original Op capture had one invalid/inexact sample, which was excluded. No lost or throttled sample records were observed. All accepted samples were on CPU 2. The Haskell stack-pointer address was outside the captured native-stack memory in every Haskell-position sample. The flame graphs therefore show observed native segments, not full Haskell stacks.','',
 '## Cache counters — one separate whole-file run per variant','',
 'These are not medians of the seven timing repetitions. Generic cache events are reported by their perf names, not relabelled as L3 events.','',
 '| Variant | L1 data loads | L1 data-load misses | Generic cache references | Generic cache misses |','|---|---:|---:|---:|---:|']
for arm in arms:
 counts={}
 for line in (work/'comparison'/(arm+'-cache-stat.stat')).read_text().splitlines():
  c=line.split(';')
  if len(c)>4:
   try:counts[c[2]]=int(float(c[0]))
   except ValueError:pass
 keys=['L1-dcache-loads:u','L1-dcache-load-misses:u','cache-references:u','cache-misses:u']
 lines.append('| {} | {} |'.format(arm,' | '.join('{:,}'.format(counts[k]) if k in counts else 'unavailable' for k in keys)))
lines+=['','## Build and compiler evidence','',
 'Five changed-source variants built with Cabal and passed separate Core/STG lint recompiles using the exact library command plus dump/lint flags. No INLINE/INLINABLE pragmas were added. The selected ordinary/table variant was rebuilt after restoring the branch; its .text, .rodata, .data and .debug_line bytes match the measured executable. The full file hashes differ in debug information; the exact measured executables are retained for symbolization. See final-build.json.','',
 '| Source variant | Static BuildState allocation sites |','|---|---:|']
stg=json.loads((work/'stg-sites.json').read_text())
for arm in stg:lines.append('| {} | {} |'.format(arm,stg[arm]['BuildState_sites']))
lines+=['','These are static STG sites, not an execution census. On the strict arithmetic comparison, the ordinary ensure/box/atom/close workers contain 1/2/1/1 BuildState allocation sites; unboxed workers contain zero. Seventeen sites remain in the unboxed loader. The measured allocated-byte change is in TIMINGS.md.']
write('AUDIT.md',lines)
# Core definitions for direct review.
lines=header('Source definitions at the hot parser sites')+['Frozen source, not rewritten pseudocode. See VARIANTS.md for exact source commits.','']
for arm in ['original','strict-table','strict-arithmetic','strict-unboxed','packed-arithmetic']:
 source=(work/arm/'Slab.hs').read_text()
 lines+=['## '+arm,'']
 pairs=[('tokenEnd ::','identifier ::'),('ensure ::','push ::')]
 if arm=='strict-unboxed':pairs.insert(0,('type BuildHandoff#','problem ::'))
 for begin,end in pairs:
  start=source.index(begin);stop=source.index(end,start)
  lines+=['```haskell',source[start:stop].rstrip(),'```','']
write('HOT-DEFINITIONS.md',lines)
# Main report with explicit conclusions and scope.
main=Template('''# DATA restored: full Voron profiling

Author: Carter Schonwald

## Retained branch and evidence

`experiment/nanbox-data-strict` retains **T: DATA/exchange, ordinary strict parsing stack, ordinary state handoffs, raw token slices, CR/LF-only layout and table delimiters**. Source commit: `eb5cbba6145d5e6d4d2afec2a905747d34e16728`.

- [Whole-file timings, allocated bytes and hardware counts](TIMINGS.md)
- [Hot functions, absolute CPU seconds, and flame graphs](HOT-FUNCTIONS.md)
- [Module CPU times](MODULES.md)
- [Precise hot instructions](HOT-INSTRUCTIONS.md)
- [Actual hot source definitions](HOT-DEFINITIONS.md)
- [Source commits and branches](VARIANTS.md)
- [Capture, cache and STG audit](AUDIT.md)

The original baseline is O (`cb38c43`), DATA/exchange with packed rear stack, original branching predicates and normalization rescan. All seven executable variants were measured on the complete same Voron file. There are no partial-file benchmarks here.

## Findings, separated by change

**Lexer:** S → T saves **0.463487 s** between whole-file medians and **215,781,760 allocated bytes**. T is faster in all seven paired whole-file repetitions. This is the requested raw-slice/CRLF-policy change as a package, not an experiment isolating normalization from its policy change.

**Arithmetic predicates:** T → A adds **0.083789 s** between medians. A is slower in all seven paired whole-file repetitions. It executes **420,726,321 more user instructions**, despite **321,724,814 fewer user branches** and **843,696 fewer branch misses**. Retain T, not arithmetic.

**Stack:** P → S changes the median by **−0.071676 s**, but the median paired difference is **+0.014310 s**, and strict wins only 3 of 7 repetitions. PA → A changes the median by **−0.049509 s**, with strict winning 4 of 7. Neither comparison establishes a consistent speed advantage. Strict allocates **710,899,272 more bytes** in each comparison, with about **312 MB GC copying** versus under **1 MB** for packed. The completed slab representation and size are identical across these runs. Packed stores pending words in the non-pointer arena suffix; strict stores them in GC-managed SlotCons/FrameCons nodes. The packed alternative remains a committed branch, not a rejected design.

**Handoffs:** A → U saves **3,519,797,848 allocated bytes**, but adds **0.039759 s** between medians, with U faster in only 3 of 7 repetitions. U executes **1,141,717,116 more user instructions**. Its box/atom/close/ensure workers no longer allocate BuildState, but caller transport remains; the source-attributed packBuildHandoff region accounts for **0.125376 s** in its CPU capture. That is not a claim that every instruction there is a tag check or heap allocation. Do not promote allocation reduction into an observed speed win.

T has the fastest observed median among these seven variants, **2.717505 s**, versus the original **3.029742 s**. This is not a complete factorial search: unboxed handoffs on the table lexer and packed stack on the raw/table lexer were not run. No unmeasured combination is claimed to win.

## Arena and runtime settings

One unpinned growable arena starts at **4096 bytes**, doubles when required, and finally copies the used prefix into an exactly sized immutable array. This capacity policy was kept fixed in all comparisons. The resulting slab is **639,858,192 bytes**; retained live bytes after accounting GC are **639,899,840**.

RTS arguments were only `+RTS -T -s`, with GHCRTS cleared. The actual executable's RTS help reports default **4 MiB allocation area, two generations, one capability**; large-object allocation has its separate default threshold following -A. The arena size and nursery size are distinct. [GHC RTS documentation](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/runtime_control.html).

Carter's proposed half-input starting capacity is **120,761,112 bytes**, rounded up to a word boundary. Capacity arithmetic predicts three growth steps rather than eighteen for this result. That is not a measured timing result; no initial-capacity change was mixed into this experiment. GC copied-byte counters do not include our explicit arena growth/final-copy traffic.

## Measurement configuration

- GHC **9.14.2**, Cabal **3.16.1.0**; `-O2 -g2`, no `-prof`, no tests.
- Input: Voron_2.4r2_Assembly.step, **241,522,213 bytes**, SHA3-256 `$input_hash`.
- AMD Ryzen 9 5950X; kernel and topology captured in machine.json. Only the loader is pinned to CPU 2, not perf. No overlapping other full-file loader was active when this batch started.
- FIFO acknowledgement gates counters around mmap, parse and publication; the final accounting GC is outside the timed phase. The workload is `step-slab --load-only`: packed syntax construction, not writer execution or schema resolution.
- Whole-file run-order seed: **$seed**, sampled with `secrets.randbits(64)`. Python Random shuffles the executable cycle, forms all seven cyclic rotations and shuffles their order. Each executable appears in each ordinal position once. Exact order and commands: runs/plan.json and runs/commands.jsonl. This ordering is not hardware sample randomization.
- Hardware counts: grouped cycles:u, instructions:u, branches:u, branch-misses:u; faults, task-clock, context switches and migrations separately. All grouped counters ran through their full enabled intervals, with no multiplex scaling. All timing runs had zero major faults and zero CPU migrations.
- CPU profiles: cpu-clock at 997 Hz, DWARF native stack dump request 32768 bytes, 64 MiB buffer. Recorded periods give sampled CPU seconds; do not scale them to an unrelated timing median. [perf record](https://man7.org/linux/man-pages/man1/perf-record.1.html), [GHC debug information](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html).
- IBS Op: `ibs_op/cnt_ctl=1/`, period 4194304; raw controls contain all 128 low-seven-bit counter values. IBS Fetch: `ibs_fetch/rand_en=1/`, period 262144. Raw PMU configurations, validity and exact-IP checks are retained per capture. One invalid/inexact original Op sample was excluded; no sample-loss or throttle records were observed.
- The native stack-memory audit captures **zero Haskell stack-pointer words**. Source-attributed leaf positions are available; complete Haskell call stacks are not. The SVG/Speedscope files explicitly describe observed native stacks.

## Reproduce the build

From the repository worktree, in fish:

```fish
cabal build exe:step-slab --builddir=dist-slab-data-restore -O2 \\
    --enable-debug-info=2 --disable-profiling \\
    --disable-library-profiling --disable-tests -v2
```

The selected source builds. Its .text, .rodata and .data sections match the frozen measured executable; full ELF hashes differ in debug info, so use the archived exact measured binary to replay address symbolization. See final-build.json and the per-variant build/lint logs.

No tests were created, restored or executed. No unrelated representation, generator, writer/API redesign or arena-capacity change was made. The writer rollback is only the restoration required by DATA/exchange objects.
''').substitute(input_hash=plan['input']['sha3_256'],seed=plan['seed'])
stamp=datetime.datetime.now(zoneinfo.ZoneInfo('America/New_York')).strftime('%Y%m%dT%H%M%S')
name='data_restore_profiles_v1_'+stamp+'NYC_'+hashlib.sha3_256(main.encode()).hexdigest()[:12]+'.md'
(out/name).write_text(main)
link=out/'README.md'
if link.exists() or link.is_symlink():raise RuntimeError('refuse to replace an existing report pointer')
link.symlink_to(name)
# Check accounting/serialized artifacts, not loader semantics or a test suite.
checks={}
for d in profiles:
 total=round(d['sampled_cpu_seconds']*1e9)
 if total!=sum(round(r['cpu_seconds']*1e9) for r in d['source_operations']):raise RuntimeError('function accounting')
 if total!=sum(round(r['cpu_seconds']*1e9) for r in d['modules']):raise RuntimeError('module accounting')
 checks[d['arm']]={'sampled_cpu_ns':total,'source_and_module_sums_match':True}
(out/'accounting.json').write_text(json.dumps(checks,indent=2)+'\n')
print(out/name)
