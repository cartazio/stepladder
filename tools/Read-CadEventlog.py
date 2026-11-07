"""Author: Carter Schonwald. Extract CAD milestones and RTS heap samples.

Format: GHC User's Guide, Eventlog encodings. Unknown events are skipped using
their declared lengths; truncation and unknown type IDs are errors.
"""

import argparse
import hashlib
import json
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import BinaryIO


def exact(stream: BinaryIO, count: int) -> bytes:
    value = stream.read(count)
    if len(value) != count:
        raise ValueError(f"Truncated eventlog at byte {stream.tell()}")
    return value


def word(stream: BinaryIO, count: int) -> int:
    return int.from_bytes(exact(stream, count), "big")


def expect(stream: BinaryIO, marker: bytes) -> None:
    if exact(stream, len(marker)) != marker:
        raise ValueError(f"Expected {marker!r} at byte {stream.tell() - len(marker)}")


@dataclass
class Marker:
    timestamp_ns: int
    label: str


@dataclass
class HeapSample:
    timestamp_ns: int
    kind: str
    bytes: int


def read_log(path: Path) -> tuple[list[Marker], list[HeapSample]]:
    sizes: dict[int, int] = {}
    markers: list[Marker] = []
    heap: list[HeapSample] = []
    with path.open("rb") as stream:
        expect(stream, b"hdrbhetb")
        while (tag := exact(stream, 4)) != b"hete":
            if tag != b"etb\0":
                raise ValueError("Invalid event type header")
            event_id = word(stream, 2)
            if event_id in sizes:
                raise ValueError("Duplicate event type declaration")
            sizes[event_id] = word(stream, 2)
            exact(stream, word(stream, 4))  # Description.
            exact(stream, word(stream, 4))  # Extension fields.
            expect(stream, b"ete\0")
        expect(stream, b"hdredatb")
        while (event_id := word(stream, 2)) != 0xFFFF:
            timestamp = word(stream, 8)
            if event_id not in sizes:
                raise ValueError(f"Undeclared event type {event_id}")
            size = sizes[event_id]
            payload = exact(stream, word(stream, 2) if size == 0xFFFF else size)
            if event_id in (19, 58):  # USER_MSG, USER_MARKER.
                label = payload.decode("utf-8")
                if label.startswith("cad."):
                    markers.append(Marker(timestamp, label))
            elif event_id in (50, 51):  # HEAP_SIZE, HEAP_LIVE.
                if len(payload) < 12:
                    raise ValueError("Short heap event")
                heap.append(HeapSample(timestamp, "live" if event_id == 51 else "reserved",
                                       int.from_bytes(payload[4:12], "big")))
        if stream.read(1):
            raise ValueError("Trailing data after eventlog end")
    markers.sort(key=lambda sample: sample.timestamp_ns)
    heap.sort(key=lambda sample: sample.timestamp_ns)
    return markers, heap


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("eventlog", type=Path)
    args = parser.parse_args()
    path: Path = args.eventlog
    markers, heap = read_log(path)
    starts = [m.timestamp_ns for m in markers if m.label == "cad.load.start"]
    ends = [m.timestamp_ns for m in markers if m.label == "cad.load.complete"]
    if len(starts) != 1 or len(ends) != 1:
        raise ValueError("Expected exactly one complete load phase; use --load-only")
    start, end = starts[0], ends[0]
    if end < start:
        raise ValueError("Load end precedes start")
    live = [sample for sample in heap if sample.kind == "live"]
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    report = {
        "eventlog": str(path.resolve()),
        "sha256": digest.hexdigest(),
        "load_seconds": (end - start) / 1e9,
        "milestones": [{"label": m.label, "seconds_from_load_start": (m.timestamp_ns - start) / 1e9}
                       for m in markers if start <= m.timestamp_ns <= end],
        "live_samples": [asdict(sample) for sample in live],
        "maximum_sampled_live_bytes": max((sample.bytes for sample in live), default=None),
        "maximum_reserved_heap_bytes": max((sample.bytes for sample in heap if sample.kind == "reserved"),
                                           default=None),
        "scope": "Construction milestones, not external delivery or reference resolution. Live events occur at major GC; sparse samples are not an exact continuous peak or live size at a milestone. Reserved heap is separate from live data.",
    }
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
