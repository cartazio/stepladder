from pathlib import Path
import collections,csv,json
repo=Path(__file__).resolve().parents[5]; work=repo/'dist-arithmetic-ghc-late-work'; out=Path(__file__).parent
j=json.loads((work/'step-slab-ghc-late.prof').read_text()); cc={x['id']:x for x in j['cost_centres']}
rows={};todo=[j['profile']]
while todo:
 n=todo.pop();c=cc[n['id']];key=(c['module'],c['label']);r=rows.setdefault(key,{'module':key[0],'function':key[1],'ticks':0,'allocation_bytes':0,'entries':0})
 r['ticks']+=n['ticks'];r['allocation_bytes']+=n['alloc'];r['entries']+=n['entries'];todo.extend(n.get('children',[]))
total_ticks=sum(r['ticks'] for r in rows.values());total_alloc=sum(r['allocation_bytes'] for r in rows.values())
if (total_ticks,total_alloc)!=(j['total_ticks'],j['total_alloc']):raise SystemExit('Exclusive cost-centre ledger does not match totals')
modules={}
for r in rows.values():
 r['seconds']=r['ticks']*j['tick_interval']/1e6
 m=modules.setdefault(r['module'],{'module':r['module'],'ticks':0,'allocation_bytes':0});m['ticks']+=r['ticks'];m['allocation_bytes']+=r['allocation_bytes']
for m in modules.values():m['seconds']=m['ticks']*j['tick_interval']/1e6
functions=sorted(rows.values(),key=lambda r:r['ticks'],reverse=True);mods=sorted(modules.values(),key=lambda r:r['ticks'],reverse=True)
for name,rs in [('functions',functions),('modules',mods),('allocation',sorted(rows.values(),key=lambda r:r['allocation_bytes'],reverse=True))]:
 with (out/(name+'.csv')).open('w') as f:w=csv.DictWriter(f,fieldnames=list(rs[0]));w.writeheader();w.writerows(rs)
result={'tick_interval_us':j['tick_interval'],'total_ticks':total_ticks,'seconds_from_ticks':total_ticks*j['tick_interval']/1e6,'printed_total_time':j['total_time'],'total_attributed_allocation_bytes':total_alloc,'functions':functions,'modules':mods}
(out/'totals.json').write_text(json.dumps(result,indent=2)+'\n')
text='''# Late GHC profile — arithmetic variant

Author: Carter Schonwald

`-O2 -g2 -prof -fprof-late`, full Voron, no tests. Cost centres inserted after
Core optimization. This is the arithmetic descendant of the root-coordinate
change, not a fresh DATA-versus-roots benchmark. It is separate from non-prof perf.

Load-phase wall time: **6.207652934 s**. Whole-process RTS elapsed: **6.284 s**.
The following is the whole-process exclusive cost-centre ledger, not a load-only
ledger: **6,277 ticks × 1 ms = 6.277 s** (the JSON header rounds this to 6.28 s).
No inherited/inclusive time is added to the self-time sum.

## Additive module time

| Module / attribution | Self ticks | Self seconds |
|---|---:|---:|
'''
for m in mods[:12]:text+='| '+m['module']+' | '+str(m['ticks'])+' | '+format(m['seconds'],'.3f')+' |\n'
remaining=sum(m['ticks'] for m in mods[12:]);text+='| All other modules | '+str(remaining)+' | '+format(remaining/1000,'.3f')+' |\n| **Total** | **'+str(total_ticks)+'** | **'+format(result['seconds_from_ticks'],'.3f')+'** |\n'
text+='\n## Additive function time\n\n| Function / cost centre | Self ticks | Self seconds |\n|---|---:|---:|\n'
for r in functions[:12]:text+='| `'+r['module']+'.'+r['function']+'` | '+str(r['ticks'])+' | '+format(r['seconds'],'.3f')+' |\n'
remaining=sum(r['ticks'] for r in functions[12:]);text+='| All other centres | '+str(remaining)+' | '+format(remaining/1000,'.3f')+' |\n| **Total** | **'+str(total_ticks)+'** | **'+format(result['seconds_from_ticks'],'.3f')+'** |\n'
text+='\n## Additive allocation\n\n| Function / cost centre | Attributed bytes | Entries |\n|---|---:|---:|\n'
rs=sorted(rows.values(),key=lambda r:r['allocation_bytes'],reverse=True)
for r in rs[:10]:text+='| `'+r['module']+'.'+r['function']+'` | '+str(r['allocation_bytes'])+' | '+str(r['entries'])+' |\n'
remaining=sum(r['allocation_bytes'] for r in rs[10:]);text+='| All other centres | '+str(remaining)+' | — |\n| **Total** | **'+str(total_alloc)+'** | — |\n'
text+='''
`unSTE` is the enclosing centre for inlined parser work; its totals are not proof
that monad dispatch itself causes that time/allocation. `ensure` includes arena
growth. Late centres preserve optimization better but still add profiling costs.

The allocation ledger excludes profiling overheads. RTS total allocation is
16,769,871,696 bytes, versus 12,888,603,800 attributed bytes. Their difference is
not hidden or assigned to a parser function. The non-prof load measurement was
12,881,440,720 bytes; do not substitute instrumented RTS allocation for it.

## Concrete allocation arithmetic

- `box`: 7,960,335 entries × 104 bytes = 827,874,840 bytes, exactly.
- `atom`: 8,565,186 × 104 = 890,779,344 bytes; recorded total is 16 bytes higher.
- `close`: 9,424,461 × 104 = 980,143,944 bytes; recorded total is 32 bytes higher.
- The non-prof Cmm layout shows 80-byte BuildState + 24-byte SlotCons = 104 bytes.
  This is evidence of repeated result/state construction, not merely GC walking.
- `tokenEnd`: 23,297,546 × 16 = 372,760,736 bytes, exactly.
- `ensure`: 18 doubling steps from 4 KiB to 1 GiB allocate
  2,147,475,456 data bytes + 18 × (16-byte array header + 80-byte state)
  = 2,147,477,184 bytes, exactly the attributed total.

Raw JSON profile, build/run commands, stdout and RTS stderr are retained alongside
these derived tables. The earlier all-functions profile is retained separately;
it had 67.448 s load wall time and substantially perturbed optimization.
'''
(out/'TABLES.md').write_text(text)
print(text)
