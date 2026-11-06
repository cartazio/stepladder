# Author: Carter Schonwald
# pyright: reportMissingImports=false
"""Eager public STEP readers; separate exchange loading from geometry transfer."""

import argparse
import gc
import hashlib
import importlib.metadata
import json
import platform
import time
from pathlib import Path
from typing import Any

import psutil


def memory() -> dict[str, int]:
    info = psutil.Process().memory_info()._asdict()
    return {key: info[key] for key in ("rss", "private", "peak_wset") if key in info}


def emit(stage: str, **fields: Any) -> None:
    print(json.dumps({"stage": stage, **fields}), flush=True)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("backend", choices=("occt", "steputils"))
    parser.add_argument("path", type=Path)
    parser.add_argument("--transfer", action="store_true")
    args = parser.parse_args()
    path = args.path.resolve(strict=True)
    with path.open("rb") as source:
        digest = hashlib.file_digest(source, "sha256").hexdigest()
    emit("input", path=str(path), bytes=path.stat().st_size, sha256=digest,
         python=platform.python_version(), cache="hash pass warms input; not cold disk",
         script_sha256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest())
    if args.backend == "occt":
        # OCP's proxy modules re-export native extension symbols without stubs.
        from OCP.IFSelect import IFSelect_RetDone  # pyright: ignore[reportAttributeAccessIssue]
        from OCP.STEPControl import STEPControl_Reader  # pyright: ignore[reportAttributeAccessIssue]

        reader = STEPControl_Reader()
        gc.collect()
        before = memory()
        begin = time.perf_counter()
        status = reader.ReadFile(str(path))
        elapsed = time.perf_counter() - begin
        if status != IFSelect_RetDone:
            raise RuntimeError(f"ReadFile failed: {status}")
        model = reader.WS().Model()
        count = model.NbEntities()
        gc.collect()
        emit("exchange_loaded", backend="occt", version=importlib.metadata.version("cadquery-ocp"),
             seconds=elapsed, entities=count, before=before, retained_process=memory(), status=str(status))
        begin = time.perf_counter()
        classes: dict[str, int] = {}
        for index in range(1, count + 1):
            entity = model.Value(index)
            if entity is None:
                raise RuntimeError(f"Missing entity {index}")
            name = entity.DynamicType().Name()
            classes[name] = classes.get(name, 0) + 1
        emit("traversal", seconds=time.perf_counter()-begin, entities=sum(classes.values()),
             classes=classes, retained_process=memory())
        if args.transfer:
            begin = time.perf_counter()
            roots = reader.NbRootsForTransfer()
            transferred = reader.TransferRoots()
            shape = reader.OneShape()
            elapsed = time.perf_counter() - begin
            if shape.IsNull():
                raise RuntimeError("Transfer produced a null shape")
            gc.collect()
            emit("geometry_transferred", seconds=elapsed, roots=roots, transferred=transferred,
                 shapes=reader.NbShapes(), retained_process=memory())
    else:
        from steputils import p21

        gc.collect()
        before = memory()
        begin = time.perf_counter()
        document = p21.readfile(str(path))
        elapsed = time.perf_counter()-begin
        count = sum(len(section) for section in document.data)
        gc.collect()
        emit("exchange_loaded", backend="steputils", version=importlib.metadata.version("steputils"),
             seconds=elapsed, entities=count, before=before, retained_process=memory())
        # Keep the complete document rooted through the retained-process sample.
        if count == 0:
            raise RuntimeError("No instances loaded")


if __name__ == "__main__":
    main()
