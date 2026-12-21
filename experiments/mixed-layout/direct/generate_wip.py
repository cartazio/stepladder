"""Generate typed WIP payloads and their native-rendered constructor calls.

This consumes the same pinned schema output as generate.py. References are
identities, not embedded values: pendingness never propagates through M.Ref.
"""
from dataclasses import dataclass
from pathlib import Path
import hashlib
import json
import re
from string import Template


@dataclass(frozen=True)
class Ty:
    name: str
    args: tuple = ()


def parse_type(source):
    tokens = re.findall(r"[A-Za-z_][\w.]*|[()]", source)
    assert "".join(tokens) == re.sub(r"\s", "", source), source
    position = 0

    def atom():
        nonlocal position
        token = tokens[position]
        position += 1
        if token == "(":
            result = application()
            assert tokens[position] == ")", source
            position += 1
            return result
        assert token != ")", source
        return Ty(token)

    def application():
        first = atom()
        args = []
        while position < len(tokens) and tokens[position] != ")":
            args.append(atom())
        assert not (first.args and args), source
        return Ty(first.name, first.args + tuple(args))

    result = application()
    assert position == len(tokens), source
    return result


def show_type(t):
    return t.name + "".join(" (" + show_type(a) + ")" for a in t.args)


@dataclass
class Definition:
    name: str
    kind: str
    constructors: list
    namespace: str = "Domain"


def record_fields(body):
    return [(name, parse_type(ty)) for name, ty in re.findall(
        r"[,{]\s*(\w+)\s*::[^\n]*?!\((.*)\)", body)]


