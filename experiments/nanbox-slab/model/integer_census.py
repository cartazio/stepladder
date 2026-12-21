"""Audit supplied, alias-resolved integer field occurrences in the schema TSV."""
import argparse
from collections import defaultdict
import csv
import hashlib
import json
from pathlib import Path


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('census', type=Path)
    ap.add_argument('output', type=Path)
    args = ap.parse_args()
    counts = defaultdict(lambda: dict(scalar=0, optional_scalar=0, aggregate=0))
    selected = []
    with args.census.open(newline='') as f:
        for row in csv.reader(f, delimiter='\t'):
            if not row or row[0] != 'F' or row[5] != 'Supplied':
                continue
            schema = Path(row[1]).stem
            c = counts[schema]
            if row[7] == 'integer':
                c['scalar'] += 1
                c['optional_scalar'] += row[6] == 'Optional'
                selected.append(row)
            elif row[7] in ('list', 'array', 'set', 'bag') and 'IntegerType' in row[8]:
                c['aggregate'] += 1
                selected.append(row)
    result = dict(input=str(args.census),
                  input_sha3_256=hashlib.sha3_256(args.census.read_bytes()).hexdigest(),
                  scope='Supplied fields per entity constructor, inherited occurrences included; excludes integers hidden behind SELECT or NUMBER.',
                  counts=dict(sorted(counts.items())), rows=selected)
    args.output.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result['counts'], indent=2))


if __name__ == '__main__':
    main()
