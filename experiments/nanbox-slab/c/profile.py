#!/usr/bin/env python3
"""Full-file phase-gated profiling; no test or probe workload.
Usage: compare.py NEW_OUTPUT_DIR INPUT ARM=EXECUTABLE [ARM=EXECUTABLE ...]
PERF and LD_LIBRARY_PATH are inherited. Only the loader is pinned by perf-phase.sh.
"""
import hashlib, json, os, pathlib, random, secrets, subprocess, sys, time
root = pathlib.Path(__file__).resolve().parents[3]
out = pathlib.Path(sys.argv[1]).resolve()
out.mkdir(parents=True, exist_ok=False)
source = pathlib.Path(sys.argv[2]).resolve()
arms = dict(arg.split('=', 1) for arg in sys.argv[3:])
arms = {name: str(pathlib.Path(path).resolve()) for name, path in arms.items()}
seed = secrets.randbits(64)
rng = random.Random(seed)
cycle = list(arms)
rng.shuffle(cycle)
order = [cycle[i:] + cycle[:i] for i in range(len(cycle))]
order *= 4
rng.shuffle(order)
def fingerprint(path):
    p = pathlib.Path(path)
    with p.open('rb') as f: digest = hashlib.file_digest(f, 'sha3_256').hexdigest()
    return {'path': str(p), 'bytes': p.stat().st_size, 'sha3_256': digest}
plan = {'author': 'Carter Schonwald', 'seed': str(seed), 'python': sys.version, 'cycle': cycle, 'randomization': 'OS secrets.randbits(64); Python random.Random(seed); shuffle arm cycle, form all cyclic rotations, shuffle repetition order; each arm occupies each position four times', 'order': order, 'input': fingerprint(source), 'arms': {n: fingerprint(p) for n,p in arms.items()}, 'flags': '-O2 -g2; no -prof; no tests', 'cpu': int(os.environ.get('SL_CPU', '2')), 'RTS_Haskell_only': ['-T','-s'], 'environment': {k: os.environ.get(k) for k in ['PERF','LD_LIBRARY_PATH','GHCRTS','SL_CPU']}}
(out/'processes-before.txt').write_text(subprocess.check_output(['ps','-eo','pid,ppid,psr,comm,args'],text=True))
(out/'plan.json').write_text(json.dumps(plan, indent=2)+'\n')
env = dict(os.environ); env.pop('GHCRTS', None)
runner = root/'experiments/mixed-layout/direct/perf-phase.sh'
def wait_for_other_workloads():
    while True:
        active = False
        for p in pathlib.Path('/proc').iterdir():
            if not p.name.isdigit(): continue
            try:
                args = (p/'cmdline').read_bytes().split(b'\0')
                exe = pathlib.Path(os.fsdecode(args[0])).name
            except (OSError, IndexError): continue
            if exe.startswith(('step-slab','step-size','step-produce')) or (exe == 'perf' and any(x in args for x in [b'record', b'stat'])):
                active = True; break
        if not active: return
        time.sleep(1)
def run(mode, prefix, arm):
    wait_for_other_workloads()
    is_scanner = pathlib.Path(arms[arm]).name.startswith('step-size')
    argv = ['bash',str(runner),mode,prefix,arms[arm],
            '--scan-only' if is_scanner else '--load-only',str(source)]
    if pathlib.Path(arms[arm]).name == 'step-slab': argv += ['+RTS','-T','-s']
    start = time.time_ns()
    p = subprocess.run(argv,cwd=out,env=env)
    with (out/'commands.jsonl').open('a') as f:
        f.write(json.dumps({'argv':argv,'start_ns':start,'stop_ns':time.time_ns(),'exit':p.returncode})+'\n')
    print(prefix, p.returncode, flush=True)
    if p.returncode: raise SystemExit(p.returncode)
for repetition,names in enumerate(order,1):
    for name in names: run('stat',f'run-{repetition}-{name}',name)
for name in arms:
    for mode in ['cpu-time','ibs-op','ibs-fetch','cache-stat']: run(mode,f'{name}-{mode}',name)
