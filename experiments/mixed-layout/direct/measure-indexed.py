"""Full Voron semantic-loader comparison, using the existing gated perf runner.

Supply frozen build logs with actual GHC command/response-file arguments, not
just Cabal's 'Build profile' line. --prepare-only checks evidence and freezes
inputs; --resume continues only completed, hash-checked steps. Partial steps are
preserved and never silently repeated. No compiler or perf process is started
by --prepare-only (binary RTS metadata and readelf inspection still run).
"""
from pathlib import Path
from datetime import datetime
from zoneinfo import ZoneInfo
import argparse
import fcntl
import hashlib
import json
import os
import platform
import random
import re
import secrets
import shlex
import shutil
import statistics
import subprocess
import sys
import time

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
INPUT = Path("/home/carter/Downloads/stepladder-monsters/Voron_2.4r2_Assembly.step")
INPUT_BYTES = 241522213
INPUT_HASH = "ac7c5547b6d7c3a2a5a1171c1513768360d21d7899cb100c1949b0050cefedf3"
CANONICAL_HASH = "ce8b87af6574a09de208a9fa7765ccb5a3ca6fdb60b8178837609e5fd5eca031"
ENTITIES = 3645173
CPU = 2
RTS = ["+RTS", "-T", "-s"]
STAT_EVENTS = ["cycles:u", "instructions:u", "branches:u", "branch-misses:u",
               "minor-faults", "major-faults", "task-clock", "context-switches", "cpu-migrations"]
CACHE_EVENTS = ["L1-dcache-loads:u", "L1-dcache-load-misses:u", "cache-references:u", "cache-misses:u"]
DOCS = {
    "gating_and_grouped_counters": "https://man7.org/linux/man-pages/man1/perf-stat.1.html",
    "period_frequency_and_dwarf_stack_dump": "https://man7.org/linux/man-pages/man1/perf-record.1.html",
    "ghc_debug_levels": "https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html",
    "ibs_driver_randomization_and_period_granularity": "https://github.com/torvalds/linux/blob/master/arch/x86/events/amd/ibs.c",
    "amd_generic_cache_counter_mapping": "https://github.com/torvalds/linux/blob/master/arch/x86/events/amd/core.c",
    "python_rng": "https://docs.python.org/3/library/random.html",
    "system_random_seed": "https://docs.python.org/3/library/secrets.html",
}
PROFILE_CONFIG = {
    "ibs-op": {"event": "ibs_op/cnt_ctl=1/", "period": 4194304,
               "randomization": "IBS Op hardware counter randomization; not a prime-period substitution",
               "meaning": "dispatched-operation samples, not procedure CPU seconds"},
    "ibs-fetch": {"event": "ibs_fetch/rand_en=1/", "period": 262144,
                  "randomization": "IBS Fetch rand_en=1 (config bit 57; captured from host sysfs)",
                  "meaning": "instruction-fetch samples, not retired-instruction counts or procedure CPU seconds"},
    "cpu-time": {"event": "cpu-clock", "frequency_hz": 997, "call_graph": "dwarf,32768",
                 "randomization": "frequency-mode clock sampling; NOT randomized IBS sampling",
                 "meaning": "self CPU-time samples; actual captured stacks must be inspected before claiming Haskell inclusive stacks"},
}


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def digest(path):
    with Path(path).open("rb") as handle:
        return hashlib.file_digest(handle, "sha3_256").hexdigest()


def write_json(path, value):
    """Append a new record, or replace our mutable index with an atomic draft."""
    data = json.dumps(value, indent=2, sort_keys=True) + "\n"
    draft = path.with_name(path.name + "---draft-v2")
    require(not draft.exists(), "unresolved draft: " + str(draft))
    with draft.open("x") as handle:
        handle.write(data)
        handle.flush()
        os.fsync(handle.fileno())
    os.replace(draft, path)


def output(command, env=None):
    return subprocess.check_output([str(x) for x in command], text=True, env=env).strip()


