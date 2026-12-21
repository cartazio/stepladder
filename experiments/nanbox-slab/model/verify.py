"""Recheck the Agda proofs and confirm that five deliberate mutations fail."""
import argparse
import difflib
import hashlib
import json
from pathlib import Path
import subprocess


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--agda', default=str(Path.home() / '.cabal/bin/agda'))
    ap.add_argument('--source-dir', type=Path, default=Path(__file__).resolve().parent)
    ap.add_argument('--output-dir', type=Path, required=True)
    args = ap.parse_args()
    out = args.output_dir.resolve()
    out.mkdir(parents=True, exist_ok=False)
    src = args.source_dir.resolve()
    original = (src / 'NanBoxModel.agda').read_text()
    bits = (src / 'Bits.agda').read_bytes()
    mutations = {
        'positive': None,
        'header-kind-erased': ('packHeader (header k n) = k ++ n',
                               'packHeader (header k n) = zeros 8 ++ n'),
        'dollar-star-collision': ('tagCode missingTag  = true  ∷ true  ∷ false ∷ []',
                                  'tagCode missingTag  = false ∷ false ∷ true  ∷ []'),
        'integer-truncated': ('putInt h p i = write (write h (suc (value p)) i)',
                             'putInt h p i = write (write h (suc (value p)) (signExtend (low i)))'),
        'reservation-off-by-one': ('reserve (node _ xs) start = reserveExtras xs (start + localWords xs)',
                                   'reserve (node _ xs) start = reserveExtras xs (start + (1 + localWords xs))'),
        'nan-admitted': ('-- Full-width integer bits and non-NaN double bits are preserved exactly.',
                         'illegalNaN : NumericDouble\nillegalNaN = numeric (tagged refTag (zeros 48)) refl\n\n-- Full-width integer bits and non-NaN double bits are preserved exactly.'),
    }
    results = []
    for name, mutation in mutations.items():
        dest = out / name
        dest.mkdir()
        modified = original
        if mutation is not None:
            before, after = mutation
            assert original.count(before) == 1, (name, 'mutation anchor not unique')
            modified = original.replace(before, after)
            (dest / 'mutation.diff').write_text(''.join(difflib.unified_diff(
                original.splitlines(True), modified.splitlines(True),
                fromfile='NanBoxModel.agda', tofile=name + '/NanBoxModel.agda')))
        (dest / 'Bits.agda').write_bytes(bits)
        (dest / 'NanBoxModel.agda').write_text(modified)
        command = [args.agda, '--safe', '--without-K', '--ignore-interfaces',
                   '-i', str(dest), str(dest / 'NanBoxModel.agda')]
        run = subprocess.run(command, capture_output=True, text=True, timeout=120)
        (dest / 'typecheck.log').write_text(run.stdout + run.stderr)
        passed = run.returncode == 0 if mutation is None else run.returncode != 0
        results.append(dict(name=name, command=command, exit_code=run.returncode,
                            expected='accept' if mutation is None else 'reject',
                            expectation_met=passed))
        print(name, run.returncode, 'PASS' if passed else 'FAIL')
    report = dict(
        agda_version=subprocess.check_output([args.agda, '--version'], text=True),
        source_sha3_256=hashlib.sha3_256(original.encode()).hexdigest(),
        bits_sha3_256=hashlib.sha3_256(bits).hexdigest(),
        results=results)
    (out / 'proof-results.json').write_text(json.dumps(report, indent=2) + '\n')
    assert all(row['expectation_met'] for row in results)


if __name__ == '__main__':
    main()
