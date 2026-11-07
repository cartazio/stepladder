"""Carter Schonwald: audit repeated Part 21 instance definitions in real files.

This recognizes definition spellings while skipping strings and comments; it
does not validate the surrounding STEP grammar or resolve entity references.
"""

import json
import mmap
import re
import sys
from pathlib import Path

DEFINITION = re.compile(
    rb"/\*.*?\*/|'(?:[^']|'')*'|#([0-9]+)(?:\s|/\*.*?\*/)*=", re.DOTALL
)


def inspect(path: Path) -> None:
    seen: set[int] = set()
    repeated: set[int] = set()
    definitions = 0
    duplicates = 0
    with path.open("rb") as source, mmap.mmap(
        source.fileno(), 0, access=mmap.ACCESS_READ
    ) as contents:
        for match in DEFINITION.finditer(contents):
            spelling = match.group(1)
            if spelling is None:
                continue
            identity = int(spelling)
            definitions += 1
            if identity in seen:
                duplicates += 1
                repeated.add(identity)
            else:
                seen.add(identity)
    print(json.dumps({"file": str(path), "definitions": definitions,
                      "repeated_definitions": duplicates,
                      "repeated_ids": sorted(repeated)}), flush=True)


def main() -> None:
    for argument in sys.argv[1:]:
        path = Path(argument)
        files = sorted(path.iterdir()) if path.is_dir() else [path]
        for candidate in files:
            if candidate.suffix.lower() in {".step", ".stp", ".ifc"}:
                inspect(candidate)


if __name__ == "__main__":
    main()
