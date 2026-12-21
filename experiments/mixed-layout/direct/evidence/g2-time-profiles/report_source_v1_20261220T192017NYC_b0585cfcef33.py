from pathlib import Path
from datetime import datetime
from zoneinfo import ZoneInfo
import hashlib,json,shutil,subprocess,zipfile

root=Path.cwd();cap=root/'dist-perf-g2';render=root/'dist-perf-g2-render-v2';ins=root/'dist-perf-g2-render'
export=root.parent.parent/'deliverables'/'g2-profile';export.mkdir(parents=True,exist_ok=False)
evidence=root/'experiments/mixed-layout/direct/evidence/g2-time-profiles';evidence.mkdir()
stamp=datetime.now(ZoneInfo('America/New_York')).strftime('%Y%m%dT%H%M%S')
index={}; paths={}
def put(key,p,kind='output',commit=True):
    data=p.read_bytes();digest=hashlib.sha3_256(data).hexdigest()
    name='{}_v1_{}NYC_{}{}'.format(key,stamp,digest[:12],p.suffix)
    target=export/name;target.write_bytes(data)
    assert hashlib.sha3_256(target.read_bytes()).hexdigest()==digest
    index[key]=dict(file=name,kind=kind,sha3_256=digest,origin=str(p),bytes=len(data));paths[key]=target
    if commit:shutil.copyfile(target,evidence/name)
    return name

for key,rel in [
 ('time_profile_source','experiments/mixed-layout/direct/time-profile.py'),
 ('stack_capture_audit_source','experiments/mixed-layout/direct/check-stack-capture.py'),
 ('ibs_audit_source','experiments/mixed-layout/direct/check-ibs.py'),
 ('ibs_annotation_source','experiments/mixed-layout/direct/annotate-ibs.py'),
 ('ibs_symbolization_source','experiments/mixed-layout/direct/profile-layers.py'),
 ('perf_capture_source','experiments/mixed-layout/direct/perf-phase.sh'),
 ('build_control_source','experiments/mixed-layout/direct/build-control.sh'),
 ('incremental_definition','src/Stepladder/Internal/Incremental.hs'),
 ('document_stream_definition','experiments/mixed-layout/direct/generated/shared/Stepladder/Internal/DocumentStream.hs'),
 ('model_stream_definition','experiments/mixed-layout/direct/generated/shared/Stepladder/Model/Stream.hs'),
 ('event_decoder_definition','experiments/mixed-layout/direct/generated/shared/Stepladder/Internal/EventDecoder.hs'),
 ('decimal_definition','src/Stepladder/Internal/Decimal.hs'),
 ('structure_definition','src/Stepladder/Internal/Structure.hs'),
 ('report_source','dist-perf-g2/write-report.py')]:
    put(key,root/rel,'source')
for key,p in [
 ('g2_time_layers',render/'time-layers.json'),('g2_flame_graph',render/'shared-flame.svg'),
 ('g2_flame_preview',render/'shared-flame.png'),('g2_speedscope',render/'time.speedscope.json'),
 ('g2_hot_instructions',ins/'shared-instructions.json'),('g2_instruction_listing',ins/'shared-instructions.txt'),
 ('g2_stack_audit',cap/'shared-stack-audit.json'),('g2_build_verification',cap/'build-verification.json'),
 ('g2_capture_manifest',cap/'manifest.json'),('g2_unwind_diagnostics',cap/'unwind-debug.txt'),
 ('g2_register_crosscheck',cap/'register-crosscheck.txt'),('g2_live_gdb_stack',cap/'live-stack.txt'),
 ('g2_live_gdb_commands',cap/'live-stack.gdb'),
 ('g2_ibs_op_audit',cap/'shared-ibs-op.audit.json'),('g2_ibs_fetch_audit',cap/'shared-ibs-fetch.audit.json'),
 ('g2_ibs_op_symbols',ins/'shared-ibs-op.json'),('g2_ibs_fetch_symbols',ins/'shared-ibs-fetch.json')]:
    put(key,p)
for stem in ['shared','shared-ibs-op','shared-ibs-fetch']:
    for ext in ['data','out','err','evlist']:
        put('g2_'+stem.replace('-','_')+'_'+ext,cap/(stem+'.'+ext),commit=(ext!='data'))
manifest=json.loads((cap/'manifest.json').read_text());put('g2_loader_binary',Path(manifest['binaries']['shared']['path']),commit=False)
profile=json.loads((render/'time-layers.json').read_text())['profiles']['shared']
stack=json.loads((cap/'shared-stack-audit.json').read_text())
annot=json.loads((ins/'shared-instructions.json').read_text())
phase=dict(s.split('=',1) for s in (cap/'shared.out').read_text().splitlines() if '=' in s)

