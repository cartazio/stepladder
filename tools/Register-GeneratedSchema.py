# Author: Carter Schonwald
"""Check generated schema registration. Never modify the Cabal package description."""
import argparse
import re
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("schema", choices=["step", "ap203", "ap214", "ap242"])
parser.add_argument("--source-dir", type=Path, help="Cabal-owned generated source directory")
args = parser.parse_args()
root = Path(__file__).resolve().parent.parent
prefix = "Stepladder" if args.schema == "step" else "Stepladder." + args.schema.upper()
source = args.source_dir if args.source_dir is not None else root / ("schema-" + args.schema)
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
present = {".".join(path.relative_to(source).with_suffix("").parts)
           for path in source.rglob("*.hs")}
if args.schema == "step":
    present -= {"Paths_stepladder", "PackageInfo_stepladder"}
if present != set(modules):
    raise SystemExit("unregistered schema source files: " + repr(sorted(present - set(modules))))
cabal = root / "stepladder.cabal"
original = cabal.read_text()
section = original.index("library\n" if args.schema == "step" else "library " + args.schema + "\n")

def field_bounds(text, field):
    start = text.index("  " + field + ":", section)
    end = text.find("\n", start) + 1
    while end < len(text) and text.startswith("    ", end):
        end = text.find("\n", end) + 1
    return start, end

def field_modules(text, field):
    start, end = field_bounds(text, field)
    return text[start:end].split(":", 1)[1].replace(",", " ").split()

if args.schema == "step":
    public = (source / "Stepladder.exposed-modules").read_text().splitlines()
    private = (source / "Stepladder.other-modules").read_text().splitlines()
    if len(public) != len(set(public)) or len(private) != len(set(private)):
        raise SystemExit("duplicate visibility registration")
    if set(public) & set(private) or set(public) | set(private) != set(modules):
        raise SystemExit("public/private inventories must partition generated modules")
    def handwritten(field):
        return [name for name in field_modules(original, field)
                if (root / "src" / (name.replace(".", "/") + ".hs")).is_file()]
    expected = {
        "exposed-modules": public + handwritten("exposed-modules"),
        "other-modules": private + handwritten("other-modules"),
        "autogen-modules": modules,
    }
else:
    expected = {"exposed-modules": modules}
for field, names in expected.items():
    if field_modules(original, field) != names:
        raise SystemExit("Cabal " + field + " differs from generated inventory")
print(args.schema, len(modules), "registered modules verified")
if args.schema == "step":
    print(len(public), "generated public modules;", len(private), "generated private modules")
