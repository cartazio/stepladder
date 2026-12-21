import hashlib, json, os, pathlib, shutil, subprocess, sys, time
repo = pathlib.Path(__file__).resolve().parents[4]
out = repo / "dist-no-normalize-profile-work"
out.mkdir(exist_ok=False)
plan = json.loads((repo / "dist-slab-no-normalize/cache/plan.json").read_text())
entry = next(x for x in plan["install-plan"] if x.get("pkg-name") == "stepladder" and x.get("component-name") == "exe:step-slab")
exe = out / "step-slab"
shutil.copy2(entry["bin-file"], exe)
source = pathlib.Path("/home/carter/Downloads/stepladder-monsters/Voron_2.4r2_Assembly.step")
def fingerprint(p):
    with p.open("rb") as f: h = hashlib.file_digest(f,"sha3_256").hexdigest()
    return {"path":str(p),"bytes":p.stat().st_size,"sha3_256":h}
env = dict(os.environ)
env.pop("GHCRTS",None)
env["PERF"] = str(repo.parent/"usr/bin/perf")
env["LD_LIBRARY_PATH"] = str(repo.parent/"usr/lib64")
env["SL_CPU"] = "2"
record = {"compiler":plan["compiler-id"],"flags":"-O2 -g2; no -prof; no tests", "input":fingerprint(source),"executable":fingerprint(exe),"comparison":"Existing measurements only; no baseline reruns", "timing_repetitions":4,"cpu":2,"RTS":["-T","-s"],"PERF":env["PERF"],"LD_LIBRARY_PATH":env["LD_LIBRARY_PATH"]}
(out/"plan.json").write_text(json.dumps(record,indent=2)+"\n")
shutil.copy2(repo/"experiments/nanbox-slab/Stepladder/Syntax/Slab.hs", out/"Slab.hs")
for mode,prefix in [("stat",f"stat-{i}") for i in range(1,5)] + [(m,m) for m in ("cpu-time","ibs-op","ibs-fetch","cache-stat")]:
    argv = ["bash",str(repo/"experiments/mixed-layout/direct/perf-phase.sh"),mode,prefix,str(exe),"--load-only",str(source),"+RTS","-T","-s"]
    start = time.time_ns()
    p = subprocess.run(argv,cwd=out,env=env)
    with (out/"commands.jsonl").open("a") as f:
        f.write(json.dumps({"argv":argv,"start_ns":start,"stop_ns":time.time_ns(),"exit":p.returncode})+"\n")
    print(prefix, "exit",p.returncode,flush=True)
    if p.returncode: sys.exit(p.returncode)
