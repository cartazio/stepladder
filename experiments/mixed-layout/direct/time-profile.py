"""CPU-clock samples -> symbolized procedures, observed-stack flames and Speedscope.

Weights are perf's cpu-clock nanosecond periods. Unwound native stacks are not
asserted to be complete logical Haskell call chains. No -prof binary is used.
"""
from bisect import bisect_right
from collections import Counter
import colorsys
from decimal import Decimal
from pathlib import Path
import argparse
import hashlib
import html
import importlib.util
import json
import re
import struct
import subprocess


def read_samples(path):
    rows, current = [], None
    for line in path.read_text().splitlines():
        if not line.strip():
            if current is not None:
                assert current["frames"]
                rows.append(current)
                current = None
            continue
        match = re.fullmatch(r".*?\s+(\d+)/(\d+)\s+\[(\d+)\]\s+(\d+\.\d+):\s+(\d+) cpu-clock:\s*", line)
        if match:
            assert current is None
            current = dict(pid=int(match[1]), tid=int(match[2]), cpu=int(match[3]),
                           ns=int(Decimal(match[4]) * 10**9), weight=int(match[5]), frames=[])
        else:
            frame = re.fullmatch(r"\s*([0-9a-f]+)\s+(.*?)\s+\((.*)\)", line)
            assert current is not None and frame, line
            current["frames"].append((int(frame[1], 16), frame[2], frame[3]))
    if current is not None:
        assert current["frames"]
        rows.append(current)
    return rows


def record_types(path):
    counts = Counter()
    with path.open("rb") as f:
        h = f.read(104)
        assert h[:8] == b"PERFILE2"
        offset, size = struct.unpack_from("<QQ", h, 40)
        f.seek(offset)
        while f.tell() < offset + size:
            kind, _, length = struct.unpack("<IHH", f.read(8))
            assert length >= 8
            counts[kind] += 1
            f.seek(length - 8, 1)
        assert f.tell() == offset + size
    assert not any(counts[k] for k in (2, 5, 6, 13)), counts
    return counts


