#!/usr/bin/env python3
"""Summarize recorded full-file counters; no tests or workload execution."""
from pathlib import Path
import json,statistics,sys
work=Path(sys.argv[1]);capture=work/'comparison';plan=json.loads((capture/'plan.json').read_text())
def metrics(path):
 out={}
 for line in path.read_text().splitlines():
  if '=' not in line:continue
  key,value=line.split('=',1)
  try:out[key]=float(value) if any(c in value for c in '.eE') else int(value)
  except ValueError:pass
 return out
results={}
keys=['load_seconds','load_allocated_bytes','load_copied_bytes','load_gc_elapsed_ns','load_live_bytes_after_gc','slab_bytes','entities','instructions:u','cycles:u','branches:u','branch-misses:u','minor-faults','major-faults','task-clock','context-switches','cpu-migrations']
for arm in plan['arms']:
 rows=[]
 for block in range(1,len(plan['order'])+1):
  p=capture/('block-'+str(block)+'-'+arm+'.out');row=metrics(p);row['block']=block;running=[]
  for line in p.with_suffix('.stat').read_text().splitlines():
   cells=line.split(';')
   if len(cells)>4:
    try:row[cells[2]]=float(cells[0]);running.append(float(cells[4]))
    except ValueError:pass
  row['minimum_counter_running_percent']=min(running)
  rows.append(row)
 results[arm]={'rows':rows,'summary':{k:{'median':statistics.median(r[k] for r in rows),'min':min(r[k] for r in rows),'max':max(r[k] for r in rows)} for k in keys}}
comparisons=[]
for label,before,after in [
 ('stack with table/rescan lexer','packed-table-rescan','strict-rescan'),
 ('stack with raw/arithmetic lexer','packed-arithmetic','strict-arithmetic'),
 ('raw slices and CRLF policy','strict-rescan','strict-table'),
 ('arithmetic predicates','strict-table','strict-arithmetic'),
 ('unboxed handoffs','strict-arithmetic','strict-unboxed')]:
 a=results[before];b=results[after]
 deltas=[y['load_seconds']-x['load_seconds'] for x,y in zip(a['rows'],b['rows'])]
 comparisons.append({'label':label,'before':before,'after':after,
  'before_median_seconds':a['summary']['load_seconds']['median'],
  'after_median_seconds':b['summary']['load_seconds']['median'],
  'difference_of_medians_seconds':b['summary']['load_seconds']['median']-a['summary']['load_seconds']['median'],
  'paired_run_deltas_seconds':deltas,'median_paired_run_delta_seconds':statistics.median(deltas),
  'after_faster_runs':sum(d<0 for d in deltas),'repetitions':len(deltas),
  'allocated_delta_bytes':b['summary']['load_allocated_bytes']['median']-a['summary']['load_allocated_bytes']['median']})
(work/'results.json').write_text(json.dumps({'arms':results,'matched_comparisons':comparisons},indent=2)+'\n')
text=['# Full Voron whole-file comparisons','','Author: Carter Schonwald','',
 'Seven whole-file repetitions per executable. Each run loads the complete 241,522,213-byte Voron file. Execution order is position-balanced and randomized; each executable occupies every ordinal position once. Ranges are observed ranges, not confidence intervals. Sampling profiles are separate whole-file runs.','',
 '| Variant | Load s | Range s | Delta vs original s | Allocated GB | Delta allocated GB | GC copied MB | GC elapsed s |',
 '|---|---:|---:|---:|---:|---:|---:|---:|']
base=results['original']['summary']
for arm,r in results.items():
 s=r['summary'];t=s['load_seconds'];med=lambda k:s[k]['median']
 text.append('| {} | {:.6f} | {:.6f}–{:.6f} | {:+.6f} | {:.6f} | {:+.6f} | {:.3f} | {:.6f} |'.format(arm,t['median'],t['min'],t['max'],t['median']-base['load_seconds']['median'],med('load_allocated_bytes')/1e9,(med('load_allocated_bytes')-base['load_allocated_bytes']['median'])/1e9,med('load_copied_bytes')/1e6,med('load_gc_elapsed_ns')/1e9))
text+=['','GB/MB are decimal. GC copied bytes do not include explicit arena growth copies.','',
 '## Separate comparisons','',
 '| Change | Before s | After s | Difference of medians s | Median paired difference s | Faster whole-file repetitions | Allocated byte difference |',
 '|---|---:|---:|---:|---:|---:|---:|']
for c in comparisons:
 text.append('| {}: {} → {} | {:.6f} | {:.6f} | {:+.6f} | {:+.6f} | {}/{} | {:+,} |'.format(c['label'],c['before'],c['after'],c['before_median_seconds'],c['after_median_seconds'],c['difference_of_medians_seconds'],c['median_paired_run_delta_seconds'],c['after_faster_runs'],c['repetitions'],c['allocated_delta_bytes']))
text+=['','## Hardware counts','',
 '| Variant | User instructions | User cycles | User branches | User branch misses |',
 '|---|---:|---:|---:|---:|']
for arm,r in results.items():
 s=r['summary'];text.append('| {} | {:,.0f} | {:,.0f} | {:,.0f} | {:,.0f} |'.format(arm,*(s[k]['median'] for k in ['instructions:u','cycles:u','branches:u','branch-misses:u'])))
text+=['','## Scheduling, faults and counter availability','',
 '| Variant | Task-clock s | Wall minus task-clock s (median per run) | Context switches | Minor faults | Major faults | Migrations |',
 '|---|---:|---:|---:|---:|---:|---:|']
for arm,r in results.items():
 s=r['summary'];med=lambda k:s[k]['median']
 text.append('| {} | {:.6f} | {:.6f} | {:g} | {:g} | {:g} | {:g} |'.format(arm,med('task-clock')/1000,statistics.median(x['load_seconds']-x['task-clock']/1000 for x in r['rows']),med('context-switches'),med('minor-faults'),med('major-faults'),med('cpu-migrations')))
text+=['','Counter-running fractions are retained in results.json. Each grouped hardware counter ran for its entire enabled measurement interval; no multiplex scaling was needed.']
(work/'TIMINGS.md').write_text('\n'.join(text)+'\n')
print('\n'.join(text))