def emit_wip(stock: Path, out: Path):
    source = (stock / "AP214.hs").read_text()
    components = (stock / "AP214/Components.hs").read_text()
    definitions = {}
    for name, body in re.findall(r"^newtype (\w+) = \1 \((.*)\)$", source, re.M):
        definitions[name] = Definition(name, "alias", [(name, [("value", parse_type(body))])])
    for name, body in re.findall(r"^data (\w+)\n((?:  [^\n]*\n)+)", source, re.M):
        constructors = []
        for ctor, payload in re.findall(r"^  [=|] (\w+)([^\n]*)$", body, re.M):
            fields = [] if not payload else [("value", parse_type(payload.strip()[2:-1]))]
            assert not payload or payload.strip().startswith("!("), (name, payload)
            constructors.append((ctor, fields))
        assert constructors, name
        definitions[name] = Definition(name, "sum", constructors)
    records = re.findall(r"^-- (\w+)\ndata (\w+) = \2(.*?)(?=\n\n|\Z)", source, re.M | re.S)
    assert len(records) == 915
    for _, name, body in records:
        definitions[name] = Definition(name, "record", [(name, record_fields(body))])
    expected = set(re.findall(r"^(?:data|newtype) (\w+)(?![\w.])", source, re.M)) - {"instance"}
    assert expected == definitions.keys(), (expected - definitions.keys(), definitions.keys() - expected)

    # Components contain only the fields introduced by that EXPRESS entity.
    component_records = re.findall(r"^data (Fields\w+) = \1(.*?)(?=\n\n|\Z)", components, re.M | re.S)
    assert len(component_records) == 915
    for name, body in component_records:
        definitions[name] = Definition(name, "record", [(name, record_fields(body))], "Parts")

    # Header declarations are small, concrete dependencies of the actual loader.
    # Read their field names/types rather than maintaining a handwritten copy.
    header_path = Path(__file__).resolve().parents[3] / "src/Stepladder/Model/Header.hs"
    header = header_path.read_text()
    for name, body in re.findall(r"^data (\w+) = \1\n(.*?)(?=\n\n|\Z)", header, re.M | re.S):
        fields = [(n, parse_type(t.strip("()"))) for n, t in re.findall(
            r"[,{]\s*(\w+)\s*::\s*!([^\n]+)", body)]
        fields = [(n, qualify_header(t)) for n, t in fields]
        definitions[name] = Definition(name, "record", [(name, fields)], "H")
    definitions["FileSchema"] = Definition("FileSchema", "alias", [("FileSchema", [
        ("schemaIdentifiers", Ty("S.SmallArray", (Ty("T.Text"),)))])], "H")
    assert {"FileDescription", "FileName", "FileSchema", "Header"} <= definitions.keys()

    def local_name(t):
        return t.name.removeprefix("Domain.")

    pending = set()

    def needs(t):
        if t.name == "M.Ref":
            return False
        if t.name in ("M.TextValue", "T.Text"):
            return True
        return local_name(t) in pending or any(needs(a) for a in t.args)

    while True:
        more = {name for name, d in definitions.items()
                if any(needs(t) for _, fs in d.constructors for _, t in fs)}
        if more <= pending:
            break
        pending |= more

    def rendered(t):
        name = local_name(t)
        qualified = definitions[name].namespace + "." + name if name in definitions else t.name
        return Ty(qualified, tuple(rendered(a) for a in t.args))

    def wip(t):
        if t.name == "M.Ref":
            return rendered(t)
        if t.name == "M.TextValue":
            return Ty("Span.TextValueSpan")
        if t.name == "T.Text":
            return Ty("Span.TextSpan")
        if t.name == "A.PrimArray":
            assert not needs(t), show_type(t)
        name = local_name(t)
        if name in definitions:
            return Ty("Wip" + name) if name in pending else rendered(t)
        return Ty(t.name, tuple(wip(a) for a in t.args))

    helpers = {}

    def render(t, variable):
        if not needs(t):
            return variable
        if t.name == "M.TextValue":
            return "Span.renderTextValue strings " + variable
        if t.name == "T.Text":
            return "Span.renderText strings " + variable
        name = local_name(t)
        if name in definitions:
            return "render" + name + " strings " + variable
        if t.name == "P.Maybe":
            [a] = t.args
            return "case " + variable + " of { Nothing -> Nothing; Just present -> Just (" + render(a, "present") + ") }"
        if t.name == "C.Field":
            [a] = t.args
            return "case " + variable + " of { C.Derived -> C.Derived; C.Supplied supplied -> C.Supplied (" + render(a, "supplied") + ") }"
        if t.name == "S.SmallArray":
            [a] = t.args
            if a not in helpers:
                helpers[a] = "renderArray" + str(len(helpers))
            return helpers[a] + " strings " + variable
        raise AssertionError(("unhandled pending type", show_type(t)))

    lines = ["""{-# LANGUAGE BangPatterns, DuplicateRecordFields, NoFieldSelectors #-}
-- Generated alongside the immutable native representation; edit generate_wip.py.
module Stepladder.AP214.Wip where

import Prelude
import Control.Monad.ST (runST)
import qualified Data.Int as I
import qualified Data.Primitive.PrimArray as A
import qualified Data.Primitive.SmallArray as S
import qualified Data.Text as T
import qualified Prelude as P
import qualified Stepladder.AP214 as Domain
import qualified Stepladder.AP214.Components as Parts
import qualified Stepladder.Model.Component as C
import qualified Stepladder.Model.Header as H
import qualified Stepladder.Model.Types as M
import qualified Stepladder.Internal.PDA.Spans as Span
"""]
    census = []
    for name, d in definitions.items():
        final = d.namespace + "." + name
        if name not in pending:
            lines += ["type Wip" + name + " = " + final,
                      "render" + name + " :: Span.RenderedStrings -> Wip" + name + " -> " + final,
                      "render" + name + " _ value = value\n"]
            continue
        declaration = "newtype" if d.kind == "alias" else "data"
        lines.append(declaration + " Wip" + name)
        for i, (ctor, fs) in enumerate(d.constructors):
            lines.append(("  = " if i == 0 else "  | ") + "Wip" + ctor)
            for j, (field, ty) in enumerate(fs):
                # Field labels are preserved for records; sums/aliases receive
                # constructor-specific labels rather than positional fields.
                label = field if d.kind == "record" else ctor[0].lower() + ctor[1:] + "Value"
                strict = "" if d.kind == "alias" else "!"
                lines.append(("      { " if j == 0 else "      , ") + label + " :: " + strict + "(" + show_type(wip(ty)) + ")")
            if fs:
                lines.append("      }")
        lines += ["", "render" + name + " :: Span.RenderedStrings -> Wip" + name + " -> " + final]
        for ctor, fs in d.constructors:
            variables = ["field_" + n for n, _ in fs]
            args = " ".join(variables)
            used = any(needs(t) for _, t in fs)
            lhs = "render" + name + (" strings " if used else " _ ") + "(Wip" + ctor + (" " + args if args else "") + ") ="
            rhs = d.namespace + "." + ctor + "".join(" (" + render(t, v) + ")" for (_, t), v in zip(fs, variables))
            lines += [lhs, "  " + rhs]
        lines.append("")
        census.append({"type": name, "namespace": d.namespace,
                       "constructors": [{"name": c, "fields": [{"name": f,
                           "wip": show_type(wip(t)), "rendered": show_type(rendered(t))}
                           for f, t in fs]} for c, fs in d.constructors]})

    # The helper universe is determined by pending SmallArray element types.
    # Each helper calls a known element renderer; no partially applied renderer
    # is installed in an aggregate or parser continuation.
    emitted = set()
    while len(emitted) != len(helpers):
        for ty, helper in list(helpers.items()):
            if ty in emitted:
                continue
            emitted.add(ty)
            body = render(ty, "(S.indexSmallArray source index)")
            lines.append(Template("""$helper :: Span.RenderedStrings -> S.SmallArray ($wip) -> S.SmallArray ($rendered)
$helper strings source = runST $$ do
  let !count = S.sizeofSmallArray source
  target <- S.newSmallArray count (error "unwritten WIP render slot")
  let fill !index
        | index == count = S.unsafeFreezeSmallArray target
        | otherwise = do
            let !value = $body
            S.writeSmallArray target index value
            fill (index + 1)
  fill 0
""").substitute(helper=helper, wip=show_type(wip(ty)), rendered=show_type(rendered(ty)), body=body))

    destination = out / "pda/Stepladder/AP214/Wip.hs"
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text("\n".join(lines) + "\n")
    (out / "wip-types.json").write_text(json.dumps({
        "schema_sha3_256": hashlib.sha3_256(source.encode()).hexdigest(),
        "component_sha3_256": hashlib.sha3_256(components.encode()).hexdigest(),
        "total_named_types": len(definitions), "pending_types": len(pending),
        "already_rendered_types": sorted(definitions.keys() - pending),
        "pending": census,
    }, indent=2) + "\n")

    from generate_builders import emit_builders
    emit_builders(stock, out, definitions, pending, wip, show_type)


def qualify_header(t):
    return Ty({"Text": "T.Text", "SmallArray": "S.SmallArray"}.get(t.name, t.name),
              tuple(qualify_header(a) for a in t.args))
