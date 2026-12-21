#!/usr/bin/env python3
"""Full-file phase-gated profiling; no test or probe workload.
Usage: compare.py NEW_OUTPUT_DIR INPUT ARM=EXECUTABLE [ARM=EXECUTABLE ...]
PERF and LD_LIBRARY_PATH are inherited. Only the loader is pinned by perf-phase.sh.
"""
import hashlib, itertools, json, os, pathlib, random, secrets, subprocess, sys, time
root = pathlib.Path(__file__).resolve().parents[4]
out = pathlib.Path(sys.argv[1]).resolve()
out.mkdir(parents=True, exist_ok=False)
source = pathlib.Path(sys.argv[2]).resolve()
arms = dict(arg.split('=', 1) for arg in sys.argv[3:])
arms = {name: str(pathlib.Path(path).resolve()) for name, path in arms.items()}
seed = secrets.randbits(64)
order = list(itertools.permutations(arms))
if len(arms) == 2: order *= 2
random.Random(seed).shuffle(order)
def fingerprint(path):
    p = pathlib.Path(path)
    with p.open('rb') as f: digest = hashlib.file_digest(f, 'sha3_256').hexdigest()
    return {'path': str(p), 'bytes': p.stat().st_size, 'sha3_256': digest}
plan = {'author': 'Carter Schonwald', 'seed': str(seed), 'randomization': 'OS secrets.randbits(64); Python random.Random(seed).shuffle of balanced complete permutations', 'order': order, 'input': fingerprint(source), 'arms': {n: fingerprint(p) for n,p in arms.items()}, 'flags': '-O2 -g2; no -prof; no tests', 'cpu': 2, 'RTS': ['-T','-s'], 'environment': {k: os.environ.get(k) for k in ['PERF','LD_LIBRARY_PATH','GHCRTS']}}
(out/'plan.json').write_text(json.dumps(plan, indent=2)+'\n')
env = dict(os.environ); env.pop('GHCRTS', None)
runner = root/'experiments/mixed-layout/direct/perf-phase.sh'
def run(mode, prefix, arm):
    argv = ['bash',str(runner),mode,prefix,arms[arm],'--load-only',str(source),'+RTS','-T','-s']
    start = time.time_ns()
    p = subprocess.run(argv,cwd=out,env=env)
    with (out/'commands.jsonl').open('a') as f:
        f.write(json.dumps({'argv':argv,'start_ns':start,'stop_ns':time.time_ns(),'exit':p.returncode})+'\n')
    print(prefix, p.returncode, flush=True)
    if p.returncode: raise SystemExit(p.returncode)
for block,names in enumerate(order,1):
    for name in names: run('stat',f'block-{block}-{name}',name)
for name in arms:
    for mode in ['cpu-time','ibs-op','ibs-fetch','cache-stat']: run(mode,f'{name}-{mode}',name)
