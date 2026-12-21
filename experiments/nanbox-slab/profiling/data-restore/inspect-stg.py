#!/usr/bin/env python3
"""Count static BuildState constructor sites in the exact emitted STG, not executions."""
from pathlib import Path
import json,re,sys
work=Path(sys.argv[1]);report={}
for arm in ['strict-rescan','strict-table','strict-arithmetic','strict-unboxed','packed-arithmetic']:
 p=work/arm/'dumps/experiments/nanbox-slab/Stepladder/Syntax/Slab.dump-stg-final'
 s=p.read_text();lines=s.splitlines()
 boundaries=[i for i,line in enumerate(lines) if re.match(r"^[A-Za-z_$][A-Za-z0-9_$'.#]*(?:$|\s+::|\s+\[)",line)]
 sites=[];workers={}
 for i,line in enumerate(lines):
  if 'Stepladder.Syntax.Slab.BuildState! [' in line:
   start=max(b for b in boundaries if b<=i)
   sites.append({'line':i+1,'binding':lines[start]})
 for name in ['ensure','reserve','box','atom','close']:
  ranges=[]
  for j,start in enumerate(boundaries):
   if re.match(r'(?:\$w)?'+name+r'_',lines[start]):
    stop=boundaries[j+1] if j+1<len(boundaries) else len(lines)
    body='\n'.join(lines[start:stop])
    ranges.append({'binding':lines[start],'start':start+1,'stop':stop,'BuildState_sites':body.count('Stepladder.Syntax.Slab.BuildState! ['),'SlotCons_sites':body.count('Stepladder.Syntax.Slab.SlotCons! [')})
    (work/arm/(name+'.stg')).write_text(body+'\n')
  workers[name]=ranges
 report[arm]={'BuildState_sites':len(sites),'site_locations':sites,'workers':workers}
(work/'stg-sites.json').write_text(json.dumps(report,indent=2)+'\n')
for arm,r in report.items():
 print(arm,r['BuildState_sites'],{k:sum(x['BuildState_sites'] for x in v) for k,v in r['workers'].items()})
