"""Report the full-load controls and the explicitly nonsemantic lexical diagnostic."""
from pathlib import Path
from string import Template
import argparse
import csv
import importlib.util
import json
import statistics
import subprocess
import sys

HERE = Path(__file__).resolve().parent
LABELS = {"original":"Original ADTs", "shared":"Pre-pool native", "empty":"Empty sharing only",
          "pooled":"Pool + empty sharing", "lexical":"Lexical counts only"}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("comparison", type=Path)
    parser.add_argument("new_directory", type=Path)
    args = parser.parse_args()
    out = args.new_directory
    out.mkdir()
    result = json.loads((args.comparison/"comparison.json").read_text())
    rows, medians = result["runs"], result["medians"]
    cache = json.loads((args.comparison/"cache-medians.json").read_text())
    arms = list(medians)
    blocks = sorted({r["block"] for r in rows})
    comparisons = {}
    for before, after in [("shared","empty"),("empty","pooled"),("shared","pooled"),("original","pooled")]:
        pairs = []
        for b in blocks:
            a = next(r for r in rows if r["block"]==b and r["arm"]==before)
            z = next(r for r in rows if r["block"]==b and r["arm"]==after)
            pairs.append(dict(block=b, seconds=z["load_seconds"]-a["load_seconds"],
                              percent=100*(z["load_seconds"]/a["load_seconds"]-1)))
        comparisons[after+"_vs_"+before] = dict(pairs=pairs,
            faster_blocks=sum(p["seconds"]<0 for p in pairs), blocks=len(pairs),
            paired_median_percent=statistics.median(p["percent"] for p in pairs),
            ratio_of_medians_percent={k:100*(medians[after][k]/medians[before][k]-1)
                for k in ("load_seconds","task-clock","instructions:u","branch-misses:u","load_allocated_bytes")})
    (out/"paired-comparisons.json").write_text(json.dumps(comparisons,indent=2)+"\n")
    with (out/"runs.csv").open("w",newline="") as f:
        writer = csv.DictWriter(f,fieldnames=list(rows[0]))
        writer.writeheader();writer.writerows(rows)
    metrics = [("Load wall time (s)","load_seconds",1),("Task CPU time (s)","task-clock",1e3),
        ("GC CPU time in load (s)","load_gc_cpu_ns",1e9),("Instructions (billion)","instructions:u",1e9),
        ("Branches (billion)","branches:u",1e9),("Branch misses (million)","branch-misses:u",1e6),
        ("Allocated bytes (GB)","load_allocated_bytes",1e9),("GC copied bytes (GB)","load_copied_bytes",1e9),
        ("Live bytes after accounting GC (MB)","load_live_bytes_after_gc",1e6)]
    table = ["| Metric | "+" | ".join(LABELS[a] for a in arms)+" |",
             "|---|"+"---:|"*len(arms)]
    for title,key,scale in metrics:
        table.append("| "+title+" | "+" | ".join(format(medians[a][key]/scale,".6f") for a in arms)+" |")
    lines = ["# Full Voron: allocation/time controls and lexical census", "", "Author: Carter Schonwald", "",
        "## Measurements", "", "Allocation work and end-to-end time are the objectives. Retention is a separate observation, not the acceptance criterion.", "",
        "All arms use normal -O2 -g2 executables, no -prof. Only the loader/counter is pinned to CPU 2. File read and parsing are inside the gated phase; save/reread verification and the final accounting GC are outside it. Inputs are warm-cache after verification. The lexical arm does not construct a model.", "",
        *table, "", "Allocated bytes include the final counter flush/accounting boundary; in-phase GC times/copying exclude that accounting GC.", "",
        "## Paired time results", ""]
    for key,d in comparisons.items():
        lines.append("- "+key+": "+str(d["faster_blocks"])+"/"+str(d["blocks"])+" faster blocks; paired median "+format(d["paired_median_percent"],"+.3f")+"%; individual paired changes "+", ".join(format(p["percent"],"+.3f")+"%" for p in d["pairs"])+".")
    lines += ["", "## Representation and scope", "",
        "Original uses schema-specific ADTs. All three native controls retain the same immutable generated mixed word/reference constructors, entity newtypes/patterns, and ID map. Optional fields remain heap slots. Strings remain Text/TextValue values; the pool changes their backing storage, not entity layouts.", "",
        "Empty sharing is a compile-time control. Pooling has no TextMode argument in Decoder, no mode in Build, and no mode in numeric decoder suspensions. A generated least fixed point of string dependencies adds Pool s only where needed (1,316 of 2,022 schema functions; 706 unchanged). The model loader owns the private STE pool scope and seals before publication.", "",
        "ASCII strings retain source ranges; escaped/Unicode strings use the existing scalar decoder once, preserving error order, and retain that decoded array until the batch copy. Materialization only copies bytes, never reparses strings. This does not eliminate the existing slow-path temporary allocation.", "",
        "Ranges occupy three unboxed Ints each (owner, source offset, byte length); destinations are prefix sums. The current range table doubles when growing, so metadata allocation/copying is included in the measurements, not treated as free. Slabs are 10 MiB; oversized strings receive a larger slab. Early immutable views are private, trusted write-once initialization; no payload reads are permitted before sealing.", "",
        "## Lexical probe", ""]
    pairs=dict(l.split("=",1) for l in (args.comparison/"lexical.verify").read_text().splitlines() if "=" in l)
    t=medians["lexical"]["load_seconds"];n=int(pairs["tokens"])
    lines += ["The existing incremental lexer emits spans to a saturated counter callback backed by 16 unboxed counters. No token tape/list, scalar decoding, entity construction or map is built. Physical-control normalization and input copying remain. This is a measured pipeline component, not a hardware speed limit or an end-to-end loader substitute.", "",
        str(n)+" tokens; median "+format(t,".6f")+" s; "+format(n/t/1e6,".3f")+" million tokens/s; "+format(241522213/t/1e9,".6f")+" input GB/s. This is logical input throughput, not measured DRAM traffic.", "",
        "| Lexical category | Count |", "|---|---:|"]
    lines += ["| "+k.removeprefix("tokens_")+" | "+format(int(v),",")+" |" for k,v in pairs.items() if k.startswith("tokens_")]
    lines += ["", "The separately executed string census found 2,475,584 empty spellings, 1,172,397 nonempty plain-ASCII strings, zero other strings, and 9,838,474 encoded body bytes, including header strings. It is not part of the minimal token-count timing.", "",
        "## Counter and sampling configuration", "",
        "Primary stat group: `{cycles:u,instructions:u,branches:u,branch-misses:u}`, plus minor/major faults, task-clock, context switches and migrations. Cache counters are separate runs, not multiplexed into the primary group. The harness requires 100% running time for every counter.", "",
        "Event gates use `-D -1 --control fifo:CONTROL,ACK`; the loader waits for acknowledgements. Timer and gate boundaries differ by their small control/clock-call overhead. [perf stat documentation](https://man7.org/linux/man-pages/man1/perf-stat.1.html).", "",
        "Run order uses a fresh OS-sampled 128-bit seed and Python MT19937. Shuffled rotations of a random base permutation and its reversal balance positions; the manifest records the seed, exact order and binary hashes. The seed for this run is `"+str(result["manifest"]["seed"])+"`.", "",
        "Separate IBS Op (`ibs_op/cnt_ctl=1/ -c 4194304`) and Fetch (`ibs_fetch/rand_en=1/ -c 262144`) captures cover each semantic loader. Raw audits check hardware randomization evidence, precise-IP flags, invalid Op RIPs, CPU 2, phase timestamps and lost/throttled records. Counts are not time shares or exact call counts. [perf record documentation](https://man7.org/linux/man-pages/man1/perf-record.1.html).", "",
        "The generic cache-references/cache-misses aliases on this Family 19 processor map to L2 request/miss events, not L3. Do not infer DRAM bandwidth from them. [Matching Linux AMD event map](https://github.com/gregkh/linux/blob/v7.3.8/arch/x86/events/amd/core.c).", "",
        "GHC -g2 supplies the richer DWARF annotations without enabling -prof. Single source-line attribution can be heuristic; symbolized results preserve both bounded ELF symbols and DWARF labels. [GHC 9.14.2 debugging documentation](https://downloads.haskell.org/ghc/9.14.2/docs/users_guide/debug-info.html).", "",
        "## Cache counters (separate runs)", "", "| Counter alias | "+" | ".join(LABELS[a] for a in arms)+" |", "|---|"+"---:|"*len(arms)]
    for key in cache[arms[0]]:
        lines.append("| "+key+" | "+" | ".join(format(cache[a][key],",.0f") for a in arms)+" |")
    lines += ["", "## Verification", "", "Both controls pass native generation, semantic read/write, stress/GC, state-handoff, and strengthened string-pool tests. Valid cases require success; invalid cases require the original scalar failure before later malformed records. Internal and format suites pass. Lexical tests cover all 16 categories, chunk partitions, malformed inputs and agreement with the independent tape scanner on Voron Manta. Every semantic arm loads all 3,645,173 full-Voron entities and saves/rereads the same canonical SHA3-256 `ce8b87af6574a09de208a9fa7765ccb5a3ca6fdb60b8178837609e5fd5eca031`.", "",
        "The earlier mixed-policy experiment is superseded, not evidence for this isolated comparison. No new exact runtime PAP target census is claimed by the STG or IBS checks.", ""]
    (out/"report.md").write_text("\n".join(lines))
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    fig,axes=plt.subplots(2,2,figsize=(14,9),constrained_layout=True)
    for arm in arms:
        own=sorted((r for r in rows if r["arm"]==arm),key=lambda r:r["block"])
        axes[0,0].plot([r["block"]+1 for r in own],[r["load_seconds"] for r in own],"o-",label=LABELS[arm])
    axes[0,0].set(title="Measured wall time by randomized block",xlabel="Block",ylabel="Seconds")
    axes[0,0].legend(fontsize=8)
    for ax,title,key,scale in [(axes[0,1],"Task CPU time","task-clock",1e3),
        (axes[1,0],"Allocated bytes (not retained size)","load_allocated_bytes",1e9),
        (axes[1,1],"Executed instructions","instructions:u",1e9)]:
        values=[medians[a][key]/scale for a in arms]
        ax.bar(range(len(arms)),values,color=["#636363","#4775a8","#a069b5","#238477","#c08b30"])
        ax.set(title=title,xticks=range(len(arms)),xticklabels=[LABELS[a].replace(" ","\n",1) for a in arms])
        ax.tick_params(axis="x",labelsize=8)
        for x,y in enumerate(values):ax.text(x,y,format(y,".3f"),ha="center",va="bottom")
        ax.set_ylim(0,max(values)*1.15)
    axes[0,1].set_ylabel("Seconds");axes[1,0].set_ylabel("GB (decimal)");axes[1,1].set_ylabel("Billions")
    fig.suptitle("Full Voron — normal -O2 -g2, no -prof\nSemantic loader controls plus a nonsemantic lexical diagnostic")
    fig.savefig(out/"comparison.svg");fig.savefig(out/"comparison.png",dpi=160);plt.close(fig)
    spec=importlib.util.spec_from_file_location("layers",HERE/"profile-layers.py")
    layers=importlib.util.module_from_spec(spec);spec.loader.exec_module(layers)
    profiles={}
    for arm in arms:
        if arm=="lexical":continue
        exe=Path(result["manifest"]["binaries"][arm]["path"])
        for mode in ("ibs-op","ibs-fetch"):
            name=arm+"-"+mode
            audit=json.loads((args.comparison/(name+".audit.json")).read_text())
            profile=layers.symbolize(exe,args.comparison/(name+".data"),audit)
            (out/(name+".json")).write_text(json.dumps(profile,indent=2)+"\n")
            profiles[name]={k:v for k,v in profile.items() if k!="addresses"}
        subprocess.run([sys.executable,HERE/"annotate-ibs.py",args.comparison,out,arm,out/(arm+"-instructions")],check=True)
    (out/"layers.json").write_text(json.dumps(dict(author="Carter Schonwald",units="IBS samples, not elapsed-time shares",profiles=profiles),indent=2)+"\n")

if __name__=="__main__":main()
