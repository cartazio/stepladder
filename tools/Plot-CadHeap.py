"""Author: Carter Schonwald. Plot full retained-heap time series from Read-CadHeap."""

import argparse
import json
from pathlib import Path
from typing import TypedDict, cast

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt


class Sample(TypedDict):
    Seconds: float
    LiveBytes: int
    Bands: dict[str, int]


class Profile(TypedDict):
    TimeSeries: list[Sample]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profiles", type=Path, nargs="+")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--title", default="Retained heap during full typed CAD loading")
    args = parser.parse_args()
    paths: list[Path] = args.profiles
    output: Path = args.output
    if output.exists():
        raise ValueError("Use a new output file")
    figure = plt.figure(figsize=(7 * len(paths), 6), layout="constrained")
    figure.suptitle(args.title, fontsize=16)
    panels = []
    peak = 0.0
    for index, path in enumerate(paths):
        profile = cast(Profile, json.loads(path.read_text(encoding="utf-8-sig")))
        samples = profile["TimeSeries"]
        if not samples:
            raise ValueError("Empty time series; request -TimeSeries in Read-CadHeap.ps1")
        if any(sum(sample["Bands"].values()) != sample["LiveBytes"] for sample in samples):
            raise ValueError("Retainer bands do not sum to the live-byte total")
        times = [sample["Seconds"] for sample in samples]
        if times != sorted(times):
            raise ValueError("Heap samples are not in time order")
        # GHC brackets the profile with empty boundary records. They do not
        # establish a gradual fall to zero after the last populated census.
        samples = [sample for sample in samples if sample["Bands"]]
        if not samples:
            raise ValueError("No populated heap censuses")
        times = [sample["Seconds"] for sample in samples]
        peak = max(peak, max(sample["LiveBytes"] for sample in samples) / 1e9)
        maxima: dict[str, int] = {}
        for sample in samples:
            for band, size in sample["Bands"].items():
                maxima[band] = max(maxima.get(band, 0), size)
        leading = sorted(maxima, key=lambda band: maxima[band], reverse=True)[:5]
        values = [[sample["Bands"].get(band, 0) / 1e9 for sample in samples] for band in leading]
        other = [(sample["LiveBytes"] - sum(sample["Bands"].get(band, 0) for band in leading)) / 1e9
                 for sample in samples]
        axes = figure.add_subplot(1, len(paths), index + 1)
        panels.append(axes)
        axes.stackplot(times, *values, other, labels=leading + ["Other retainer sets"], alpha=0.85)
        axes.plot(times, [sample["LiveBytes"] / 1e9 for sample in samples], "k.", markersize=5)
        axes.set_title(path.stem.replace("-", " "))
        axes.set_xlabel("GHC heap-profile time (seconds)")
        axes.set_ylabel("Live heap (decimal GB)")
        axes.set_xlim(left=0)
        axes.grid(axis="y", alpha=0.25)
        axes.legend(loc="upper left", fontsize=8)
    for axes in panels:
        axes.set_ylim(0, peak * 1.08)
    figure.supxlabel("Dots are actual censuses; connecting bands interpolate. Empty boundary records omitted.", fontsize=9)
    figure.savefig(output, dpi=150, metadata={"Author": "Carter Schonwald"})
    plt.close(figure)


if __name__ == "__main__":
    main()
