from pathlib import Path
import json
repo=Path(__file__).resolve().parents[4]
d=Path(__file__).parent
variants={}
selected=['Slab.tokenEnd','Slab.walk.scalar','Slab.following','Slab.skip','Slab.atom','Slab.close']
for v in ('no-normalize','arithmetic'):
 w=repo/('dist-'+v+'-profile-work');p=json.loads((w/'source-profile.json').read_text())
 mods={x['name']:round(x['seconds']*10**9) for x in p['modules']}; funcs={x['name']:round(x['seconds']*10**9) for x in p['functions']}
 rows={name:funcs.get(name,0) for name in selected}
 rows['Slab: all remaining source-attributed samples']=mods['Slab.hs']-sum(rows.values())
 for m in ('Decimal.hs','Label.hs','StructuralIndex.hs','libc.so.6'):rows[m]=mods.get(m,0)
 rows['RTS / other executable code without source attribution']=mods.get('step-slab',0)
 rows['Kernel (including driver modules)']=sum(t for m,t in mods.items() if m.startswith('['))
 used={'Slab.hs','Decimal.hs','Label.hs','StructuralIndex.hs','libc.so.6','step-slab'}
 rows['Other libraries']=sum(t for m,t in mods.items() if m not in used and not m.startswith('['))
 total=sum(mods.values())
 if sum(rows.values())!=total:raise SystemExit('Non-additive sample partition')
 raw_total=sum(int(line.split()[0]) for line in (w/'cpu-samples.txt').read_text().splitlines() if line.strip())
 if raw_total!=total:raise SystemExit('Period accounting mismatch')
 out=dict(x.split('=',1) for x in (w/'cpu-time.out').read_text().splitlines() if '=' in x)
 wall=int(out['load_stop_ns'])-int(out['load_start_ns'])
 variants[v]={'rows_ns':rows,'sampled_cpu_ns':total,'phase_wall_ns':wall,'wall_minus_samples_ns':wall-total,'modules_ns':mods,'functions_ns':funcs}
text='''# Additive non-prof perf tables

Author: Carter Schonwald

Exact sums of sampled self periods, expressed in seconds. Each sample appears
once. These are the separate CPU-clock captures, not the four-run median timings.
The final residual closes the ledger to each capture's measured load-phase wall
time. It combines sampling quantization and CPU/wall coverage differences; it is
not an independently measured scheduler-wait duration. Decimal digits preserve
the ledger, not nanosecond accuracy of function attribution.

| Operation / group | Raw slices + table | Arithmetic |
|---|---:|---:|
'''
a=variants['no-normalize'];b=variants['arithmetic']
for label in a['rows_ns']:
 text+='| '+label+' | '+format(a['rows_ns'][label]/1e9,'.9f')+' | '+format(b['rows_ns'][label]/1e9,'.9f')+' |\n'
for label,key in [('**Sampled CPU total**','sampled_cpu_ns'),('Wall minus sampled CPU (coverage/quantization residual)','wall_minus_samples_ns'),('**Measured phase wall total**','phase_wall_ns')]:
 text+='| '+label+' | '+format(a[key]/1e9,'.9f')+' | '+format(b[key]/1e9,'.9f')+' |\n'
text+='\nGHC cost-centre profiling is a separate instrumented run, not mixed into this ledger.\n'
(d/'ADDITIVE-TABLES.md').write_text(text);(d/'additive-tables.json').write_text(json.dumps(variants,indent=2)+'\n');print(text)
