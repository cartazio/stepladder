#!/usr/bin/env python3
"""Analyze the recorded full-Voron runs and exact compiler output; no test workload."""
from pathlib import Path
import collections, hashlib, json, os, re, statistics, subprocess, sys
repo=Path(__file__).resolve().parents[4]
work=repo/'dist-handoff-profile-work'
out=Path(__file__).resolve().parent / (sys.argv[1] if len(sys.argv)>1 else '.')
out.mkdir(exist_ok=True)
comparison=work/(sys.argv[2] if len(sys.argv)>2 else 'comparison-final')
after_folder=sys.argv[3] if len(sys.argv)>3 else 'final'

def metrics(path):
    result={}
    for line in path.read_text().splitlines():
        if '=' not in line: continue
        key,value=line.split('=',1)
        try:result[key]=float(value) if any(x in value for x in '.eE') else int(value)
        except ValueError:pass
    return result

results={}
for arm in ['before','after']:
    rows=[]
    for path in sorted(comparison.glob('block-*-'+arm+'.out')):
        row=metrics(path);row['run']=path.stem
        for line in path.with_suffix('.stat').read_text().splitlines():
            cells=line.split(';')
            if len(cells)>3:
                try:row[cells[2]]=float(cells[0])
                except ValueError:pass
        rows.append(row)
    keys=['load_seconds','load_allocated_bytes','load_copied_bytes','load_gc_elapsed_ns','load_live_bytes_after_gc','slab_bytes','entities','instructions:u','cycles:u','branches:u','branch-misses:u','minor-faults','major-faults','cpu-migrations']
    results[arm]={'rows':rows,'summary':{k:{'median':statistics.median(r[k] for r in rows),'min':min(r[k] for r in rows),'max':max(r[k] for r in rows)} for k in keys}}
(out/'results.json').write_text(json.dumps(results,indent=2)+'\n')

perf=str(repo.parent/'usr/bin/perf');env=dict(os.environ);env['LD_LIBRARY_PATH']=str(repo.parent/'usr/lib64')
profiles={}
for arm,folder in [('before','before'),('after',after_folder)]:
    target=out/arm;target.mkdir(exist_ok=True)
    binary=work/folder/'step-slab'
    for mode in ['cpu-time','ibs-op','ibs-fetch']:
        with (target/(mode+'-samples.txt')).open('w') as stream,(target/(mode+'-export.err')).open('w') as err:
            subprocess.run([perf,'script','-i',str(comparison/(arm+'-'+mode+'.data')),'-F','period,ip,sym,dso','-G'],env=env,stdout=stream,stderr=err,check=True)
    samples=[]
    for line in (target/'cpu-time-samples.txt').read_text().splitlines():
        m=re.match(r'\s*(\d+)\s+([0-9a-f]+)\s+(.*?)\s+\((.*)\)\s*$',line)
        if m:samples.append((int(m[1]),int(m[2],16),m[3],m[4]))
    ips=sorted({ip for _,ip,_,dso in samples if Path(dso).name=='step-slab'})
    locs=subprocess.run(['addr2line','-e',str(binary)],input=''.join(hex(ip)+'\n' for ip in ips),text=True,capture_output=True,check=True).stdout.splitlines()
    locations=dict(zip(ips,locs))
    source=(work/folder/'Slab.hs').read_text().splitlines();starts=[]
    local='scalar|value|record|named|namedBody|arguments|endGroup|separator|after|keyword|exchange|headers|sections|assignments'
    for n,line in enumerate(source,1):
        m=re.match(r'^([a-zA-Z]\w*) ::',line)
        if m:starts.append((n,m[1]))
        m=re.match(r'^    ('+local+r')\b',line)
        if m:starts.append((n,'walk.'+m[1]))
        if line.startswith('data '):starts.append((n,'declaration'))
    starts.sort();functions=collections.Counter();modules=collections.Counter()
    for period,ip,symbol,dso in samples:
        location=locations.get(ip,'??:0');m=re.match(r'(.*):(\d+)',location)
        module=Path(dso).name;label=module+':'+symbol
        if Path(dso).name=='step-slab' and m and m[1]!='??':
            module=Path(m[1]).name
            if module=='Slab.hs':label='Slab.'+next((name for n,name in reversed(starts) if n<=int(m[2])),'imports')
            else:label=module+':'+symbol
        modules[module]+=period;functions[label]+=period
    phase=metrics(comparison/(arm+'-cpu-time.out'));total=sum(p for p,_,_,_ in samples)
    grouped={k:functions.get(k,0) for k in ['Slab.tokenEnd','Slab.walk.scalar','Slab.atom','Slab.box','Slab.close','Slab.ensure','Slab.reserve','Slab.following','Slab.skip']}
    grouped['Other Slab source attribution']=modules['Slab.hs']-sum(grouped.values())
    for m in ['Decimal.hs','Label.hs','StructuralIndex.hs','libc.so.6','step-slab']:grouped[m]=modules[m]
    used={'Slab.hs','Decimal.hs','Label.hs','StructuralIndex.hs','libc.so.6','step-slab'}
    grouped['Kernel and drivers']=sum(v for k,v in modules.items() if k.startswith('['))
    grouped['Other libraries']=sum(v for k,v in modules.items() if k not in used and not k.startswith('['))
    if sum(grouped.values())!=total:raise ValueError('sample accounting mismatch')
    profiles[arm]={'sample_count':len(samples),'sampled_cpu_ns':total,'phase_wall_ns':phase['load_stop_ns']-phase['load_start_ns'],'rows_ns':grouped,'functions_ns':dict(functions.most_common()),'modules_ns':dict(modules.most_common())}
    (target/'address-lines.json').write_text(json.dumps({hex(k):v for k,v in locations.items()},indent=2)+'\n')
(out/'cpu-profiles.json').write_text(json.dumps(profiles,indent=2)+'\n')
text='# Additive native CPU-time profile\n\nAuthor: Carter Schonwald\n\nExclusive sampled periods; not the timing medians. DWARF source-line attribution, not full Haskell stack reconstruction. The residual is sampling/coverage difference, not a separately measured wait.\n\n| Source attribution | Before seconds | After seconds |\n|---|---:|---:|\n'
for label in profiles['before']['rows_ns']:
    text+='| '+label+' | '+' | '.join(format(profiles[a]['rows_ns'][label]/1e9,'.9f') for a in ['before','after'])+' |\n'
for label,key in [('Sampled CPU total','sampled_cpu_ns'),('Same-capture wall time','phase_wall_ns')]:
    text+='| **'+label+'** | '+' | '.join(format(profiles[a][key]/1e9,'.9f') for a in ['before','after'])+' |\n'
text+='| Wall minus sampled periods | '+' | '.join(format((profiles[a]['phase_wall_ns']-profiles[a]['sampled_cpu_ns'])/1e9,'.9f') for a in ['before','after'])+' |\n'
(out/'CPU-TABLES.md').write_text(text)
print(json.dumps({a:{k:v['median'] for k,v in r['summary'].items()} for a,r in results.items()},indent=2))
