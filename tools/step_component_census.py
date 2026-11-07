"""Author: Carter Schonwald. Lexical component census, not STEP validation.

Inspect real inputs without constructing a generic model. Strings, binary
literals and comments are opaque; component names are collected only at the
outer depth of a complex DATA instance. No line-layout assumptions are made.
Missing values are counted separately for whole arguments and nested parameters.
Nesting depth includes typed parameters as well as aggregates; this lexical
census does not classify whether the schema permits absence.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import mmap
import re
from collections import Counter
from pathlib import Path

TOKENS = re.compile(
    rb"'(?:''|[^'])*'|/\*[\s\S]*?\*/|\"[^\"]*\"|#[0-9]+|!?[A-Z_][A-Z_0-9]*|[()=;,$]"
)


def census(source: bytes | mmap.mmap) -> dict[str, object]:
    """Count signatures; deliberately do not interpret or validate parameters."""
    simple: Counter[str] = Counter()
    complex_counts: Counter[tuple[str, ...]] = Counter()
    examples: dict[tuple[str, ...], int] = {}
    missing: Counter[tuple[str, str, int]] = Counter()
    missing_examples: dict[tuple[str, str, int], int] = {}
    nested_missing: Counter[tuple[str, str, int, int]] = Counter()
    nested_examples: dict[tuple[str, str, int, int], int] = {}
    record = ""
    argument = 0
    state = "outside"
    identity = 0
    depth = 0
    names: list[str] = []
    for match in TOKENS.finditer(source):
        token = match.group()
        if token.startswith((b"'", b'"', b"/*")):
            continue
        if state == "outside":
            if token == b"DATA":
                state = "data_header"
        elif state == "data_header":
            if token == b";":
                state = "entity"
        elif state == "entity":
            if token == b"ENDSEC":
                state = "outside"
            elif token.startswith(b"#"):
                identity = int(token[1:])
                state = "equals"
        elif state == "equals":
            if token != b"=":
                raise ValueError(f"expected assignment at byte {match.start()}")
            state = "body"
        elif state == "body":
            if token == b"(":
                state, depth, names = "complex", 1, []
            else:
                record = token.decode("ascii")
                simple[record] += 1
                state, depth, argument = "simple", 0, 0
        elif state == "simple":
            if token == b"(":
                depth += 1
            elif token == b")":
                depth -= 1
            elif token == b"," and depth == 1:
                argument += 1
            elif token == b"$" and depth == 1:
                key = ("internal", record, argument)
                missing[key] += 1
                missing_examples.setdefault(key, identity)
            elif token == b"$" and depth > 1:
                nested_key = ("internal", record, argument, depth - 1)
                nested_missing[nested_key] += 1
                nested_examples.setdefault(nested_key, identity)
            elif token == b";":
                state = "entity"
        elif state == "complex":
            if token == b"(":
                depth += 1
            elif token == b")":
                depth -= 1
                if depth == 0:
                    signature = tuple(names)
                    complex_counts[signature] += 1
                    examples.setdefault(signature, identity)
                    state = "terminator"
            elif token == b"," and depth == 2:
                argument += 1
            elif token == b"$" and depth == 2:
                key = ("external", record, argument)
                missing[key] += 1
                missing_examples.setdefault(key, identity)
            elif token == b"$" and depth > 2:
                nested_key = ("external", record, argument, depth - 2)
                nested_missing[nested_key] += 1
                nested_examples.setdefault(nested_key, identity)
            elif depth == 1:
                record, argument = token.decode("ascii"), 0
                names.append(record)
        elif state == "terminator":
            if token != b";":
                raise ValueError(f"expected entity terminator at byte {match.start()}")
            state = "entity"
    if state != "outside":
        raise ValueError(f"unfinished DATA framing: {state}")
    return {
        "simple_instances": sum(simple.values()),
        "complex_instances": sum(complex_counts.values()),
        "simple_types": dict(sorted(simple.items())),
        "missing_record_attributes": [
            {"mapping": mapping, "record": record_name, "argument_zero_based": index,
             "count": count, "example_id": missing_examples[(mapping, record_name, index)]}
            for (mapping, record_name, index), count in sorted(missing.items())
        ],
        "complex_signatures": [
            {"components": list(signature), "count": count, "example_id": examples[signature]}
            for signature, count in sorted(complex_counts.items(), key=lambda item: (-item[1], item[0]))
        ],
        "missing_nested_parameters": [
            {"mapping": mapping, "record": record_name, "argument_zero_based": index,
             "nesting_depth": nesting, "count": count,
             "example_id": nested_examples[(mapping, record_name, index, nesting)]}
            for (mapping, record_name, index, nesting), count in sorted(nested_missing.items())
        ],
    }


def self_test() -> None:
    source = b"""ISO-10303-21;HEADER;FILE_SCHEMA(('DATA;#99=(FAKE())'));
