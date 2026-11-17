# Author: Carter Schonwald
"""Register a generated schema inventory without editing other Cabal components."""
import argparse
import re
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("schema", choices=["step", "ap203", "ap214", "ap242"])
parser.add_argument("--check", action="store_true")
args = parser.parse_args()
root = Path(__file__).resolve().parent.parent
prefix = "Stepladder" if args.schema == "step" else "Stepladder." + args.schema.upper()
source = root / ("schema-" + args.schema)
inventory = source / "Stepladder.modules" if args.schema == "step" else source / "Stepladder" / (args.schema.upper() + ".modules")
modules = inventory.read_text().splitlines()
extras = [] if args.schema == "step" else [prefix + ".Model"] + ([prefix + ".RecordDispatch"] if args.schema == "ap203" else [])
modules += extras
if len(modules) != len(set(modules)):
    raise SystemExit("duplicate generated module registration")
for name in modules:
    if not name.startswith(prefix) or not re.fullmatch(r"[A-Z][A-Za-z0-9_]*(?:\.[A-Z][A-Za-z0-9_]*)*", name):
        raise SystemExit("invalid schema module: " + name)
    if not (source / (name.replace(".", "/") + ".hs")).is_file():
        raise SystemExit("missing generated source: " + name)
if args.check:
    present = {".".join(path.relative_to(source).with_suffix("").parts)
               for path in source.rglob("*.hs")}
    if present != set(modules):
        raise SystemExit("unregistered schema source files: " + repr(sorted(present - set(modules))))
cabal = root / "stepladder.cabal"
original = cabal.read_text()
section = original.index("library\n" if args.schema == "step" else "library " + args.schema + "\n")
start = original.index("  exposed-modules:", section)
end = original.index("  other-modules:" if args.schema == "step" else "  build-depends:", start)
if args.schema == "step":
    # Handwritten main-library modules live in src, not in the generated tree.
    registered = re.findall(r"Stepladder(?:\.[A-Z][A-Za-z0-9_]*)*", original[start:end])
    modules += [name for name in registered
                if (root / "src" / (name.replace(".", "/") + ".hs")).is_file()
                and name not in modules]
replacement = "  exposed-modules:\n    " + ",\n    ".join(modules) + "\n"
updated = original[:start] + replacement + original[end:]
if args.check:
    if updated != original:
        raise SystemExit("Cabal registration differs from generated inventory")
else:
    cabal.write_text(updated)
print(args.schema, len(modules), "registered modules", "verified" if args.check else "updated")
