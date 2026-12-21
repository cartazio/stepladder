import collections, csv, hashlib, json, pathlib, re, statistics, subprocess
repo = pathlib.Path(__file__).resolve().parents[4]
work = repo / 'dist-root-stack-profile-work'
rows = []
for f in sorted(work.glob('stat-*.out')):
    row = {'run': f.stem}
    for line in f.read_text().splitlines():
        if '=' not in line: continue
        key, value = line.split('=', 1)
        try: row[key] = float(value) if any(c in value for c in '.eE') else int(value)
        except ValueError: pass
    for line in f.with_suffix('.stat').read_text().splitlines():
        cells = line.split(';')
        if len(cells) < 4: continue
        try: row[cells[2]] = float(cells[0])
        except ValueError: pass
    rows.append(row)
keys = ['load_seconds', 'load_allocated_bytes', 'load_copied_bytes', 'load_gc_elapsed_ns', 'load_live_bytes_after_gc', 'slab_bytes', 'entities', 'instructions:u', 'cycles:u', 'branches:u', 'branch-misses:u', 'minor-faults', 'major-faults', 'cpu-migrations']
summary = {k: {'median': statistics.median(r[k] for r in rows), 'min': min(r[k] for r in rows), 'max': max(r[k] for r in rows)} for k in keys}
existing = json.loads((pathlib.Path(__file__).parent/'existing-measurements.json').read_text())
before = existing['bitset_comparison']['summary']
prior = existing['earlier_streaming_comparison']['summary']
comparisons = {}
for name, old in [('immediate_bitset',before['bitset']), ('pre_bitset_arena',before['before']), ('earlier_four_array_streaming',prior['before'])]:
    comparisons[name] = {k: {'previous': old[k]['median'], 'current': summary[k]['median'], 'change_percent': 100*(summary[k]['median']/old[k]['median']-1) if old[k]['median'] else None} for k in keys if k in old}
(work/'results.json').write_text(json.dumps({'rows':rows, 'summary':summary, 'comparisons':comparisons},indent=2)+'\n')
# Attribute sampled self periods to DWARF source lines, not misleading encompassing
# GHC symbol names such as renderRecord for code executed by the load-only driver.
samples=[]
for line in (work/'cpu-samples.txt').read_text().splitlines():
    m=re.match(r'\s*(\d+)\s+([0-9a-f]+)\s+(.*?)\s+\((.*)\)\s*$',line)
    if m:samples.append((int(m[1]),int(m[2],16),m[3],m[4]))
ips=sorted({ip for _,ip,_,dso in samples if pathlib.Path(dso).name=='step-slab'})
lines=subprocess.run(['addr2line','-e',str(work/'step-slab')],input=''.join(hex(ip)+'\n' for ip in ips),text=True,capture_output=True,check=True).stdout.splitlines()
locations=dict(zip(ips,lines))
source=(work/'Slab.hs').read_text().splitlines()
starts=[]
walk_start=next(i for i,line in enumerate(source,1) if line.startswith('walk ::'))
load_start=next(i for i,line in enumerate(source,1) if line.startswith('load ::'))
local_names='scalar|value|record|named|namedBody|arguments|endGroup|separator|after|keyword|exchange|headers|sections|assignments'
for i,line in enumerate(source,1):
    m=re.match(r'^([a-zA-Z]\w*) ::',line)
    d=re.match(r'^data (\w+)',line)
    if m: starts.append((i,m[1]))
    if d: starts.append((i,d[1]+' declaration/fields'))
    if walk_start < i < load_start:
        m=re.match(r'^    ('+local_names+r')\b',line)
        if m:starts.append((i,'walk.'+m[1]))
starts.sort()
def slab_label(n):
    return next((name for start,name in reversed(starts) if start<=n),'module/imports')
function_periods=collections.Counter(); module_periods=collections.Counter(); counts=collections.Counter()
for period,ip,sym,dso in samples:
    location=locations.get(ip,'??:0')
    m=re.match(r'(.*):(\d+)',location)
    if pathlib.Path(dso).name=='step-slab' and m and m[1]!='??':
        file=pathlib.Path(m[1]).name; n=int(m[2]); module=file
        label='Slab.'+slab_label(n) if file=='Slab.hs' else file+':'+sym
    else:
        module=pathlib.Path(dso).name
        label=module+':'+sym
    function_periods[label]+=period; module_periods[module]+=period; counts[label]+=1
profiles={'sample_count':len(samples),'sampled_seconds':sum(p for p,_,_,_ in samples)/1e9,'attribution':'Sampled self time; DWARF source-line grouping. No inclusive STG call-stack claim.', 'functions':[{'name':n,'seconds':p/1e9,'samples':counts[n]} for n,p in function_periods.most_common()], 'modules':[{'name':n,'seconds':p/1e9} for n,p in module_periods.most_common()]}
(work/'source-profile.json').write_text(json.dumps(profiles,indent=2)+'\n')
(work/'address-lines.json').write_text(json.dumps({hex(ip):line for ip,line in locations.items()},indent=2)+'\n')
for kind, entries in [('functions',profiles['functions']),('modules',profiles['modules'])]:
    with (work/(kind+'.csv')).open('w') as f:
        w=csv.DictWriter(f,fieldnames=list(entries[0])); w.writeheader(); w.writerows(entries)
# IBS Op is an instruction-sampling census, not execution counts.
ips=collections.Counter()
for line in (work/'ibs-op-instructions.txt').read_text().splitlines():
    m=re.match(r'\s*\d+\s+([0-9a-f]+)\s+',line)
    if m:ips[int(m[1],16)]+=1
hot=ips.most_common(30)
addresses=[ip for ip,_ in hot if 0x400000<=ip<0x700000]
locations=subprocess.run(['addr2line','-e',str(work/'step-slab')],input=''.join(hex(ip)+'\n' for ip in addresses),text=True,capture_output=True,check=True).stdout.splitlines()
lookup=dict(zip(addresses,locations))
(work/'hot-instructions.json').write_text(json.dumps([{'ip':hex(ip),'samples':n,'source':lookup.get(ip,'non-executable mapping; see raw perf export')} for ip,n in hot],indent=2)+'\n')
print('Medians:',json.dumps({k:v['median'] for k,v in summary.items()}))
print('Elapsed deltas:',json.dumps({k:v['load_seconds']['change_percent'] for k,v in comparisons.items()}))
print('Hot functions:',json.dumps(profiles['functions'][:14],indent=2))
print('Modules:',json.dumps(profiles['modules'][:10],indent=2))