def resolve(exe, rows):
    spec = importlib.util.spec_from_file_location("layers", Path(__file__).with_name("profile-layers.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    ranges = module.executable_ranges(exe)
    ips = sorted({ip for row in rows for ip, _, _ in row["frames"]
                  if any(lo <= ip < hi for lo, hi in ranges)})
    lines = subprocess.check_output(["addr2line", "-f", "-e", exe],
        input="\n".join(map(hex, ips)) + "\n", text=True).splitlines()
    assert len(lines) == 2 * len(ips)
    table = []
    for line in subprocess.check_output(["nm", "-S", "-n", "--defined-only", exe], text=True).splitlines():
        m = re.fullmatch(r"([0-9a-f]+) ([0-9a-f]+) [TtWw] (.+)", line)
        if m and int(m[2], 16):
            table.append((int(m[1], 16), int(m[2], 16), m[3]))
    table.sort()
    starts = [x[0] for x in table]
    found = {}
    for ip, name, source in zip(ips, lines[::2], lines[1::2], strict=True):
        dwarf = name
        i = bisect_right(starts, ip) - 1
        bounded = i >= 0 and ip < table[i][0] + table[i][1]
        if bounded:
            name = table[i][2]
        found[ip] = dict(function=name, dwarf_function=dwarf, source=source,
                         resolution="bounded ELF" if bounded else "DWARF region")
    return found


def display(name):
    # Presentation only; full original names and addresses remain in JSON.
    # C/kernel names are not Z-encoded: e.g. folio_zero_user must stay intact.
    if not (re.search(r"(?:^|_)[A-Z][A-Za-z0-9]*zi", name) or name.startswith("stg_")):
        return name
    if "_Stepladderzi" in name:
        name = "Stepladderzi" + name.split("_Stepladderzi", 1)[1]
    translations = {"zi": ".", "zd": "$", "zu": "_", "zm": "-", "zh": "#",
                    "zs": "/", "ze": "=", "zz": "z", "ZC": ":", "zp": "+"}
    return re.sub(r"z[idzumhsezp]|ZC", lambda m: translations.get(m[0], m[0]), name)


def module_times(rows, resolved):
    """Partition sampled leaf time by module, then machine procedure.

    Source modules take precedence; symbol modules cover libraries without line
    tables. Native/unknown code stays in explicit DSO buckets, not guessed modules.
    Each sample contributes exactly once. Raw attribution and source lines remain.
    """
    totals, procedures, sources = Counter(), {}, {}
    for row in rows:
        ip, symbol, dso = row["frames"][0]
        info = resolved.get(ip, {})
        name = display(info.get("function", symbol))
        source = info.get("source", "")
        match = re.search(r"/(Stepladder/[^:]+)\.hs:", source)
        symbol_module = re.search(r"(?:^|_)((?:[A-Z][A-Za-z0-9]*\.)+[A-Z][A-Za-z0-9]*)_", name)
        if match:
            module = match[1].replace("/", ".")
        elif symbol_module:
            module = symbol_module[1]
        else:
            module = "Native/unresolved in " + Path(dso).name
        weight = row["weight"]
        totals[module] += weight
        procedures.setdefault(module, Counter())[name] += weight
        sources.setdefault((module, name), Counter())[source] += weight
    total = sum(totals.values())
    assert total == sum(row["weight"] for row in rows)
    result = []
    for module, weight in totals.most_common():
        assert sum(procedures[module].values()) == weight
        result.append(dict(module=module, cpu_ns=weight, percent=100*weight/total,
            functions=[dict(name=name, cpu_ns=n, percent_of_module=100*n/weight,
                sources=[dict(source=s, cpu_ns=w) for s,w in sources[(module,name)].most_common()])
                for name,n in procedures[module].most_common()]))
    return result


def svg_flame(path, title, samples, weights, names):
    root = dict(weight=0, children={})
    for stack, weight in zip(samples, weights, strict=True):
        node = root
        node["weight"] += weight
        for frame in stack:
            node = node["children"].setdefault(frame, dict(weight=0, children={}))
            node["weight"] += weight
    total = sum(weights)
    assert total == root["weight"]
    depth = max(map(len, samples))
    width, bar, margin = 1600, 22, 16
    height = 118 + bar * depth
    parts = ['<svg xmlns="http://www.w3.org/2000/svg" width="{}" height="{}" viewBox="0 0 {} {}">'.format(width, height, width, height),
             '<rect width="100%" height="100%" fill="#fafafa"/>',
             '<g font-family="sans-serif"><text x="16" y="28" font-size="21" font-weight="bold">{}</text>'.format(html.escape(title)),
             '<text x="16" y="50" font-size="13">Width = sampled CPU time. Observed DWARF stack segments; not a complete logical Haskell call tree.</text>',
             '<text x="16" y="70" font-size="13">Hover for full names. Bottom = outermost recovered frame; top = sampled instruction. Aggregated, not chronological.</text>']
    def draw(node, left, level):
        assert sum(n["weight"] for n in node["children"].values()) <= node["weight"]
        at = left
        for frame, child in sorted(node["children"].items(), key=lambda p: (-p[1]["weight"], names[p[0]])):
            w = (width - 2*margin) * child["weight"] / total
            if w >= .3:
                name = names[frame]
                hue = int(hashlib.sha3_256(name.encode()).hexdigest()[:4], 16) % 55
                color = '#{:02x}{:02x}{:02x}'.format(*(round(c*255) for c in colorsys.hls_to_rgb(hue/360, .7, .85)))
                y = height - 20 - (level + 1)*bar
                caption = '{} — {:.3f}% / {:.6f} sampled CPU seconds'.format(name, 100*child["weight"]/total, child["weight"]/1e9)
                parts.append('<g><title>{}</title><rect x="{:.3f}" y="{}" width="{:.3f}" height="21" fill="{}" stroke="white" stroke-width=".5"/>'.format(html.escape(caption), at, y, w, color))
                chars = int((w-7)/6.7)
                if chars > 4:
                    label = name.removeprefix("Stepladder.")
                    label = label if len(label) <= chars else label[:chars-1] + "…"
                    parts.append('<text x="{:.3f}" y="{}" font-size="11">{}</text>'.format(at+3, y+15, html.escape(label)))
                parts.append('</g>')
                draw(child, at, level+1)
            at += w
    draw(root, margin, 0)
    parts.append('</g></svg>')
    path.write_text('\n'.join(parts))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("capture_directory", type=Path)
    parser.add_argument("new_directory", type=Path)
    args = parser.parse_args()
    args.new_directory.mkdir()
    manifest = json.loads((args.capture_directory / "manifest.json").read_text())
    frames, frame_ids, profiles, results = [], {}, [], {}
    for run in manifest["runs"]:
        arm = run["arm"]
        exe = Path(run["binary"]["path"])
        with exe.open("rb") as f:
            assert hashlib.file_digest(f,"sha3_256").hexdigest() == run["binary"]["sha3_256"]
        stem = args.capture_directory / arm
        phase = dict(line.split("=",1) for line in stem.with_suffix(".out").read_text().splitlines() if "=" in line)
        rows = read_samples(stem.with_suffix(".ns.script"))
        records = record_types(stem.with_suffix(".data"))
        assert records[9] == len(rows)
        assert {r["cpu"] for r in rows} == {2}
        accepted = [r for r in rows if int(phase["load_start_ns"]) <= r["ns"] <= int(phase["load_stop_ns"])]
        assert accepted and phase["entities"] == "3645173"
        resolved = resolve(exe, accepted)
        self_time, inclusive_time, depths = Counter(), Counter(), Counter()
        stacks, weights, detailed, unresolved = [], [], [], 0
        for row in accepted:
            leaf_first = []
            for ip, sym, dso in row["frames"]:
                name = resolved[ip]["function"] if ip in resolved else sym
                if name in ("??", "[unknown]"):
                    name = '{} {} @ {}'.format(name, hex(ip), Path(dso).name)
                key = (name, Path(dso).name)
                if key not in frame_ids:
                    frame_ids[key] = len(frames)
                    frames.append(dict(name=display(name)))
                leaf_first.append(frame_ids[key])
            w = row["weight"]
            self_time[leaf_first[0]] += w
            for frame in set(leaf_first):
                inclusive_time[frame] += w
            depths[len(leaf_first)] += 1
            unresolved += frames[leaf_first[0]]["name"].startswith(("??", "[unknown]"))
            stacks.append(list(reversed(leaf_first)))
            weights.append(w)
            detailed.append(dict(timestamp_ns=row["ns"],weight_ns=w,stack=stacks[-1],
                                 instruction=hex(row["frames"][0][0])))
        total = sum(weights)
        assert sum(self_time.values()) == total
        build_label = run.get("build_label", "normal -O2 -g1")
        profile = dict(type="sampled", name=arm+" / "+build_label+" / CPU time",unit="nanoseconds",
                       startValue=0,endValue=total,samples=stacks,weights=weights)
        profiles.append(profile)
        result = dict(samples=len(accepted),outside_phase=len(rows)-len(accepted),
            sampled_cpu_seconds=total/1e9,load_seconds=float(phase["load_seconds"]),
            stack_depth_histogram=dict(sorted(depths.items())),unresolved_leaf_samples=unresolved,
            record_types=dict(records),procedures=[dict(name=frames[i]["name"],self_seconds=w/1e9,
                self_percent=100*w/total,inclusive_percent=100*inclusive_time[i]/total)
                for i,w in self_time.most_common()],samples_with_timestamps=detailed,
            addresses={hex(ip):info for ip,info in resolved.items()})
        result["modules"] = module_times(accepted, resolved)
        results[arm] = result
        svg_flame(args.new_directory/(arm+"-flame.svg"), arm+" — "+build_label+" CPU-time flame graph",
                  stacks, weights, [f["name"] for f in frames])
        print(arm, len(accepted), 'samples;', total/1e9, 'sampled CPU seconds;',
              unresolved, 'unresolved leaves; depths', dict(depths), flush=True)
        for p in result["procedures"][:10]: print('  {:.2f}% {}'.format(p['self_percent'],p['name']))
    speedscope = {"$schema":"https://www.speedscope.app/file-format-schema.json",
                  "name":"Full Voron — normal O2 CPU-clock profiles", "activeProfileIndex":0,
                  "shared":{"frames":frames},"profiles":profiles}
    (args.new_directory/"time.speedscope.json").write_text(json.dumps(speedscope)+"\n")
    (args.new_directory/"time-layers.json").write_text(json.dumps(dict(author="Carter Schonwald",
        note="Time-order view is cumulative sampled CPU time, not wall time. Native stack segments can end at GHC stack boundaries.",
        frames=frames,profiles=results),indent=2)+"\n")


if __name__ == "__main__":
    main()
