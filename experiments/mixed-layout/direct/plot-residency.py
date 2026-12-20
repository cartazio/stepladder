"""Render complete GHC -hT time series; retain every closure band in JSON."""
from pathlib import Path
import argparse
import json


def parse(path):
    rows = []
    current = None
    for line in path.read_text().splitlines():
        if line.startswith("BEGIN_SAMPLE "):
            assert current is None
            current = dict(mutator_cpu_seconds=float(line.split()[1]), closures={})
        elif line.startswith("END_SAMPLE "):
            assert current is not None
            assert float(line.split()[1]) == current["mutator_cpu_seconds"]
            current["bytes"] = sum(current["closures"].values())
            rows.append(current)
            current = None
        elif current is not None:
            label, value = line.rsplit(None, 1)
            assert label not in current["closures"]
            current["closures"][label] = int(value)
    assert current is None and rows
    assert all(a["mutator_cpu_seconds"] <= b["mutator_cpu_seconds"] for a, b in zip(rows, rows[1:]))
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("new_prefix", type=Path)
    args = parser.parse_args()
    for ext in (".json", ".png", ".svg"):
        assert not args.new_prefix.with_suffix(ext).exists()
    arms = ["original", "saturated", "shared"]
    data = {a: parse(args.directory / (a + ".hp")) for a in arms}
    summaries = {}
    for arm, rows in data.items():
        live = [r for r in rows if r["closures"]]
        peak = max(live, key=lambda r: r["bytes"])
        bands = set().union(*(r["closures"] for r in live))
        summaries[arm] = dict(censuses=len(live), peak_bytes=peak["bytes"],
            peak_cpu_seconds=peak["mutator_cpu_seconds"],
            final_census=live[-1],
            peak_by_closure={b: max(r["closures"].get(b, 0) for r in live) for b in sorted(bands)})
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    payload = dict(author="Carter Schonwald", matplotlib_version=matplotlib.__version__,
        clock="GHC heap census mutator CPU seconds; excludes GC CPU time, not wall time",
        interval_request_seconds=0.05,
        boundary_note="Empty synthetic start/end records retained in data; terminal empty records not plotted.",
        summaries=summaries, series=data)
    with args.new_prefix.with_suffix(".json").open("x") as f:
        json.dump(payload, f, indent=2)
        f.write("\n")
    plt.rcParams.update({"font.size": 10, "axes.spines.top": False, "axes.spines.right": False})
    fig, axes = plt.subplots(4, 1, figsize=(15, 13), gridspec_kw={"height_ratios": [1, 1, 1, .7]})
    titles = {"original": "Original ADT representation", "saturated": "Native immutable / terminal saturated",
              "shared": "Native immutable / shared handoffs saturated"}
    top_bands = {a: sorted(summaries[a]["peak_by_closure"],
                   key=summaries[a]["peak_by_closure"].get, reverse=True)[:7] for a in arms}
    identities = list(dict.fromkeys(b.split(":")[-1] for a in arms for b in top_bands[a]))
    colors = dict(zip(identities, plt.get_cmap("tab20").colors))
    for ax, arm in zip(axes, arms):
        rows = [r for r in data[arm] if r["closures"]]
        peaks = summaries[arm]["peak_by_closure"]
        top = sorted(peaks, key=peaks.get, reverse=True)[:7]
        t = [r["mutator_cpu_seconds"] for r in rows]
        ys = [[r["closures"].get(b, 0) / 1e6 for r in rows] for b in top]
        ys.append([(r["bytes"] - sum(r["closures"].get(b, 0) for b in top)) / 1e6 for r in rows])
        labels = [".".join(b.split(":")[-1].split(".")[-2:]) for b in top] + ["Other closure tags"]
        ax.stackplot(t, *ys, labels=labels, colors=[colors[b.split(":")[-1]] for b in top] + ["#c7c7c7"])
        ax.plot(t[-1], rows[-1]["bytes"] / 1e6, "o", color="#222222", markersize=4)
        ax.set_title(titles[arm], loc="left", fontweight="bold")
        ax.set_ylabel("Census live heap (MB)")
        ax.set_ylim(0, max(s["peak_bytes"] for s in summaries.values()) / 1e6 * 1.06)
        ax.set_xlim(0, max(r["mutator_cpu_seconds"] for rs in data.values() for r in rs))
        ax.grid(axis="y", alpha=.2)
        ax.legend(loc="upper left", bbox_to_anchor=(1.01, 1), frameon=False, fontsize=9)
    for arm in arms:
        rows = [r for r in data[arm] if r["closures"]]
        axes[3].plot([r["mutator_cpu_seconds"] for r in rows],
                     [r["closures"].get("PAP", 0) / 1024 for r in rows], label=arm, linewidth=1.6)
    axes[3].set_title("PAP residency at censuses — not cumulative PAP allocation", loc="left", fontweight="bold")
    axes[3].set_ylabel("PAP heap (KiB)")
    if all(s["peak_by_closure"].get("PAP", 0) == 0 for s in summaries.values()):
        axes[3].set_ylim(0, 1)
        count = sum(s["censuses"] for s in summaries.values())
        axes[3].text(.02, .65, "No PAP bytes observed at any of the {} censuses.\n"
                     "This does not observe PAP lifetimes between collections.".format(count), transform=axes[3].transAxes)
    axes[3].set_xlabel("Mutator CPU time (seconds; excludes GC CPU time)")
    axes[3].grid(alpha=.2)
    axes[3].legend(loc="upper left", bbox_to_anchor=(1.01, 1), frameon=False)
    fig.suptitle("Full Voron: residency by closure tag over time", fontsize=18, fontweight="bold", x=.08, ha="left")
    fig.text(.08, .015, "GHC 9.14.2 · unchanged nonprofiling binaries · +RTS -hT -i0.05 · loader pinned to CPU 2\n"
             "Heap profiling forces extra major collections: these runs are excluded from timing comparisons. All closure bands are preserved in the JSON.", fontsize=9)
    fig.subplots_adjust(left=.08, right=.77, top=.94, bottom=.09, hspace=.34)
    fig.savefig(args.new_prefix.with_suffix(".png"), dpi=160)
    fig.savefig(args.new_prefix.with_suffix(".svg"))
    for arm, s in summaries.items():
        print(arm, "censuses", s["censuses"], "peak", s["peak_bytes"], "peak PAP", s["peak_by_closure"].get("PAP", 0))


if __name__ == "__main__":
    main()
