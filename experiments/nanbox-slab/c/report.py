#!/usr/bin/env python3
"""Render existing C/HS full-file captures; never run a workload.
Usage: report.py CAPTURE NEW_OUTPUT [ARM=PROFILED_SLAB_HS ...]
Native DWARF stack segments are not complete logical Haskell stacks.
"""
from pathlib import Path
from collections import Counter
from statistics import median, mean
from decimal import Decimal
import hashlib, importlib.util, json, os, re, subprocess, sys
sys.dont_write_bytecode = True
root = Path(__file__).resolve().parents[3]
capture, out = map(Path, sys.argv[1:3]); out.mkdir(exist_ok=False)
source_paths = dict(x.split('=', 1) for x in sys.argv[3:])
plan = json.loads((capture/'plan.json').read_text())
helpers = root/'experiments/mixed-layout/direct'
def module(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m); return m
time = module('time_profile', helpers/'time-profile.py')
ibs = module('ibs', helpers/'check-ibs.py')
layers = module('layers', helpers/'profile-layers.py')
source_helper = module('source_helper', root/'experiments/nanbox-slab/profiling/packed-capacity/analyze-profiles.py')
def pairs(path):
    return dict(line.split('=', 1) for line in path.read_text().splitlines() if '=' in line)
def counters(path):
    result = {}
    for line in path.read_text().splitlines():
        a = line.split(';')
        if len(a) > 4 and not line.startswith('#'):
            assert not a[0].startswith('<'), line
            result[a[2]] = float(a[0])
            assert float(a[4]) == 100, ('multiplexed counter', line)
    return result
