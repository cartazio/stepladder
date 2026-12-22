#!/usr/bin/env python3
"""Inspect real arena/final-slab VMAs in a separate full-file GDB run.
Usage: inspect-mappings.py EXECUTABLE INPUT NEW_JSON
Not a timing run. No binary changes; ASLR remains enabled. x86-64 SysV ABI.
"""
from pathlib import Path
import json, os, re, subprocess, sys, tempfile
exe, source, output = map(lambda s: Path(s).resolve(), sys.argv[1:])
assert not output.exists()
text = subprocess.check_output(['objdump','-d','--no-show-raw-insn',str(exe)],text=True)
main = re.search(r'(?ms)^[0-9a-f]+ <main>:\n(.*?)(?=^[0-9a-f]+ <)',text)[1]
ins = [(int(m[1],16),m[2]) for l in main.splitlines() if (m:=re.fullmatch(r'\s*([0-9a-f]+):\s+(.+)',l))]
allocs = [i for i,(_,s) in enumerate(ins) if re.search(r'call\s+.*<malloc@plt>',s)]
gates = [i for i,(_,s) in enumerate(ins) if re.search(r'call\s+.*<gate>',s)]
assert len(allocs)==2 and len(gates)==2, (allocs,gates)
# At each malloc call, rdi is the requested byte extent; its return is in rax.
# Capture arena backing before allocating the final copy, then final backing
# after the old arena has been freed and the final timing gate has closed.
actions = [(ins[allocs[0]][0],'arena_size'),(ins[allocs[0]+1][0],'arena_address'),
           (ins[allocs[1]][0],'arena_snapshot_and_copy_size'),
           (ins[allocs[1]+1][0],'copy_address'),(ins[gates[1]+1][0],'copy_snapshot')]
script = '''import gdb, json, re
allocations = {}
snapshots = []
def snapshot(label):
    address, extent = allocations[label]
    pid = gdb.selected_inferior().pid
    with open('/proc/%d/smaps' % pid) as f: lines=f.read().splitlines()
    maps=[]; current=None
    for line in lines:
        m=re.match(r'^([0-9a-f]+)-([0-9a-f]+) (.*)$',line)
        if m:
            current={'start':int(m[1],16),'end':int(m[2],16),'header':line,'fields':{}}
            maps.append(current)
        elif current is not None and ':' in line:
            k,v=line.split(':',1); current['fields'][k]=v.strip()
    matching=[m for m in maps if m['start'] < address+extent and address < m['end']]
    assert matching and sum(min(m['end'],address+extent)-max(m['start'],address) for m in matching)==extent
    snapshots.append({'allocation':label,'address':hex(address),'requested_bytes':extent,
        'stage':'after build, before final malloc' if label=='arena' else 'after final copy and freeing arena',
        'mappings':matching})
class Observe(gdb.Breakpoint):
    def __init__(self, address, action):
        super().__init__('*'+hex(address), internal=True)
        self.action=action
    def stop(self):
        a=self.action
        if a=='arena_size': allocations['arena']=[None,int(gdb.parse_and_eval('$rdi'))]
        elif a=='arena_address': allocations['arena'][0]=int(gdb.parse_and_eval('$rax'))
        elif a=='arena_snapshot_and_copy_size':
            snapshot('arena'); allocations['copy']=[None,int(gdb.parse_and_eval('$rdi'))]
        elif a=='copy_address': allocations['copy'][0]=int(gdb.parse_and_eval('$rax'))
        elif a=='copy_snapshot': snapshot('copy')
        return False
'''
script += '\nfor address,action in '+repr(actions)+': Observe(address,action)\n'
script += "gdb.execute('run')\nassert len(snapshots)==2\n"
script += 'with open('+repr(str(output))+",'x') as f: json.dump({'executable':"+repr(str(exe))+",'input':"+repr(str(source))+",'aslr':'enabled','note':'separate diagnostic; smaps counters describe whole VMAs, including any allocator/coalesced excess','snapshots':snapshots},f,indent=2)\n"
with tempfile.TemporaryDirectory(prefix='stepladder-smaps-') as tmp:
    script_path=Path(tmp)/'observe.py';script_path.write_text(script)
    env=dict(os.environ,LC_ALL='C');env.pop('SL_PERF_CTL',None);env.pop('SL_PERF_ACK',None)
    run=subprocess.run(['gdb','-q','-batch','-ex','set pagination off','-ex','set debuginfod enabled off',
        '-ex','set disable-randomization off','-ex','set exec-wrapper taskset -c '+os.environ.get('SL_CPU','9'),
        '-ex','source '+str(script_path),'--args',str(exe),'--load-only',str(source)],
        text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,env=env,check=True)
    assert 'exited normally' in run.stdout and output.exists(),run.stdout
    print(run.stdout)
    print(output.read_text())