def link(key,title):return '[{}]({})'.format(title,index[key]['file'])
report=['# Full Voron: normal -O2 -g2 CPU profile','', 'Author: Carter Schonwald','',
'## Measurement', '',
'Actual semantic AP214 loader, shared-handoff immutable Native representation; 3,645,173 entities. Load phase only: reading, parsing and constructing the retained model. No saving or verification reload inside this timing.', '',
'Elapsed load: **{:.6f} s**. CPU-clock samples: **{}**, representing **{:.6f} CPU s**. These are one-run sampled own-instruction times, not per-call durations or an A/B throughput result.'.format(float(phase['load_seconds']),profile['samples'],profile['sampled_cpu_seconds']), '',
'Compiler command audit: 20 invocations end in `-O2 -g2`; no `-prof`. Runtime identifies itself as `rts_v`. Four Cabal suites passed: generation, laws/roundtrip, stress, shared handoffs. Dependencies supplied with GHC were not rebuilt by this work. Debug sections are present; their presence is not proof of successful stack unwinding.', '',
'CPU time: `-e cpu-clock -F 997 --call-graph dwarf,32768`. This timer sampling is **not randomized**. Precise instruction positions come from separate AMD IBS captures: Op `ibs_op/cnt_ctl=1/ -c 4194304`; Fetch `ibs_fetch/rand_en=1/ -c 262144`. Op accepted 12,317 of 12,319 samples (two invalid/inexact RIPs excluded); Fetch accepted 50,652. Op raw low-seven-bit counters cover all 128 values; Fetch randomization bit is set. No lost, throttled or outside-phase samples; all samples on CPU 2. Only the loader was pinned. All captures used the same binary hash.', '',
'Configuration references: [GHC 9.14.2 debug levels](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html), [perf record 7.3.8](https://github.com/gregkh/linux/blob/v7.3.8/tools/perf/Documentation/perf-record.txt), [AMD IBS driver](https://github.com/gregkh/linux/blob/v7.3.8/arch/x86/events/amd/ibs.c).', '',
'## Modules and functions', '',
'Each sample contributes to one module/native bucket and one procedure. Totals conserve all sample weights. Module totals include functions not shown among the leading six below. Generated block labels are preserved, not silently assigned to guessed source functions.', '',
'**Attribution correction:** the DWARF region labelled `Incremental.$fEqToken_$c/=` covers the byte scanner (`advance.go`, line 206), and the region labelled `Incremental.finishM` covers `logicalChunk.copy` (line 96). They are not measurements of token equality or EOF processing. GHC optimized source locations and enclosing names can differ from lexical ownership.', '']
for module in profile['modules']:
    report+=['### {} — {:.1f} ms ({:.2f}%)'.format(module['module'],module['cpu_ns']/1e6,module['percent']),'', '| Machine procedure / debug region | CPU ms | % of module |','|---|---:|---:|']
    for f in module['functions'][:6]: report.append('| `{}` | {:.1f} | {:.2f} |'.format(f['name'],f['cpu_ns']/1e6,f['percent_of_module']))
    report+=['']