def pairs(values, allow_many=False):
    result = {}
    for value in values:
        name, path = value.split("=", 1)
        require(re.fullmatch(r"[a-z][a-z0-9_-]*", name), "invalid arm name: " + name)
        resolved = Path(path).resolve(strict=True)
        if allow_many:
            result.setdefault(name, []).append(resolved)
        else:
            require(name not in result, "duplicate arm: " + name)
            result[name] = resolved
    return result


def balanced_orders(names, seed):
    rng = random.Random(seed)
    base = list(names)
    rng.shuffle(base)
    orders = []
    for sequence in [base, list(reversed(base))]:
        shifts = list(range(len(sequence)))
        rng.shuffle(shifts)
        orders.extend(sequence[i:] + sequence[:i] for i in shifts)
    # Each arm occupies each within-block position exactly twice.
    for name in names:
        require(all(sum(order[position] == name for order in orders) == 2
                    for position in range(len(names))), "unbalanced experiment")
    return orders


def compiler_evidence(binary, logs):
    builddir = next((p for p in binary.parents if (p / "cache/plan.json").is_file()), None)
    require(builddir is not None, "binary has no enclosing Cabal plan: " + str(binary))
    plan = json.loads((builddir / "cache/plan.json").read_text())
    executable = [item for item in plan["install-plan"] if item.get("bin-file") == str(binary)]
    require(len(executable) == 1, "binary is not uniquely named by Cabal plan")
    component = executable[0]["component-name"]
    required = {component, "lib:ap214-native-core"}
    if component == "exe:ap214-indexed":
        required.add("lib:ap214-pda-core")
    evidence = {}
    responses = []
    for log in logs:
        commands = []
        if log.suffix == ".json":
            captured = json.loads(log.read_text())
            response = log.parent / captured["response_archive"]
            require(digest(response) == captured["response_sha3_256"], "captured GHC response file changed")
            responses.append({"path": str(response), "sha3_256": digest(response)})
            commands.append((None, shlex.split(response.read_text()), Path(captured["process_cwd"])))
        for number, line in enumerate([] if log.suffix == ".json" else log.read_text(errors="strict").splitlines(), 1):
            if line.startswith("GHC response file arguments:"):
                tokens = shlex.split(line.split(":", 1)[1])
            elif " --make " in line and "ghc" in line.split(" --make ", 1)[0]:
                tokens = shlex.split(line)
            else:
                continue
            commands.append((number, tokens, builddir.parent))
        for number, tokens, cwd in commands:
            if "-outputdir" not in tokens:
                continue
            directory = Path(tokens[tokens.index("-outputdir") + 1])
            if not directory.is_absolute():
                directory = cwd / directory
            for name in required:
                kind, short = name.split(":", 1)
                marker = ("x" if kind == "exe" else "l") + "/" + short + "/"
                if not directory.is_relative_to(builddir) or marker not in directory.as_posix() + "/":
                    continue
                optimizations = [x for x in tokens if re.fullmatch(r"-O[012]?", x)]
                debug = [x for x in tokens if re.fullmatch(r"-g[0123]?", x)]
                require(optimizations and optimizations[-1] == "-O2", name + ": effective optimization is not -O2")
                require(debug and debug[-1] in {"-g", "-g2"}, name + ": effective debugging is not -g2")
                require("-prof" not in tokens and "-ticky" not in tokens, name + ": instrumented compiler command")
                evidence[name] = {"log": str(log), "line": number, "arguments": tokens}
    require(required <= evidence.keys(), "missing actual -O2 -g2 compiler-command evidence for " + str(required - evidence.keys()))
    return {"plan": str(builddir / "cache/plan.json"), "plan_sha3_256": digest(builddir / "cache/plan.json"),
            "compiler_id": plan["compiler-id"], "component": component, "flags": executable[0]["flags"],
            "commands": evidence, "responses": responses,
            "logs": [{"path": str(p), "sha3_256": digest(p)} for p in logs]}


