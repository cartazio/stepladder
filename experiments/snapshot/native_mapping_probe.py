"""Author: Carter Schonwald. OS acquisition probe; this does not parse STEP."""

import hashlib
import json
import mmap
import sys
from pathlib import Path
from time import perf_counter


def measure(path: Path, trial: int, anonymous: bool) -> dict[str, str | int | float]:
    size = path.stat().st_size
    if not size:
        raise ValueError("This throughput probe requires a nonempty file")
    with path.open("rb", buffering=0) as source:
        started = perf_counter()
        mapping = mmap.mmap(-1, size) if anonymous else mmap.mmap(
            source.fileno(), 0, access=mmap.ACCESS_READ
        )
        mapped = perf_counter()
        with mapping:
            if anonymous:
                with memoryview(mapping) as destination:
                    offset = 0
                    while offset < size:
                        with destination[offset:] as remaining:
                            received = source.readinto(remaining)
                        if not received:
                            raise EOFError("File ended during acquisition")
                        offset += received
            acquired = perf_counter()
            digest = hashlib.sha256(mapping).hexdigest()
            touched = perf_counter()
    return {
        "path": str(path.resolve()), "bytes": size, "trial": trial,
        "mode": "anonymous-readinto" if anonymous else "file-backed-readonly",
        "map_seconds": mapped - started,
        "acquire_seconds": acquired - started,
        "hash_all_bytes_seconds": touched - acquired,
        "acquire_and_hash_seconds": touched - started,
        "sha256": digest,
    }


def main() -> None:
    for argument in sys.argv[1:]:
        path = Path(argument)
        digests: set[str] = set()
        for trial in range(1, 4):
            for anonymous in (False, True):
                result = measure(path, trial, anonymous)
                digests.add(str(result["sha256"]))
                print(json.dumps(result), flush=True)
        if len(digests) != 1:
            raise ValueError(f"Acquisitions disagree: {path}")


if __name__ == "__main__":
    main()