report+=['## Actual source definitions','']
for key,title in [('document_stream_definition','DocumentStream: recognize, lines 119–214'),('incremental_definition','Incremental: logicalChunk 92–110; drive 115 onward; advance 204–211'),('model_stream_definition','Model.Stream: foldExchangeWithRecords, line 90 onward'),('event_decoder_definition','EventDecoder: resume, lines 62–72'),('decimal_definition','Decimal: decodeReal/decodeBuffer, lines 24 and 95 onward'),('structure_definition','Structure: transition/stepValid, lines 104–156')]:report.append('- '+link(key,title))
report+=['','## Hot instructions','','Counts are accepted precise IBS Op observations, not CPU time or branch-misprediction counts. Fetch observations are a distinct sampling distribution; Fetch-only addresses need not be instruction boundaries. Disassembly is anchored at exact Op addresses when embedded info tables disrupt linear disassembly.','','| IP | Instruction | Op | Fetch |','|---|---|---:|---:|']
for r in sorted(annot['instructions'],key=lambda x:-x['op_samples'])[:15]:report.append('| `{}` | `{}` | {} | {} |'.format(r['address'],r['instruction'],r['op_samples'],r['fetch_samples']))
report+=['','The highest single Op address overall was kernel `_copy_to_iter`, `0xffffffffaeed8361`, 233 observations. The table above is executable-local disassembly; no kernel instruction bytes were recovered here. The prominent local addresses belong to `stg_ap_0_fast` and the control-byte filtering copy; these counts alone do not establish cache misses, branch misses, or stall latency.','','## Captured stacks','','![Observed stack flame graph]('+index['g2_flame_preview']['file']+')','',link('g2_flame_graph','Full SVG with hover names')+' · '+link('g2_speedscope','Speedscope profile'),'',
'Of 5,184 CPU-time samples, 3,265 resolve to Haskell source. **All 3,265 recover exactly one frame**, and **none captures the word at saved RBP**. Across all code, 3,979 samples are single-frame; native/RTS/kernel segments reach 31 frames. There are 15 unresolved leaf samples. The chart is an observed-stack flame graph, not a complete Haskell call tree.', '',
'Example sample: RIP `0x13bc45f`, RBP `0x42004fd930`; saved native stack `[0x7ffd4297dc38, 0x7ffd4297e000)`, only 968 bytes copied from the requested 32,768. Perf itself reports:','', '```text','unwind: access_mem 0x42004fd930 not inside range 0x7ffd4297dc38-0x7ffd4297e000','```','',
'The [kernel stack-copy implementation](https://github.com/gregkh/linux/blob/v7.3.8/kernel/events/core.c#L7560-L7595) copies from architectural SP. The [perf libdw memory callback](https://github.com/gregkh/linux/blob/v7.3.8/tools/perf/util/unwind-libdw.c#L215-L252) looks in that saved range, then a backing DSO. It cannot find this omitted STG stack memory there.', '',
'A live GDB check at the same copy-loop IP can read memory at RBP, but `bt` still produced only the current frame and a null caller. Therefore adding STG-stack capture is a concrete necessary repair for these perf samples, **not yet a demonstrated complete unwind fix**. No kernel/perf patch was made. No inclusive Haskell call-tree timings are claimed.', '',
'## State frequency and source order','',
'Exact state visitation/transition counts were not collected. CPU time and IBS IP observations are not state-entry counts. Inspected machine code: recognize uses a tag-indexed jump table at 0x13aee48–0x13aee59; drive uses one at 0x13b48fb–0x13b490c; resume uses a balanced four-way tag tree (<3, then <2 or <4). The outer drive case resumes at chunk boundaries, not every byte. The ordered guard chain in between tests chunk end, space, slash, backslash, quotes, letters/symbol prefixes, numbers/signs, dot, punctuation, error. No frequency-based ordering claim has been established.', '',
'## Evidence and reproducibility','',
link('g2_time_layers','All function/module/source-line timings and weighted samples')+' · '+link('g2_hot_instructions','Instruction annotations')+' · '+link('g2_stack_audit','Raw-register/stack-memory audit')+' · '+link('g2_build_verification','Compiler/test verification')+' · '+link('g2_capture_manifest','Commands and executable identity'),'',
'No parser, generator or representation changes were made in this profiling step. The previous shared-handoff fixes and original-baseline comparisons remain in the earlier committed evidence; this run is not a new baseline comparison. Exact PAP-target census is unchanged and remains capability-blocked; no state census is claimed.','']
reportpath=cap/'report.md';reportpath.write_text('\n'.join(report));put('g2_profile_report',reportpath)
indexpath=export/'index.json';indexpath.write_text(json.dumps(dict(author='Carter Schonwald',files=index),indent=2)+'\n')
# The unversioned index is only an operational pointer. Its archived copy is content-addressed too.
put('g2_artifact_index',indexpath)
zipdraft=export/'g2_profile_bundle---draft-v1.zip'
with zipfile.ZipFile(zipdraft,'x',compression=zipfile.ZIP_DEFLATED,compresslevel=3) as z:
    for key,p in paths.items():z.write(p,arcname=p.name)
with zipdraft.open('rb') as f: digest=hashlib.file_digest(f,'sha3_256').hexdigest()
zipname='g2_profile_bundle_v1_{}NYC_{}.zip'.format(stamp,digest[:12]);zipdraft.rename(export/zipname)
with zipfile.ZipFile(export/zipname) as z:assert z.testzip() is None
summary=dict(export=str(export),evidence=str(evidence),zip=zipname,files=index)
(cap/'export-index.json').write_text(json.dumps(summary,indent=2)+'\n')
print(json.dumps({k:summary[k] for k in ['export','evidence','zip']},indent=2))
for k in ['g2_profile_report','g2_flame_graph','g2_flame_preview','g2_speedscope','g2_time_layers','g2_hot_instructions','g2_stack_audit']:print(k,index[k]['file'])
