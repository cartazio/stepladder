from pathlib import Path
import csv,datetime,gzip,hashlib,json,shutil,zoneinfo
w=Path('dist-packed-capacity-work');out=Path(__file__).resolve().parent
if (out/'README.md').exists():raise RuntimeError('refuse overwrite')
def gz(p,q):
 q.parent.mkdir(parents=True,exist_ok=True);q.write_bytes(gzip.compress(p.read_bytes(),mtime=0))
for name in ['TIMINGS.md','results.json','build.py','thread-activity.json','cpu-activity.json']:
 shutil.copy2(w/name,out/name)
gz(w/'build.log',out/'build.log.gz')
for p in (w/'comparison').iterdir():
 if p.suffix in ['.out','.stat','.evlist'] or p.name in ['plan.json','commands.jsonl']:
  q=out/'runs'/p.name;q.parent.mkdir(exist_ok=True);shutil.copy2(p,q)
 elif p.suffix=='.err':gz(p,out/'runs'/(p.name+'.gz'))
profiles=json.loads((w/'render/profiles.json').read_text());plan=json.loads((w/'comparison/plan.json').read_text())
for d in profiles:
 arm=d['arm'];target=out/'variants'/arm;target.mkdir(parents=True)
 for name in ['Slab.hs','provenance.json','ghc-command.json']:
  p=w/arm/name
  if p.exists():shutil.copy2(p,target/name)
 for name in ['build.log','lint-dumps.log']:
  p=w/arm/name
  if p.exists():gz(p,target/(name+'.gz'))
 for p in (w/arm/'dumps').rglob('Slab.dump-*'):gz(p,target/(p.name+'.gz'))
 for p in (w/'render'/arm).iterdir():
  q=out/'profiles'/arm/p.name;q.parent.mkdir(parents=True,exist_ok=True)
  if p.name in ['cpu.ns.script','ibs-op.symbols.json','ibs-fetch.symbols.json']:gz(p,q.with_name(p.name+'.gz'))
  elif p.suffix=='.csv':
   with p.open(newline='') as src,q.open('w',newline='') as dst:csv.writer(dst,lineterminator='\n').writerows(row[:2] for row in csv.reader(src))
  else:shutil.copy2(p,q)
for name in ['profiles.json','analysis-manifest.json','CURRENT-PROFILE.md']:shutil.copy2(w/'render'/name,out/name)

results=json.loads((w/'results.json').read_text())
shutil.copy2(w/'TIMINGS.md-cpu2-contention',out/'CPU2-CONTENTION-TIMINGS.md')
lines=['# Packed-stack arena capacity comparison','','Author: Carter Schonwald','',
 '**3x is the measured full-Voron winner:** 2.550673 s median versus half at 2.616251 s, winning 9/10 paired repetitions and allocating 1,086,850,256 fewer bytes. 1x is close at 2.561414 s (3x wins 7/10 against it); 2x is slower at 2.688892 s. These are workload-specific measurements, not a universal capacity optimum. Main remains at packed-half, the version promoted before these experiments.', '',
 '[Whole-file timings and counters](TIMINGS.md). [Additive source-function profiles](CURRENT-PROFILE.md).','',
 'The only source change from packed-half is initial arena capacity, with an Int-overflow guard before rounding to eight-byte words. Packed stack, raw slices, table delimiters, DATA/exchange representation, doubling growth, and final immutable copy are unchanged.','',
 '## Source and outputs','',
 '| Variant | Initial arena bytes | Source commit | Source | Native flame graph | Speedscope |','|---|---:|---|---|---|---|']
capacities={'original':4096,'packed-half':120761112,'packed-1x':241522216,'packed-2x':483044432,'packed-3x':724566640}
for d in profiles:
 a=d['arm'];prov=json.loads((w/a/'provenance.json').read_text())
 lines.append('| {} | {:,} | `{}` | [Slab.hs](variants/{}/Slab.hs) | [SVG](profiles/{}/source-flame.svg) | [JSON](profiles/{}/source-time.speedscope.json) |'.format(a,capacities[a],prov['commit'],a,a,a))
lines+=['','## Capacity-only comparisons','',
 '| Initial capacity | Median load s | Difference from half s | Allocated bytes | Difference from half bytes | Faster repetitions than half |','|---|---:|---:|---:|---:|---|']
base=results['arms']['packed-half']['summary']
for a in ['packed-half','packed-1x','packed-2x','packed-3x']:
 r=results['arms'][a]['summary']; cs=[c for c in results['matched_comparisons'] if c['after']==a]
 wins='—' if not cs else str(cs[0]['after_faster_runs'])+'/'+str(cs[0]['repetitions'])
 lines.append('| {} | {:.6f} | {:+.6f} | {:,.0f} | {:+,.0f} | {} |'.format(a,r['load_seconds']['median'],r['load_seconds']['median']-base['load_seconds']['median'],r['load_allocated_bytes']['median'],r['load_allocated_bytes']['median']-base['load_allocated_bytes']['median'],wins))
