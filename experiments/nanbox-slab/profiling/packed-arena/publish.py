from pathlib import Path
import csv,datetime,gzip,hashlib,json,shutil,zoneinfo
w=Path('dist-packed-arena-work');out=Path(__file__).resolve().parent
if (out/'README.md').exists():raise RuntimeError('refuse overwrite')
def gz(p,q):
 q.parent.mkdir(parents=True,exist_ok=True);q.write_bytes(gzip.compress(p.read_bytes(),mtime=0))
for name in ['TIMINGS.md','results.json','build.py']:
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
lines=['# Packed stack, then half-input arena','','Author: Carter Schonwald','',
 'These changes are sequential, not two experiments on the old strict-stack code. Packed/raw/table is the new baseline; half-input capacity changes only allocation startup on that code. No tests. No unboxed handoff change. No arena/stack combined change is attributed to either isolated comparison.','',
 '## Whole-file results','',
 '[Absolute timing, allocation, instruction, branch, fault and scheduling tables](TIMINGS.md). Eight whole-file repetitions per executable; the same 241,522,213-byte Voron input. Current-best means the preceding strict/raw/table variant, source eb5cbba; original means cb38c43.','',
 '- Current best: **2.680311 s**. Packed/raw/table with 4 KiB startup: **2.776597 s**, **710,899,272 fewer allocated bytes**, but faster in only 1 of 8 comparisons.',
 '- Half-input arena on packed/raw/table: **2.571845 s**, **336,063,728 fewer allocated bytes** than its packed baseline; faster in all 8 comparisons.',
 '- Final variant versus current best: **0.108466 s lower median**, faster in 7 of 8 comparisons. Versus original: **0.432650 s lower median**.',
 '- All timing runs report a **639,858,192-byte slab**, **639,899,840 live bytes after accounting GC**, and **3,645,173 entities**. These observed metrics are not a semantic correctness proof.','',
 '## Sources and profile outputs','',
 '| Variant | Source commit | Source | Flame graph | Speedscope |','|---|---|---|---|---|']
for d in profiles:
 a=d['arm'];p=json.loads((w/a/'provenance.json').read_text())
 lines.append('| {} | `{}` | [Slab.hs](variants/{}/Slab.hs) | [SVG](profiles/{}/source-flame.svg) | [JSON](profiles/{}/source-time.speedscope.json) |'.format(a,p['commit'],a,a,a))
lines+=['','Source commits: packed/table `8ad88ca`; its child half-arena `c6bb003`. Both branches retain ordinary handoffs, DATA/exchange objects, raw quoted payloads, CR/LF-only layout and table delimiters.','',
 '## Hot functions — exclusive sampled CPU seconds','',
 'Separate whole-file captures, not rescaled to timing medians. The three hot functions plus other CPU sum to that capture’s sampled CPU total. Complete tables with wall-time residuals are in [CURRENT-PROFILE.md](CURRENT-PROFILE.md); all operation/module CSVs are in profiles/.','',
 '| Variant | Three hottest operations (CPU s) | Other CPU s | Total sampled CPU s | Same-capture wall s |','|---|---|---:|---:|---:|']
for d in profiles:
 top=d['source_operations'][:3];other=d['sampled_cpu_seconds']-sum(x['cpu_seconds'] for x in top)
 labels='; '.join('{} {:.6f}'.format(x['operation'].replace('Stepladder.Syntax.Slab.','Slab.').replace('Stepladder.Internal.Decimal_$wdecodeReal_info','Decimal.decodeReal'),x['cpu_seconds']) for x in top)
 wall=(int(d['phase']['load_stop_ns'])-int(d['phase']['load_start_ns']))/1e9
 lines.append('| {} | {} | {:.6f} | {:.6f} | {:.6f} |'.format(d['arm'],labels,other,d['sampled_cpu_seconds'],wall))
lines+=['','`memmove` source-symbol CPU samples: packed baseline **0.158475 s**, half-input variant **0.136409 s**. This sampled difference is not an exact accounting of all arena copying. GC copied-byte counters exclude explicit arena copies.','',
 '## Allocation policy','',
 'For n input bytes, startup capacity is max(4096, 8 × ceil(n/16)). Division precedes rounding to avoid overflow. For Voron this is **120,761,112 bytes**. Doubling and the final exact-prefix copy remain unchanged. No nursery or RTS tuning was mixed in.','',
 '## Instrument and verification','',
 '- 48 successful full-file runs: 32 timing runs plus CPU-time, IBS Op, IBS Fetch and cache-counter captures for each variant.',
 '- `-O2 -g2`, no `-prof`; both changed sources built and passed Core/STG lint. The exact commands, frozen source and compressed compiler dumps are included.',
 '- Loader-only CPU 2 affinity; phase-gated mmap + parsing + publication. The final accounting GC is outside load timing. RTS arguments `-T -s`, GHCRTS cleared: default 4 MiB allocation area, two generations, one capability.',
 '- Random whole-file run order: OS-random seed **'+plan['seed']+'**; shuffled cyclic rotations repeated twice, then shuffled. Every variant occupies each ordinal position twice. Exact commands/order are in runs/.',
 '- CPU-clock at 997 Hz, DWARF native stack request 32768 bytes, 64 MiB buffer. IBS Op cnt_ctl=1 period 4194304; IBS Fetch rand_en=1 period 262144. The executable-order randomization is distinct from IBS sampling randomization.',
 '- Original Fetch: one out-of-phase sample excluded. Half-arena Op: two invalid/inexact samples excluded. Detailed raw-control audits are in profiles/. Native stacks do not contain the Haskell stack-pointer word; flame graphs are observed native segments, not full Haskell stacks.',
 '- [perf record configuration](https://man7.org/linux/man-pages/man1/perf-record.1.html); [GHC RTS flags](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/runtime_control.html).','',
 'Build from either branch with `cabal build exe:step-slab --builddir=dist-slab-packed-arena -O2 --enable-debug-info=2 --disable-profiling --disable-library-profiling --disable-tests -v2`. No scratch-directory source dependency was introduced.']
text='\n'.join(lines)+'\n';stamp=datetime.datetime.now(zoneinfo.ZoneInfo('America/New_York')).strftime('%Y%m%dT%H%M%S');name='packed_arena_profiles_v1_'+stamp+'NYC_'+hashlib.sha3_256(text.encode()).hexdigest()[:12]+'.md'
(out/name).write_text(text);(out/'README.md').symlink_to(name)
print(out/name)
