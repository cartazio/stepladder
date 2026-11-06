# Author: Carter Schonwald
"""Summarize completed reader logs without treating incomplete runs as success."""
import argparse
import json
import statistics
from collections import defaultdict
from pathlib import Path
from typing import Any


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    groups: dict[tuple[str, str], list[dict[str, Any]]] = defaultdict(list)
    for path in sorted(args.directory.rglob("*.log")):
        records: list[dict[str, Any]] = []
        for line in path.read_text(encoding="utf-8-sig").splitlines():
            if line.startswith("{"):
                records.append(json.loads(line))
        inputs = [record for record in records if record.get("stage") == "input"]
        loads = [record for record in records if record.get("stage") == "exchange_loaded"]
        if len(inputs) == 1 and len(loads) == 1:
            record = loads[0]
            groups[record["backend"], Path(inputs[0]["path"]).name].append(record)
    for (backend, filename), rows in sorted(groups.items()):
        print(json.dumps({
            "backend": backend, "file": filename, "trials": len(rows),
            "seconds": [row["seconds"] for row in rows],
            "median_seconds": statistics.median(row["seconds"] for row in rows),
            "entities": [row["entities"] for row in rows],
            "private_delta": [row["retained_process"]["private"]-row["before"]["private"] for row in rows],
            "peak_rss": [row["retained_process"]["peak_wset"] for row in rows],
        }))


if __name__ == "__main__":
    main()