result = {'plan': plan, 'arms': {}}
frames, frame_ids, profiles = [], {}, []
for arm, binary in plan['arms'].items():
    exe = Path(binary['path'])
    with exe.open('rb') as f: assert hashlib.file_digest(f, 'sha3_256').hexdigest() == binary['sha3_256']
    outputs = sorted(capture.glob('run-*-'+arm+'.out'))
    rows = [pairs(p) for p in outputs]
    stat = [counters(p.with_suffix('.stat')) for p in outputs]
    info = {'repetitions': len(rows), 'seconds': [float(r['load_seconds']) for r in rows],
            'median_seconds': median(float(r['load_seconds']) for r in rows),
            'phase_means': {k: mean(float(r[k]) for r in rows) for k in
                ['mmap_seconds','build_seconds','finalize_seconds','teardown_seconds','scan_seconds','arena_advice_seconds','copy_advice_seconds'] if k in rows[0]},
            'counter_medians': {k: median(r[k] for r in stat) for k in stat[0]},
            'cache_counters': counters(capture/(arm+'-cache-stat.stat'))}
    for k in ['slab_bytes','objects','growths','capacity_bytes','arena_advised_bytes','copy_advised_bytes','stack_peak_bytes','peak_rss_kib','load_allocated_bytes','load_live_bytes_after_gc']:
        if k in rows[0]: info[k] = median(float(r[k]) for r in rows)
    prefix = capture/(arm+'-cpu-time')
    data = prefix.with_suffix('.data'); raw = out/(arm+'.script')
    with raw.open('w') as f:
        subprocess.run([os.environ['PERF'],'script','--ns','-i',str(data),'-F',
                        'comm,pid,tid,cpu,time,period,event,ip,sym,dso'],stdout=f,check=True)
    samples = time.read_samples(raw); records = time.record_types(data)
    assert records[9] == len(samples)
    phase = pairs(prefix.with_suffix('.out'))
    accepted = [r for r in samples if int(phase['load_start_ns']) <= r['ns'] <= int(phase['load_stop_ns'])]
    assert {r['cpu'] for r in accepted} == {plan['cpu']}
    resolved = time.resolve(exe, accepted)
    op = None
    if arm in source_paths:
        source = Path(source_paths[arm]).read_text()
        _, op = source_helper.source_definitions(source)
        info['profiled_source_sha3'] = hashlib.sha3_256(source.encode()).hexdigest()
    def label(ip, sym, dso):
        loc = resolved.get(ip, {})
        # Verified Cmm/asm correction already recorded by the packed-capacity
        # analyzer, gated by the exact original binary hash. DWARF wrongly
        # inherits renderRecord's line over this lexical control-scan helper.
        if binary['sha3_256'] == 'c5b021e426c9176980911295a9400db1566892efd65720ad2236b36f03ab90d8' and 0x41b8b8 <= ip < 0x41bb30:
            return 'Stepladder.Syntax.Slab.logical.control_scan [Cmm+assembly]'
        if op and (name := op(loc.get('source',''))): return name
        return time.display(loc['dwarf_function'] if loc.get('dwarf_function') not in (None, '??') else sym)
    counts, modules, depths = Counter(), Counter(), Counter()
    stacks, weights = [], []
    kernel_partition, fault_details, fault_callers, phase_partition = (Counter() for _ in range(4))
    # Classify kernel samples by observed ancestors, counting each sample once.
    # A missing ancestor is not proof that an incomplete callchain wasn't a fault.
    fault_names = {'do_user_addr_fault', 'handle_mm_fault', '__handle_mm_fault',
                   'exc_page_fault', 'asm_exc_page_fault'}
    anon_names = {'do_anonymous_page', 'do_huge_pmd_anonymous_page', 'do_wp_page', 'wp_page_copy'}
    file_names = {'filemap_fault', 'do_read_fault', 'do_fault'}
    start = int(phase['load_start_ns'])
    mapped = start + int(Decimal(phase.get('mmap_seconds','0')) * 10**9)
    built = mapped + int(Decimal(phase.get('build_seconds','0')) * 10**9)
    advice_ranges = []
    for kind in ['arena','copy']:
        lo, hi = int(phase.get(kind+'_advice_start_ns','0')), int(phase.get(kind+'_advice_stop_ns','0'))
        if hi:
            assert start <= lo <= hi <= int(phase['load_stop_ns'])
            advice_ranges.append((lo,hi,kind+'_advice'))
    for row in accepted:
        advice_phase = next((name for lo,hi,name in advice_ranges if lo <= row['ns'] < hi), None)
        leaf = row['frames'][0]; name = label(*leaf)
        counts[name] += row['weight']
        kernel = leaf[2] == '[kernel.kallsyms]'
        kernel_names = {sym.split('+')[0].split('.')[0] for _,sym,dso in row['frames'] if dso == '[kernel.kallsyms]'}
        fault = kernel and not advice_phase and bool(kernel_names & (fault_names | anon_names | file_names))
        bucket = 'advice_kernel' if kernel and advice_phase else ('fault_chain' if fault else ('other_kernel' if kernel else 'userspace'))
        kernel_partition[bucket] += row['weight']
        if 'build_seconds' in phase:
            segment = advice_phase or ('mmap' if row['ns'] < mapped else ('build' if row['ns'] < built else 'finalize'))
            phase_partition[(segment, bucket)] += row['weight']
        if fault:
            category = 'anonymous_or_cow' if kernel_names & anon_names else ('file_backed' if kernel_names & file_names else 'unspecified_fault')
            fault_details[category] += row['weight']
            caller = next((f for f in row['frames'] if f[0] in resolved), None)
            caller_label = label(*caller) if caller else 'unresolved userspace caller'
            fault_callers[caller_label] += row['weight']
        location = resolved.get(leaf[0], {}).get('source','')
        hs_module = re.search(r'/(Stepladder/[^:]+)\.hs:', location)
        symbol_module = re.search(r'(?:^|_)((?:[A-Z][A-Za-z0-9]*\.)+[A-Z][A-Za-z0-9]*)_', name)
        if hs_module: unit = hs_module[1].replace('/', '.')
        elif symbol_module: unit = symbol_module[1]
        elif 'StructuralIndex.hs:' in location: unit = 'StructuralIndex'
        elif '.c:' in location: unit = Path(location.split(':')[0]).name
        else: unit = Path(leaf[2]).name
        modules[unit] += row['weight']; depths[len(row['frames'])] += 1
        stack = []
        for frame in reversed(row['frames']):
            name = label(*frame)
            if name not in frame_ids: frame_ids[name] = len(frames); frames.append({'name':name})
            stack.append(frame_ids[name])
        stacks.append(stack); weights.append(row['weight'])
    total = sum(weights)
    assert sum(counts.values()) == sum(modules.values()) == sum(kernel_partition.values()) == total
    assert sum(fault_details.values()) == sum(fault_callers.values()) == kernel_partition['fault_chain']
    if phase_partition: assert sum(phase_partition.values()) == total
    info['kernel_partition_seconds'] = {k:v/1e9 for k,v in kernel_partition.items()}
    info['fault_detail_seconds'] = {k:v/1e9 for k,v in fault_details.items()}
    info['fault_caller_seconds'] = {k:v/1e9 for k,v in fault_callers.most_common()}
    info['phase_partition_seconds'] = [{'phase':p,'category':c,'seconds':v/1e9} for (p,c),v in phase_partition.items()]
    info.update(sampled_cpu_seconds=total/1e9, profile_wall_seconds=float(phase['load_seconds']),
        samples=len(accepted), outside_phase=len(samples)-len(accepted), record_counts=dict(records),
        stack_depths=dict(depths), functions=[(n,w/1e9) for n,w in counts.most_common()],
        modules=[(n,w/1e9) for n,w in modules.most_common()])
    time.svg_flame(out/(arm+'-flame.svg'),arm+' — full Voron, -O2 -g2',stacks,weights,[f['name'] for f in frames])
    profiles.append({'type':'sampled','name':arm,'unit':'nanoseconds','startValue':0,'endValue':total,'samples':stacks,'weights':weights})
    info['ibs'] = {}
    for mode in ['ibs-op','ibs-fetch']:
        data = capture/(arm+'-'+mode+'.data')
        audit = ibs.inspect(data, expected_cpu=plan['cpu'])
        symbolized = layers.symbolize(exe,data,audit)
        hot = []
        for row in [x for x in symbolized['addresses'] if x['resolution'] != 'perf DSO/kernel'][:10]:
            ip = int(row['ip'],16)
            text = subprocess.check_output(['objdump','-d','--no-show-raw-insn',
                '--start-address='+hex(ip),'--stop-address='+hex(ip+16),str(exe)],text=True)
            ins = [m[2] for l in text.splitlines() if (m:=re.fullmatch(r'\s*([0-9a-f]+):\s+(.+)',l)) and int(m[1],16)==ip]
            assert len(ins)==1 and '(bad)' not in ins[0]
            symbol = re.search(r'(?m)^[0-9a-f]+ <([^>]+)>:', text)
            hot.append(dict(row,instruction=ins[0],disassembly_symbol=symbol[1] if symbol else None))
        info['ibs'][mode] = {k:v for k,v in audit.items() if k not in ['accepted_ip_counts','top_ips','op_counter_low7']}
        info['ibs'][mode].update(random_counter_values=len(audit['op_counter_low7']),hot_instructions=hot)
    result['arms'][arm] = info
    print(arm, 'median',info['median_seconds'],'sample CPU',info['sampled_cpu_seconds'],flush=True)
    print(info['functions'][:12],flush=True)
(out/'profiles.speedscope.json').write_text(json.dumps({'$schema':'https://www.speedscope.app/file-format-schema.json',
    'name':'Full Voron — '+', '.join(plan['arms']), 'activeProfileIndex':0,
    'shared':{'frames':frames},'profiles':profiles}))
(out/'results.json').write_text(json.dumps(result,indent=2)+'\n')