def binary_evidence(binary, logs, env):
    info = output([binary, "+RTS", "--info"], env)
    require('("RTS way", "rts_v")' in info, "expected non-profiled, non-threaded RTS: " + str(binary))
    sections = output(["readelf", "-SW", binary], env)
    require(all(section in sections for section in [".debug_info", ".debug_line", ".debug_frame"]),
            "missing DWARF sections: " + str(binary))
    # ELF section presence alone does not prove the debug level or optimization.
    return {"path": str(binary), "sha3_256": digest(binary), "bytes": binary.stat().st_size,
            "rts_info": info, "elf_sections": sections,
            "build": compiler_evidence(binary, logs)}


def read_result(path, full=False):
    result = {}
    for line in path.read_text().splitlines():
        if "=" not in line:
            continue
        key, value = line.split("=", 1)
        if key.startswith(("load_", "save_")):
            require(key not in result, "duplicate result key " + key)
            result[key] = float(value) if key.endswith("_seconds") else int(value)
        elif key in {"entities", "verification", "strategy", "measurement"}:
            result[key] = int(value) if key == "entities" else value
    require(result.get("entities") == ENTITIES, "wrong entity count in " + str(path))
    for phase in (["load", "save"] if full else ["load"]):
        require(result.get(phase + "_seconds", 0) > 0, "missing positive phase duration")
        require(result[phase + "_stop_ns"] > result[phase + "_start_ns"], "invalid monotonic phase bounds")
    if full:
        require(result.get("verification") == "canonical-reread-write-equal", "canonical reread/write did not finish")
    else:
        require(result.get("measurement") == "full-typed-load-only; no save or verification reload", "not the full semantic load-only driver")
    return result


def read_counters(path, mode):
    rows = [line.split(";") for line in path.read_text().splitlines() if ";" in line and not line.startswith("#")]
    expected = STAT_EVENTS if mode == "stat" else CACHE_EVENTS
    require([row[2] for row in rows] == expected, "unexpected perf events in " + str(path))
    require(all(float(row[4]) == 100 for row in rows), "multiplexed or unscheduled counters: " + str(path))
    require(len({row[3] for row in rows[:4]}) == 1, "hardware group ran over different intervals")
    counters = {row[2]: float(row[0]) for row in rows}
    if mode == "stat":
        require(counters["cpu-migrations"] == 0, "pinned loader migrated")
    return {"counters": counters, "counter_running_ns": int(rows[0][3]),
            "event_running_percent": {row[2]: float(row[4]) for row in rows}}


def process(pid):
    try:
        text = Path("/proc", str(pid), "stat").read_text()
        name, rest = text[text.index("(") + 1:].rsplit(")", 1)
        values = rest.split()
        return {"name": name, "state": values[0], "ticks": int(values[11]) + int(values[12]), "start": int(values[19])}
    except (FileNotFoundError, ProcessLookupError):
        return None


def quiescent():
    observed = {}
    for entry in Path("/proc").iterdir():
        if entry.name.isdigit():
            state = process(int(entry.name))
            if state and state["name"].startswith(("ghc", "cabal", "perf", "ap214-", "step-structure")):
                observed[int(entry.name)] = state
    time.sleep(0.25)
    busy = []
    for pid, before in observed.items():
        after = process(pid)
        if after and after["start"] == before["start"] and (
                after["state"] == "R" or after["ticks"] > before["ticks"]):
            busy.append((pid, after["name"]))
    require(not busy, "active build/profiler/loader processes; no measurement started: " + str(busy))


def snapshot(path, directory, label, stamp, executable=False):
    hash_ = digest(path)
    suffix = path.suffix if not executable else ""
    name = label + "_v1_" + stamp + "NYC_" + hash_[:12] + suffix
    target = directory / name
    require(not target.exists(), "snapshot already exists: " + str(target))
    shutil.copyfile(path, target)
    target.chmod(0o555 if executable else 0o444)
    require(digest(target) == hash_, "snapshot changed while being copied")
    return {"file": str(target.relative_to(directory.parent)), "sha3_256": hash_}


