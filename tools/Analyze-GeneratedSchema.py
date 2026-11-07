"""Measure generated declaration/call SCCs before choosing module boundaries.

Author: Carter Schonwald
This recognizes this generator's declaration format, not arbitrary Haskell.
Domain blocks include their following instances; codec edges are unqualified
calls within that codec module. Imports and cross-layer calls remain separate.
"""

import argparse
import hashlib
import json
import re
from collections import Counter
from graphlib import TopologicalSorter
from pathlib import Path


def components(graph: dict[str, set[str]]) -> list[list[str]]:
    """Iterative Kosaraju; no recursion-depth dependence on schema size."""
    seen: set[str] = set()
    finished: list[str] = []
    for root in sorted(graph):
        if root in seen:
            continue
        pending = [(root, False)]
        while pending:
            node, leaving = pending.pop()
            if leaving:
                finished.append(node)
            elif node not in seen:
                seen.add(node)
                pending.append((node, True))
                pending.extend((child, False) for child in sorted(graph[node], reverse=True))
    reverse: dict[str, set[str]] = {node: set() for node in graph}
    for node, children in graph.items():
        for child in children:
            reverse[child].add(node)
    seen.clear()
    result: list[list[str]] = []
    for root in reversed(finished):
        if root in seen:
            continue
        members: list[str] = []
        stack = [root]
        while stack:
            node = stack.pop()
            if node in seen:
                continue
            seen.add(node)
            members.append(node)
            stack.extend(sorted(reverse[node], reverse=True))
        result.append(sorted(members))
    return result


def analyze(path: Path, domain: bool, types: set[str]) -> tuple[dict[str, object], dict[str, set[str]], dict[str, int]]:
    raw = path.read_bytes()
    source = raw.decode("utf-8").replace("\r\n", "\n")
    pattern = (r"^(?:data|newtype) ([A-Z][A-Za-z0-9_]*)\b"
               if domain else r"^((?:decode|encode)[A-Z][A-Za-z0-9_]*) ::")
    starts = list(re.finditer(pattern, source, re.MULTILINE))
    if not starts:
        raise ValueError(f"No generated declarations in {path}")
    blocks = {match[1]: source[match.start():
              starts[index + 1].start() if index + 1 < len(starts) else len(source)]
              for index, match in enumerate(starts)}
    if len(blocks) != len(starts):
        raise ValueError(f"Repeated declaration in {path}")
    if domain:
        exports = set(re.findall(r"\b([A-Z][A-Za-z0-9_]*)\(\.\.\)", source[:starts[0].start()]))
        if exports != set(blocks):
            raise ValueError(f"Domain blocks differ from exports: {exports ^ set(blocks)}")
    # Strings/comments do not establish dependency edges. Names preceded by a
    # dot are imports, not calls to this module's unqualified definitions.
    noise = re.compile(r'"(?:\\.|[^"\\])*"|--[^\n]*|\{-.*?-\}', re.DOTALL)
    identifier = re.compile(r"(?<![A-Za-z0-9_.])([A-Za-z][A-Za-z0-9_]*)\b")
    graph = {name: (set(identifier.findall(noise.sub(" ", body))) & blocks.keys()) - {name}
             for name, body in blocks.items()}
    sizes = {name: len(body.encode("utf-8")) for name, body in blocks.items()}
    if not domain:
        owners: dict[str, str] = {}
        for name in graph:
            target = name[6:]
            if target not in types and target.endswith("Fields"):
                target = target[:-6]
            if target not in types:
                raise ValueError(f"Unowned codec function {name} in {path}")
            owners[name] = target
        grouped: dict[str, set[str]] = {}
        grouped_sizes: dict[str, int] = {}
        for name, children in graph.items():
            owner = owners[name]
            grouped.setdefault(owner, set()).update(owners[child] for child in children
                                                   if owners[child] != owner)
            grouped_sizes[owner] = grouped_sizes.get(owner, 0) + sizes[name]
        graph, sizes = grouped, grouped_sizes
    report = summarize(graph, sizes)
    report.update(path=path.as_posix(), sha256=hashlib.sha256(raw).hexdigest())
    return report, graph, sizes


def summarize(graph: dict[str, set[str]], sizes: dict[str, int]) -> dict[str, object]:
    sccs = components(graph)
    owners = {name: index for index, members in enumerate(sccs) for name in members}
    dag = {index: {owners[child] for member in members for child in graph[member]
                   if owners[child] != index} for index, members in enumerate(sccs)}
    depths: dict[int, int] = {}
    for index in TopologicalSorter(dag).static_order():
        depths[index] = 1 + max((depths[child] for child in dag[index]), default=0)
    weights = {index: sum(sizes[name] for name in members)
               for index, members in enumerate(sccs)}
    # Verify the condensation retained every inter-component declaration edge.
    assert all(owners[a] == owners[b] or owners[b] in dag[owners[a]]
               for a, children in graph.items() for b in children)
    largest = sorted(dag, key=lambda index: (-len(sccs[index]), -weights[index]))
    return {
        "declarations": len(graph), "edges": sum(map(len, graph.values())),
        "components": len(sccs), "nontrivial_components": sum(len(s) > 1 for s in sccs),
        "dag_edges": sum(map(len, dag.values())), "dependency_levels": max(depths.values()),
        "components_by_level": dict(sorted(Counter(depths.values()).items())),
        "largest_components": [{"id": index, "declarations": len(sccs[index]),
                                "source_bytes": weights[index], "members": sccs[index]}
                               for index in largest[:10]],
        "dag": [{"id": index, "members": members, "source_bytes": weights[index],
                 "dependencies": sorted(dag[index]), "level": depths[index]}
                for index, members in enumerate(sccs)],
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    reports: list[dict[str, object]] = []
    for schema in ("AP203", "AP214", "AP242"):
        base = args.root / f"schema-{schema.lower()}" / "Stepladder" / schema
        combined: dict[str, set[str]] = {}
        sizes: dict[str, int] = {}
        for suffix in (None, "Decode", "Events", "Encode"):
            path = base.with_suffix(".hs") if suffix is None else base / f"{suffix}.hs"
            report, graph, weights = analyze(path, suffix is None, set(combined))
            if suffix is not None and graph.keys() != combined.keys():
                raise ValueError(f"Codec/type coverage differs in {path}: "
                                 f"codec-only={sorted(graph.keys() - combined.keys())}; "
                                 f"type-only={sorted(combined.keys() - graph.keys())}")
            for name, children in graph.items():
                combined.setdefault(name, set()).update(children)
                sizes[name] = sizes.get(name, 0) + weights[name]
            reports.append(report)
            print(f"{schema}/{suffix or 'Domain'}: declarations={report['declarations']} "
                  f"SCCs={report['components']} nontrivial={report['nontrivial_components']} "
                  f"levels={report['dependency_levels']}")
        report = summarize(combined, sizes)
        report["path"] = f"{schema}/Combined"
        reports.append(report)
        print(f"{schema}/Combined: SCCs={report['components']} "
              f"nontrivial={report['nontrivial_components']} levels={report['dependency_levels']}")
    args.output.write_text(json.dumps(reports, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
