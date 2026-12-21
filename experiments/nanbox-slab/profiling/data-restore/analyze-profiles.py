#!/usr/bin/env python3
"""Read completed perf captures; never build, test, or record a workload.

Inputs: comparison/{before,bitset}-{cpu-time,ibs-op,ibs-fetch}.{data,out},
plus frozen {before,bitset}/{step-slab,Slab.hs} snapshots.
Reuse the existing repository parsers/symbolizer/renderer. Output must be new.
"""
from bisect import bisect_right
from collections import Counter
from pathlib import Path
import argparse
import csv
import hashlib
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys

ARM_SNAPSHOTS = {'original': 'original', 'packed-table-rescan': 'packed-table-rescan', 'strict-rescan': 'strict-rescan', 'strict-table': 'strict-table', 'strict-arithmetic': 'strict-arithmetic', 'strict-unboxed': 'strict-unboxed', 'packed-arithmetic': 'packed-arithmetic'}
WALK_LOCALS = {"scalar", "value", "record", "named", "namedBody", "arguments",
               "endGroup", "separator", "after", "keyword", "exchange", "headers",
               "sections", "assignments"}


def digest(path):
    with Path(path).open("rb") as stream:
        return hashlib.file_digest(stream, "sha3_256").hexdigest()


def load_module(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def save_json(path, value):
    with path.open("x") as stream:
        json.dump(value, stream, indent=2)
        stream.write("\n")


def source_definitions(source):
    lines = source.splitlines()
    starts = []
    for number, line in enumerate(lines, 1):
        match = re.match(r"^([a-z][A-Za-z0-9_]*(?:\s*,\s*[a-z][A-Za-z0-9_]*)*)\s*::", line)
        if match:
            starts.append((number, match[1].replace(",", " /")))
    walk = next(n for n, name in starts if name == "walk")
    stop = next(n for n, _ in starts if n > walk)
    for number in range(walk, stop):
        match = re.match(r"^    ([a-z][A-Za-z0-9_]*)\s+", lines[number - 1])
        if match and match[1] in WALK_LOCALS:
            starts.append((number, "walk." + match[1]))
    starts.sort()
    assert len({n for n, _ in starts}) == len(starts)
    numbers = [n for n, _ in starts]

    def operation(location):
        match = re.search(r"/Stepladder/Syntax/Slab\.hs:(\d+)", location)
        if not match:
            return None
        number = int(match[1])
        index = bisect_right(numbers, number) - 1
        # A data/derived-instance declaration is not the last function in file.
        suffix = starts[index][1] if index >= 0 else "declaration@" + str(number)
        return "Stepladder.Syntax.Slab." + suffix

    return starts, operation


def analyze_arm(arm, work, capture, output, helpers, perf):
    time, layers, ibs, stack = helpers
    snapshot = work / ARM_SNAPSHOTS[arm]
    binary, source = snapshot / "step-slab", snapshot / "Slab.hs"
    before_hash = digest(binary)
    prefixes = {mode: capture / (arm + "-" + mode)
                for mode in ("cpu-time", "ibs-op", "ibs-fetch")}
    for prefix in prefixes.values():
        assert not prefix.with_suffix(".control").exists(), "Recording still active"
        assert prefix.with_suffix(".report").is_file(), "Recording/report incomplete"
        assert prefix.with_suffix(".data").is_file()
        assert prefix.with_suffix(".out").is_file()
    directory = output / arm
    directory.mkdir()
    shutil.copyfile(source, directory / "Slab-profiled.hs")
    definitions, source_operation = source_definitions(source.read_text())
    overrides = []
    if before_hash == "c5b021e426c9176980911295a9400db1566892efd65720ad2236b36f03ab90d8":
        overrides.append(dict(start=0x41b8b8, stop=0x41bb30,
            operation="Stepladder.Syntax.Slab.logical.control_scan [Cmm+assembly]",
            evidence="True renderRecord ELF [0x41b860,0x41b8b4). Subsequent helper scans bytes<32 or==127; frozen Cmm $w$j_rV1N is called by $wlogical_rV1O and carries source ticks130/56. DWARF incorrectly inherits writer line583 through0x41bb30.",
            cmm_path=str(snapshot / "Slab.dump-cmm"), cmm_sha3_256=digest(snapshot / "Slab.dump-cmm")))

    def operation_at(ip, location):
        for item in overrides:
            if item["start"] <= ip < item["stop"]:
                return item["operation"]
        return source_operation(location)

    save_json(directory / "source-definition-map.json", definitions)
    prefix = prefixes["cpu-time"]
    script = directory / "cpu.ns.script"
    with script.open("x") as stdout, (directory / "perf-script.err").open("x") as stderr:
        subprocess.run([perf, "script", "--ns", "-F",
            "comm,pid,tid,cpu,time,period,event,ip,sym,dso", "-i",
            str(prefix.with_suffix(".data"))], stdout=stdout, stderr=stderr, check=True)
    phase = dict(line.split("=", 1) for line in prefix.with_suffix(".out").read_text().splitlines() if "=" in line)
    assert phase["entities"] == "3645173"
    all_rows = time.read_samples(script)
    records = time.record_types(prefix.with_suffix(".data"))
    assert records[9] == len(all_rows)
    assert {row["cpu"] for row in all_rows} == {2}
    rows = [row for row in all_rows if int(phase["load_start_ns"]) <= row["ns"] <= int(phase["load_stop_ns"])]
    assert rows
    resolved = time.resolve(binary, rows)

    def label(ip, symbol, dso):
        info = resolved.get(ip, {})
        return operation_at(ip, info.get("source", "")) or time.display(info.get("function", symbol))

    def module(ip, symbol, dso):
        info = resolved.get(ip, {})
        location = info.get("source", "")
        match = re.search(r"/(Stepladder/[^:]+)\.hs:", location)
        if match:
            return match[1].replace("/", ".")
        if "/StructuralIndex.hs:" in location or "_StructuralIndex_" in symbol:
            return "StructuralIndex"
        name = time.display(info.get("function", symbol))
        match = re.search(r"(?:^|_)((?:[A-Z][A-Za-z0-9]*\.)+[A-Z][A-Za-z0-9]*)_", name)
        return match[1] if match else "Native/unclassified in " + Path(dso).name

    operations, modules, depths, copy_callers, kernel_callers, kernel_leaves = [Counter() for _ in range(6)]
    frames, frame_ids, stacks, weights = [], {}, [], []
    unresolved = 0
    for row in rows:
        ip, symbol, dso = row["frames"][0]
        weight = row["weight"]
        name = label(ip, symbol, dso)
        operations[name] += weight
        modules[module(ip, symbol, dso)] += weight
        depths[len(row["frames"])] += 1
        unresolved += name.startswith(("??", "[unknown]"))
        if "memmove" in symbol or "memcpy" in symbol:
            caller = row["frames"][1] if len(row["frames"]) > 1 else (0, "unresolved", "unknown")
            copy_callers[(hex(caller[0]), resolved.get(caller[0], {}).get("source", caller[1]))] += weight
        if dso == "[kernel.kallsyms]":
            kernel_leaves[symbol] += weight
            callers = [frame for frame in row["frames"] if frame[0] in resolved]
            caller = callers[0] if callers else (0, "unresolved", "unknown")
            kernel_callers[(hex(caller[0]), resolved.get(caller[0], {}).get("source", caller[1]))] += weight
        chain = []
        for address, symbol, dso in reversed(row["frames"]):
            name = label(address, symbol, dso)
            if name not in frame_ids:
                frame_ids[name] = len(frames)
                frames.append(name)
            chain.append(frame_ids[name])
        stacks.append(chain)
        weights.append(weight)
    total = sum(weights)
    assert total == sum(operations.values()) == sum(modules.values())
    time.svg_flame(directory / "source-flame.svg", arm + " — source-attributed observed native stacks", stacks, weights, frames)
    save_json(directory / "source-time.speedscope.json", {
        "$schema": "https://www.speedscope.app/file-format-schema.json",
        "name": arm + " — source-attributed observed native stacks", "activeProfileIndex": 0,
        "shared": {"frames": [{"name": name} for name in frames]},
        "profiles": [{"type": "sampled", "name": arm, "unit": "nanoseconds", "startValue": 0,
                      "endValue": total, "samples": stacks, "weights": weights}]})
    stack_audit = stack.inspect(prefix.with_suffix(".data"), binary)
    stack_audit.pop("samples")
    audits, precise = {}, {}
    for mode in ("ibs-op", "ibs-fetch"):
        data = prefixes[mode].with_suffix(".data")
        audit = ibs.inspect(data)
        save_json(directory / (mode + ".audit.json"), audit)
        symbolized = layers.symbolize(binary, data, audit)
        # Preserve every exact accepted address/source, but exclude duplicated huge frames.
        save_json(directory / (mode + ".symbols.json"), symbolized)
        precise[mode] = symbolized
        audits[mode] = {key: value for key, value in audit.items()
                       if key not in ("accepted_ip_counts", "top_ips", "op_counter_low7")}
        audits[mode]["observed_low7_counter_values"] = len(audit["op_counter_low7"])
    hot = []
    for row in [x for x in precise["ibs-op"]["addresses"] if x["resolution"] != "perf DSO/kernel"][:40]:
        ip = int(row["ip"], 16)
        text = subprocess.check_output(["objdump", "-D", "-j", ".text", "--no-show-raw-insn",
            "--start-address=" + hex(ip), "--stop-address=" + hex(ip + 16), str(binary)], text=True)
        instructions = [match[2] for line in text.splitlines()
                        if (match := re.fullmatch(r"\s*([0-9a-f]+):\s+(.+)", line)) and int(match[1], 16) == ip]
        assert len(instructions) == 1 and "(bad)" not in instructions[0]
        hot.append(dict(row, instruction=instructions[0], source_operation=operation_at(ip, row["source"])))
    save_json(directory / "precise-hot-instructions.json", hot)
    def table(counter, column):
        return [{column: name, "cpu_seconds": weight / 1e9, "percent": 100 * weight / total}
                for name, weight in counter.most_common()]
    operation_table, module_table = table(operations, "operation"), table(modules, "module")
    for filename, column, data in [("source-operation-times.csv", "operation", operation_table),
                                   ("module-times.csv", "module", module_table)]:
        with (directory / filename).open("x", newline="") as stream:
            writer = csv.writer(stream)
            writer.writerow([column, "sampled_cpu_seconds", "percent"])
            writer.writerows((row[column], row["cpu_seconds"], row["percent"]) for row in data)
    result = dict(author="Carter Schonwald", arm=arm, binary=str(binary), binary_sha3_256=before_hash,
        source_sha3_256=digest(source), phase=phase, cpu_samples=len(rows), outside_phase=len(all_rows)-len(rows),
        sampled_cpu_seconds=total/1e9, depth_histogram=dict(sorted(depths.items())), unresolved_leaf_samples=unresolved,
        record_types=dict(records), modules=module_table, source_operations=operation_table,
        copy_callers=[dict(recorded_caller_ip=ip, source=location, cpu_seconds=weight/1e9)
                      for (ip, location), weight in copy_callers.most_common()],
        kernel_callers=[dict(recorded_caller_ip=ip, source=location, cpu_seconds=weight/1e9)
                        for (ip, location), weight in kernel_callers.most_common()],
        kernel_leaf=table(kernel_leaves, "function"), audits=audits, stack=stack_audit,
        hot_instructions=hot, attribution_overrides=overrides,
        label_method="Actual IP -> bounded ELF + DWARF. Slab operation labels use snapshot source-definition ranges, not misleading enclosing Enum/renderRecord names. Declaration lines before first function remain explicit. Native observed callchains only; no logical inclusive Haskell-time claim.",
        caller_ip_note="Perf adjusts native caller PCs to return-address minus1; do not call them exact return addresses.")
    assert before_hash == digest(binary), "Binary changed during analysis"
    save_json(directory / "concise-profile.json", result)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--work", type=Path, default=Path(__file__).resolve().parent)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--arm", action="append", choices=list(ARM_SNAPSHOTS))
    args = parser.parse_args()
    work = args.work.resolve()
    capture, output = work / "comparison", args.output or work / "render"
    base = work.parent / "experiments/mixed-layout/direct"
    paths = [base / name for name in ("time-profile.py", "profile-layers.py", "check-ibs.py", "check-stack-capture.py")]
    helpers = [load_module("profile_helper_" + str(i), path) for i, path in enumerate(paths)]
    perf = os.environ.setdefault("PERF", str(work.parent.parent / "usr/bin/perf"))
    os.environ.setdefault("LD_LIBRARY_PATH", str(work.parent.parent / "usr/lib64"))
    output.mkdir()  # Refuse clobber/resume; failed runs remain evidence.
    save_json(output / "analysis-manifest.json", dict(author="Carter Schonwald", argv=sys.argv,
        working_directory=str(Path.cwd()), script_sha3_256=digest(__file__),
        helper_sha3_256={str(path): digest(path) for path in paths}, perf=perf, perf_sha3_256=digest(perf),
        perf_version=subprocess.check_output([perf, "--version"], text=True).strip(),
        no_builds_tests_or_recordings=True))
    results = [analyze_arm(arm, work, capture, output, helpers, perf)
               for arm in (args.arm or list(ARM_SNAPSHOTS))]
    save_json(output / "profiles.json", results)
    report = ["# DATA restoration: observed native CPU profiles", "", "Author: Carter Schonwald", "",
        "CPU seconds below are recorded-period-weighted sampled leaf time. The separate randomized stat runs supply workload timings.",
        "Source labels use each frozen Slab.hs snapshot; raw enclosing Enum/renderRecord labels are not treated as actual hot function identities.",
        "No builds, tests, or recordings were run by this analysis script.", ""]
    for result in results:
        report.extend(["## " + result["arm"], "", "|Source operation|Sampled CPU seconds|", "|---|---:|"])
        report.extend("|`{operation}`|{cpu_seconds:.6f}|".format(**row)
                      for row in result["source_operations"][:20])
        top = sum(row["cpu_seconds"] for row in result["source_operations"][:20])
        wall = (int(result["phase"]["load_stop_ns"]) - int(result["phase"]["load_start_ns"])) / 1e9
        report.extend([
            "|Other source operations|{:.6f}|".format(result["sampled_cpu_seconds"] - top),
            "|**Sampled CPU total**|**{:.6f}**|".format(result["sampled_cpu_seconds"]),
            "|Same-capture wall time|{:.6f}|".format(wall),
            "|Wall minus sampled CPU periods|{:.6f}|".format(wall-result["sampled_cpu_seconds"])])
        report.extend(["", "{} CPU samples; {} one-frame stacks; {} unresolved leaves; {}/{} Haskell STG addresses captured.".format(
            result["cpu_samples"], result["depth_histogram"].get(1, 0), result["unresolved_leaf_samples"],
            result["stack"]["haskell_bp_word_captured"], result["stack"]["haskell_samples"]), ""])
    report.extend(["Configuration: [perf record](https://man7.org/linux/man-pages/man1/perf-record.1.html), [GHC 9.14.2 debug info](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html).",
                   "Full compact counters/configuration/audits are in each arm's concise-profile.json; exact Op instructions in precise-hot-instructions.json."])
    (output / "CURRENT-PROFILE.md").write_text("\n".join(report) + "\n")
    print(output)


if __name__ == "__main__":
    main()