ENDSEC;DATA;
#1=(A('it''s ) #9=(FALSE())',TYPE_NAME(1)) /* quote ' and ) */ B());
#2 = ( A('other',TYPE_NAME(2)) B() );
#3=POINT('name',(#1,#2)); ENDSEC;END-ISO-10303-21;"""
    result = census(source)
    assert result["simple_instances"] == 1
    assert result["complex_instances"] == 2
    assert result["complex_signatures"] == [
        {"components": ["A", "B"], "count": 2, "example_id": 1}
    ]
    missing = census(b"DATA;#1=A($,'$,',($,$),$);#2=(B($)C(1,$));ENDSEC;")
    assert missing["missing_record_attributes"] == [
        {"mapping": "external", "record": "B", "argument_zero_based": 0, "count": 1, "example_id": 2},
        {"mapping": "external", "record": "C", "argument_zero_based": 1, "count": 1, "example_id": 2},
        {"mapping": "internal", "record": "A", "argument_zero_based": 0, "count": 1, "example_id": 1},
        {"mapping": "internal", "record": "A", "argument_zero_based": 3, "count": 1, "example_id": 1},
    ]
    nested = census(b"DATA;#1=A(($,TYPE_NAME($)),'$');"
                    b"#2=(B((1,$),($))C((($)),\"$\"));ENDSEC;")
    assert nested["missing_record_attributes"] == []
    assert nested["missing_nested_parameters"] == [
        {"mapping": "external", "record": "B", "argument_zero_based": 0,
         "nesting_depth": 1, "count": 1, "example_id": 2},
        {"mapping": "external", "record": "B", "argument_zero_based": 1,
         "nesting_depth": 1, "count": 1, "example_id": 2},
        {"mapping": "external", "record": "C", "argument_zero_based": 0,
         "nesting_depth": 2, "count": 1, "example_id": 2},
        {"mapping": "internal", "record": "A", "argument_zero_based": 0,
         "nesting_depth": 1, "count": 1, "example_id": 1},
        {"mapping": "internal", "record": "A", "argument_zero_based": 0,
         "nesting_depth": 2, "count": 1, "example_id": 1},
    ]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inputs", type=Path, nargs="*")
    parser.add_argument("--output", type=Path)
    parser.add_argument("--self-test", action="store_true")
    options = parser.parse_args()
    if options.self_test:
        self_test()
    reports: list[dict[str, object]] = []
    for path in options.inputs:
        with path.open("rb") as handle, mmap.mmap(handle.fileno(), 0, access=mmap.ACCESS_READ) as source:
            report: dict[str, object] = {
                "path": str(path), "bytes": len(source), "sha256": hashlib.sha256(source).hexdigest()
            }
            report.update(census(source))
            reports.append(report)
    output = json.dumps({"scope": "lexical census, not semantic validation", "files": reports}, indent=2) + "\n"
    if options.output:
        options.output.write_text(output, encoding="utf-8")
    elif reports:
        print(output, end="")


if __name__ == "__main__":
    main()
