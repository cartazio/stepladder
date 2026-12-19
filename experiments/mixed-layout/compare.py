"""Compare checked sibling worktrees, using serial balanced orders on one CPU."""
import ast, hashlib, json, os, subprocess, statistics as st, sys
from pathlib import Path

root,trace,dest = [Path(s).resolve() for s in sys.argv[1:]]
variants = ('native','bytes','small','cmm')
repeats = 12
cpu = os.environ.get('PROBE_CPU','2')
perf = os.environ.get('PERF','perf')
def sha(p): return hashlib.sha3_256(p.read_bytes()).hexdigest()
def git(p,*args): return subprocess.check_output(['git','-C',p,*args],text=True).strip()
runs=[];metadata={}
for variant in variants:
    wd=root/('layout-'+variant)/'experiments/mixed-layout'
    assert not git(wd,'status','--porcelain'), (variant,'dirty')
    binary=wd/'dist-probes'/variant/'probe'
    metadata[variant]=dict(commit=git(wd,'rev-parse','HEAD'),binary_sha3=sha(binary),
                           parent=git(wd,'rev-parse','HEAD^'),shapes=sha(wd/'shapes.txt'))
    subprocess.run(['taskset','-c',cpu,binary,'bench',trace,'1','+RTS','-T','-A4m'],cwd=wd,stdout=subprocess.DEVNULL,check=True)
assert len({(r['parent'],r['shapes']) for r in metadata.values()})==1
orders=((0,1,3,2),(1,2,0,3),(2,3,1,0),(3,0,2,1))
for block,order in enumerate(orders*2):
    for ix in order:
        v=variants[ix]
        wd=root/('layout-'+v)/'experiments/mixed-layout'
        cmd=['taskset','-c',cpu,perf,'stat','-x',';','-e','{cycles:u,instructions:u,branches:u,branch-misses:u}',
             '-e','minor-faults,major-faults','--','dist-probes/'+v+'/probe','bench',str(trace),str(repeats),'+RTS','-T','-A4m']
        r=subprocess.run(cmd,cwd=wd,capture_output=True,text=True,check=True,env=dict(os.environ,LC_ALL='C'))
        count,ns,alloc,gcs,gc_ns=ast.literal_eval(r.stdout)
        assert count == repeats*trace.stat().st_size
        row=dict(variant=v,block=block,cmd=cmd,objects=count,ns=ns,alloc=alloc,gcs=gcs,gc_ns=gc_ns,raw=r.stderr)
        for line in r.stderr.splitlines():
            cols=line.split(';')
            if len(cols)>=5:
                assert float(cols[4])==100,cols
                row[cols[2]]=int(cols[0])
        assert all(k in row for k in ['cycles:u','instructions:u','branches:u','branch-misses:u','minor-faults','major-faults'])
        runs.append(row)
        print(v,block,round(ns/count,4),alloc,flush=True)
summary={}
for v in variants:
    rows=[row for row in runs if row['variant']==v]
    summary[v]={key:st.median(r[key]/r['objects'] for r in rows) for key in
                ['ns','alloc','gc_ns','cycles:u','instructions:u','branches:u','branch-misses:u']}
    summary[v]['ns_range']=[fn(r['ns']/r['objects'] for r in rows) for fn in (min,max)]
out=dict(author='Carter Schonwald',scope='Shape replay only. Loop time includes GC, excludes final major collection. Allocation delta includes accounting collection. Perf covers full process. 1024-result ring, one Cell per input, repeated pointers and repeated words.',trace_sha3=sha(trace),metadata=metadata,per_object=summary,runs=runs)
with dest.open('x') as f: json.dump(out,f,indent=2); f.write('\n')
print(json.dumps(summary,indent=2))