def run_step(directory, key, command, env, validate, extra_files=()):
    receipt = directory / (key + ".json")
    if receipt.exists():
        record = json.loads(receipt.read_text())
        require(record["command"] == [str(x) for x in command], "resume command changed: " + key)
        if record["status"] != "complete":
            state = process(record.get("pid", -1))
            live = state and state["start"] == record.get("process_start")
            raise RuntimeError(key + (" is still live; wait for that process" if live else
                " has partial/failed outputs; preserved without rerun, use a fresh experiment directory"))
        require(all(digest(directory / name) == hash_ for name, hash_ in record["outputs"].items()),
                "completed output was altered: " + key)
        return record["result"]
    expected = [directory / (key + suffix) for suffix in [".out", ".err"]] + list(extra_files)
    require(not any(p.exists() for p in expected), "unowned partial output for " + key)
    quiescent()
    log = directory / (key + ".out")
    errors = directory / (key + ".err")
    record = {"status": "starting", "command": [str(x) for x in command], "started_utc": datetime.now(ZoneInfo("UTC")).isoformat()}
    write_json(receipt, record)
    # perf-phase.sh opens its own .out/.err files; preflight commands do not.
    phase = Path(str(command[0])).name.startswith("perf_phase_")
    handles = []
    try:
        if phase:
            child = subprocess.Popen(command, cwd=directory, env=env)
        else:
            handles = [log.open("x"), errors.open("x")]
            child = subprocess.Popen(command, cwd=directory, env=env, stdout=handles[0], stderr=handles[1])
        state = process(child.pid)
        record.update(status="running", pid=child.pid, process_start=state["start"] if state else None)
        write_json(receipt, record)
        code = child.wait()
        require(code == 0, key + " exited " + str(code) + "; see preserved output")
        result = validate()
        files = expected
        if phase:
            files = sorted(directory.glob(key + ".*"))
            files = [p for p in files if p.is_file() and p != receipt]
        record.update(status="complete", result=result,
                      outputs={p.name: digest(p) for p in files})
        write_json(receipt, record)
        return result
    except BaseException as error:
        # Do not kill or restart a child on observation interruption.
        record.update(status="interrupted" if isinstance(error, (KeyboardInterrupt, SystemExit)) else "failed",
                      error=str(error))
        write_json(receipt, record)
        raise
    finally:
        for handle in handles:
            handle.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--input", type=Path, default=INPUT)
    parser.add_argument("--arm", action="append", required=True, help="NAME=BINARY; include original, empty, mapped and indexed")
    parser.add_argument("--build-log", action="append", required=True, help="NAME=LOG or captured GHC-process JSON; repeat for component commands spread across records")
    parser.add_argument("--seed", type=int)
    parser.add_argument("--profiles", nargs="*", choices=sorted(PROFILE_CONFIG), default=[])
    parser.add_argument("--resume", action="store_true")
    parser.add_argument("--prepare-only", action="store_true")
    args = parser.parse_args()
    require(not os.getenv("GHCRTS"), "ambient GHCRTS would change the experiment")
    require(not os.getenv("LD_PRELOAD"), "ambient LD_PRELOAD would change the experiment")
    require(not os.getenv("SL_PERF_CTL") and not os.getenv("SL_PERF_ACK"), "inherited perf gate would deadlock preflight")
    arms = pairs(args.arm)
    logs = pairs(args.build_log, True)
    require({"original", "empty", "mapped", "indexed"} <= arms.keys(), "missing required full-loader controls")
    require(arms.keys() == logs.keys(), "every arm needs compiler-command evidence")
    source = args.input.resolve(strict=True)
    require(source.stat().st_size == INPUT_BYTES and digest(source) == INPUT_HASH, "not the specified full Voron input")
    directory = args.directory.resolve()
    if args.resume:
        require((directory / "manifest.json").is_file(), "resume needs an existing manifest")
    else:
        directory.mkdir()
    lock = (directory / "runner.lock").open("a")
    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    env = dict(os.environ, LC_ALL="C", PERF=str((ROOT.parent / "usr/bin/perf").resolve(strict=True)),
               LD_LIBRARY_PATH=str((ROOT.parent / "usr/lib64").resolve(strict=True)), SL_CPU=str(CPU))
    profile_modes = sorted(set(args.profiles))
    manifest_path = directory / "manifest.json"
    if args.resume:
        manifest = json.loads(manifest_path.read_text())
        require(manifest["input"] == str(source) and manifest["profiles"] == profile_modes, "resume input/profile config changed")
        require(set(manifest["binaries"]) == set(arms), "resume arms changed")
        require(args.seed is None or args.seed == manifest["seed"], "resume seed changed")
        for name, binary in arms.items():
            require(digest(binary) == manifest["binaries"][name]["sha3_256"], "resume source binary changed: " + name)
        require(manifest["kernel"] == platform.release(), "resume kernel changed")
        require(manifest["perf_sha3_256"] == digest(env["PERF"]), "resume perf binary changed")
    else:
        (directory / "sources").mkdir()
        (directory / "binaries").mkdir()
        stamp = datetime.now(ZoneInfo("America/New_York")).strftime("%Y%m%dT%H%M%S")
        seed = secrets.randbits(128) if args.seed is None else args.seed
        require(0 <= seed < 2**128, "seed must be an unsigned 128-bit integer")
        binaries = {name: binary_evidence(binary, logs[name], env) for name, binary in arms.items()}
        for name, binary in arms.items():
            binaries[name]["snapshot"] = snapshot(binary, directory / "binaries", "loader_" + name, stamp, True)
        sources = [snapshot(Path(__file__), directory / "sources", "measure_indexed", stamp),
                   snapshot(HERE / "perf-phase.sh", directory / "sources", "perf_phase", stamp, True)]
        for name, paths in logs.items():
            sources += [snapshot(path, directory / "sources", "build_" + name + "_" + str(i), stamp)
                        for i, path in enumerate(paths)]
            sources += [snapshot(Path(item["path"]), directory / "sources", "response_" + name + "_" + str(i), stamp)
                        for i, item in enumerate(binaries[name]["build"]["responses"])]
        sysfs = {}
        for pmu in ["ibs_op", "ibs_fetch"]:
            for path in sorted(Path("/sys/bus/event_source/devices", pmu, "format").glob("*")):
                sysfs[str(path)] = path.read_text().strip()
        if profile_modes:
            require(sysfs.get("/sys/bus/event_source/devices/ibs_fetch/format/rand_en") == "config:57", "missing IBS Fetch randomization field")
            require(sysfs.get("/sys/bus/event_source/devices/ibs_op/format/cnt_ctl") == "config:19", "missing IBS Op count selector")
        manifest = {
            "author": "Carter Schonwald", "input": str(source), "input_bytes": INPUT_BYTES,
            "input_sha3_256": INPUT_HASH, "canonical_sha3_256": CANONICAL_HASH, "entities": ENTITIES,
            "cpu": CPU, "seed": seed, "orders": balanced_orders(sorted(arms), seed),
            "randomization": "Python random.Random (MT19937), OS-sampled secrets.randbits(128) seed unless replayed; shuffled rotations and reversed rotations; every arm in every position twice",
            "binaries": binaries, "sources": sources, "profiles": profile_modes,
            "profile_config": {name: PROFILE_CONFIG[name] for name in profile_modes}, "rts": RTS,
            "phase": "full semantic load: input acquisition, structural scan, typed construction, pooled materialization, final native model/map; not save or verification reload",
            "preflight": "each arm saves full Voron, canonically rereads/rewrites, checks exact canonical SHA3 and entity count; not timed comparison",
            "cache_state": "warm file page cache after hashing and full save/reread preflights; fresh process per run; mmap arms create a fresh mapping, no prefault",
            "gating": "perf starts disabled (-D -1); loader enables/disables over ACK FIFO; loader alone pinned with inner taskset; grouped hardware counters checked 100% running",
            "counter_modes": {"stat": STAT_EVENTS, "cache-stat": CACHE_EVENTS},
            "cache_note": "generic AMD cache-references/cache-misses are not labelled L3 or DRAM bandwidth; inspect the recorded CPU and kernel mapping",
            "stack_note": "DWARF output is the captured native callchain, not proof of a complete GHC STG/heap-stack walk; inspect samples before inclusive attribution",
            "docs": DOCS,
            "docs_scope": "GHC 9.14.2 URL was fetched and verified. AMD master links are inspected upstream explanations, not exact-source provenance for the running kernel; host kernel version and actual PMU sysfs encodings are recorded separately.",
            "python": sys.version, "kernel": platform.release(),
            "perf": output([env["PERF"], "version"], env), "perf_path": env["PERF"], "perf_sha3_256": digest(env["PERF"]),
            "ld_library_path": env["LD_LIBRARY_PATH"], "lscpu": output(["lscpu"], env), "pmu_formats": sysfs,
            "cpu_governor": Path("/sys/devices/system/cpu/cpu2/cpufreq/scaling_governor").read_text().strip(),
            "cpu_siblings": Path("/sys/devices/system/cpu/cpu2/topology/thread_siblings_list").read_text().strip(),
            "sysctl": {name: Path("/proc/sys/kernel", name).read_text().strip() for name in
                       ["perf_event_paranoid", "perf_event_max_sample_rate", "perf_event_mlock_kb", "kptr_restrict"]},
        }
        write_json(manifest_path, manifest)
    for entry in manifest["sources"] + [item["snapshot"] for item in manifest["binaries"].values()]:
        require(digest(directory / entry["file"]) == entry["sha3_256"], "frozen experiment input changed")
    runner = next(item for item in manifest["sources"] if Path(item["file"]).name.startswith("measure_indexed_"))
    require(digest(Path(__file__)) == runner["sha3_256"], "runner source changed; do not mix experiment revisions")
    if args.prepare_only:
        print("Prepared immutable evidence and binaries; no loader workload run. Resume with identical arguments plus --resume.")
        return
    frozen = {name: directory / item["snapshot"]["file"] for name, item in manifest["binaries"].items()}
    phase = next(directory / item["file"] for item in manifest["sources"] if Path(item["file"]).name.startswith("perf_phase_"))
    print("seed", manifest["seed"], flush=True)
    for name in sorted(frozen):
        key = "preflight-" + name
        saved = directory / (key + ".step")
        def validate_preflight():
            result = read_result(directory / (key + ".out"), full=True)
            require(digest(saved) == CANONICAL_HASH, "canonical bytes differ for " + name)
            return result
        run_step(directory, key, ["taskset", "-c", str(CPU), frozen[name], source, saved, *RTS],
                 env, validate_preflight, [saved])
        print("verified canonical model", name, flush=True)
    rows = []
    for mode in ["stat", "cache-stat"]:
        for block, order in enumerate(manifest["orders"]):
            for name in order:
                key = mode + "-" + str(block) + "-" + name
                result = run_step(directory, key, [phase, mode, key, frozen[name], "--load-only", source, *RTS], env,
                                  lambda: {**read_result(directory / (key + ".out")), **read_counters(directory / (key + ".stat"), mode)})
                rows.append({"mode": mode, "block": block, "arm": name, **result})
                write_json(directory / "runs.json", rows)
                print(mode, block, name, result["load_seconds"], result["load_allocated_bytes"], flush=True)
    medians = {}
    for mode in ["stat", "cache-stat"]:
        medians[mode] = {}
        for name in frozen:
            selected = [row for row in rows if row["mode"] == mode and row["arm"] == name]
            keys = [key for key, value in selected[0].items() if isinstance(value, (int, float)) and key != "block"]
            medians[mode][name] = {key: statistics.median(row[key] for row in selected) for key in keys}
            medians[mode][name]["counters"] = {key: statistics.median(row["counters"][key] for row in selected)
                                                   for key in selected[0]["counters"]}
        base = medians[mode]["original"]["load_seconds"]
        for values in medians[mode].values():
            values["time_relative_to_original"] = values["load_seconds"] / base
    write_json(directory / "medians.json", medians)
    for mode in profile_modes:
        for name in manifest["orders"][0]:
            key = mode + "-" + name
            run_step(directory, key, [phase, mode, key, frozen[name], "--load-only", source, *RTS], env,
                     lambda: read_result(directory / (key + ".out")))
    print("Complete full-loader experiment:", directory / "medians.json", flush=True)


if __name__ == "__main__":
    main()