lines+=['','## Hot functions: exclusive sampled CPU seconds','',
 'Separate profiling captures, not timing medians. Top operations plus Other sum to the recorded-period CPU total; the residual to same-capture wall time is shown. These are sampled estimates, not exact per-function timers.','',
 '| Variant | Three hottest operations | Other CPU s | Sampled CPU total s | Same-capture wall s | Wall minus sampled CPU s |','|---|---|---:|---:|---:|---:|']
for d in profiles:
 rows=d['source_operations'][:3];other=d['sampled_cpu_seconds']-sum(x['cpu_seconds'] for x in rows)
 labels='; '.join('{} {:.6f}'.format(x['operation'],x['cpu_seconds']) for x in rows)
 wall=(int(d['phase']['load_stop_ns'])-int(d['phase']['load_start_ns']))/1e9
 lines.append('| {} | {} | {:.6f} | {:.6f} | {:.6f} | {:.6f} |'.format(d['arm'],labels,other,d['sampled_cpu_seconds'],wall,wall-d['sampled_cpu_seconds']))
lines+=['','## Measurement configuration and limits','',
 '- Full Voron: 241,522,213 input bytes. Observed entity, slab and live-byte counters are retained per run; matching counters are not a semantic correctness proof.',
 '- Ten complete-file timing runs per executable, plus separate CPU-time, IBS Op, IBS Fetch, and cache-counter captures: 70 successful full-file runs total. No tests.',
 '- OS randomness via secrets.randbits(64), recorded seed **'+plan['seed']+'**. Python random.Random(seed) shuffles the five-arm cycle, forms all cyclic rotations twice, and shuffles repetition order. Every arm occupies each ordinal position twice. Exact order and commands are in runs/.',
 '- GHC 9.14.2, Cabal 3.16.1.0; -O2 -g2, no -prof. New source built and passed Core/STG lint; compiler commands and compressed dumps are included. Frozen binaries and source hashes identify the actual inputs.',
 '- Loader alone pinned to CPU 13. FIFO gates bracket mmap, parse and publication, excluding final accounting GC. RTS -T -s, GHCRTS cleared; default 4 MiB allocation area, two generations, one capability. Arena capacity is not nursery size.',
 '- The initial CPU-2 batch showed 0.38–0.46 s per-run wall-minus-task-clock gaps and thousands of context switches. It is retained separately as comparison-cpu2-contention / render-cpu2-contention in the archive, excluded from final timing conclusions. A follow-up /proc thread sample found Firefox rendering active on CPU 2; a short per-CPU sample found siblings 13/29 quietest. All variants were rerun on CPU 13 without altering other processes. See CPU2-CONTENTION-TIMINGS.md and the recorded activity samples.',
 '- Existing paused count.py launcher PID 1499646 remains suspended. Runner waits for other step-slab/perf record/stat workloads before each launch.',
 '- CPU-clock 997 Hz; requested DWARF native stack 32768 bytes, 64 MiB buffer. IBS Op cnt_ctl=1, period4194304; IBS Fetch rand_en=1, period262144. Exact event configurations and sample audits retained.',
 '- Profile analysis initially rejected the CPU-13 captures because the analyzer and its stack-audit helper had CPU 2 hard-coded. The caller and IBS/stack audits now check the recorded CPU explicitly; previous CPU-2 callers retain their default. Failed analysis logs are archived; no capture data was modified.',
 '- Native flame graphs are observed native segments, not full Haskell call stacks: the Haskell Sp stack is not captured by these DWARF native-stack dumps. Source mapping uses the frozen source, DWARF, and the established Cmm correction for the original baseline.',
 '- Hot instructions/IBS sample counts are attribution evidence, not exact execution counts or elapsed times. Generic cache references/misses are not labelled as L3.',
 '- [perf record documentation](https://man7.org/linux/man-pages/man1/perf-record.1.html); [GHC debug info](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html).','',
 'Build: cabal build exe:step-slab --builddir=dist-slab-packed-capacity -O2 --enable-debug-info=2 --disable-profiling --disable-library-profiling --disable-tests -v2.']
text='\n'.join(lines)+'\n'
stamp=datetime.datetime.now(zoneinfo.ZoneInfo('America/New_York')).strftime('%Y%m%dT%H%M%S')
name='packed_capacity_profiles_v1_'+stamp+'NYC_'+hashlib.sha3_256(text.encode()).hexdigest()[:12]+'.md'
(out/name).write_text(text);(out/'README.md').symlink_to(name)
print(out/name)
