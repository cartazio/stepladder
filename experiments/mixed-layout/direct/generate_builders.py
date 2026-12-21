"""Schema-shaped construction from indexed spans; no stored decoder functions."""
import json
import re
from string import Template


def strip(source):
    source = source.strip()
    while source.startswith("(") and source.endswith(")"):
        depth = 0
        for i, char in enumerate(source):
            depth += (char == "(") - (char == ")")
            if depth == 0:
                break
        if i != len(source) - 1:
            break
        source = source[1:-1].strip()
    return source


def emit_builders(stock, out, definitions, pending, wip, show_type):
    events = (stock / "AP214/Events.hs").read_text()
    components = (stock / "AP214/Components.hs").read_text()
    blocks = dict(re.findall(r"^decode(\w+) :: [^\n]+\ndecode\1 = (.*?)(?=\ndecode\w+ ::|\Z)", events, re.M | re.S))
    assert len(blocks) == 2022
    lines = ["""{-# LANGUAGE BangPatterns, OverloadedStrings, GADTs, TypeFamilies #-}
{-# LANGUAGE DuplicateRecordFields, NoFieldSelectors #-}
-- Generated from the same schema declarations and decoder definitions as Wip.
module Stepladder.AP214.IndexedBuild where
import Prelude
import Control.Monad.Trans.Class (lift)
import qualified Data.ByteString as Bytes
import qualified Data.Primitive.PrimArray as A
import qualified Data.Primitive.SmallArray as S
import qualified Data.Int as I
import qualified Data.Map.Strict as Map
import qualified Data.Text as T
import qualified Prelude as P
import qualified Stepladder.AP214 as Domain
import qualified Stepladder.AP214.Components as Parts
import qualified Stepladder.AP214.Model as Native
import qualified Stepladder.AP214.Wip as W
import qualified Stepladder.Model.Component as C
import qualified Stepladder.Model.Header as H
import qualified Stepladder.Model.Types as M
import qualified Stepladder.Internal.PDA.Build as B
import qualified Stepladder.Internal.PDA.String as Text
import qualified Stepladder.Internal.PDA.Spans as Span
"""]
    helpers = {}

    def ty(t):
        return re.sub(r"(?<![\w.])(Wip\w+)", r"W.\1", show_type(wip(t)))

    def constructor(name, ctor=None):
        return ("W.Wip" if name in pending else definitions[name].namespace + ".") + (ctor or name)

    def reader(expression, result):
        expression = strip(expression).replace("Read.decode", "decode")
        if re.fullmatch(r"decode\w+", expression):
            return "build" + expression[6:]
        if expression in {"D.text", "D.textValue"}:
            return "Text." + expression[2:]
        if expression in {"D.real", "D.integer64", "D.integralNumber", "D.reference", "D.logical", "D.boolean", "D.number"}:
            return "B." + expression[2:]
        key = expression, result
        if key not in helpers:
            assert expression.startswith(("D.optional ", "D.derivedOr ", "D.array ", "D.packedArray ")), expression
            helpers[key] = "buildAggregate" + str(len(helpers))
        return helpers[key]

    def record(name, count, body):
        nonlocal lines
        fields = dict(definitions[name].constructors[0][1])
        values = []
        lines.extend(["build" + name + " :: B.Node -> B.Build s W.Wip" + name,
                      "build" + name + " node = do", "  B.arguments " + str(count) + " node"])
        position = 0
        for line in body.splitlines():
            if not line.strip() or line.strip().startswith("pure "):
                continue
            match = re.fullmatch(r"  field_(\w+) <- (.*)", line)
            if match:
                field, expression = match.groups()
                call = reader(expression, fields[field])
                lines.append("  !field_" + field + " <- " + call + " (B.fieldAt " + json.dumps(field) + " " + str(position) + " node)")
                values.append("field_" + field)
            else:
                assert line == '  D.symbol "*"', (name, line)
                lines.append('  B.symbol "*" (B.fieldAt "derived" ' + str(position) + " node)")
            position += 1
        assert position == count and len(values) == len(fields), (name, position, count)
        lines += ["  let !value = " + constructor(name) + " " + " ".join(values), "  pure value", ""]

    for name, definition in definitions.items():
        if definition.namespace != "Domain":
            continue
        body = blocks[name].strip()
        if definition.kind == "record":
            match = re.fullmatch(r"D.arguments (\d+) decode\w+Fields", body)
            assert match, (name, body)
            record(name, int(match[1]), blocks[name + "Fields"].removeprefix("do\n"))
            continue
        lines += ["build" + name + " :: B.Node -> B.Build s W.Wip" + name,
                  "build" + name + " node = do"]
        if definition.kind == "alias":
            match = re.fullmatch(r"Domain.\w+ <\$> (.*)", body)
            assert match, (name, body)
            field_type = definition.constructors[0][1][0][1]
            lines += ["  !field <- " + reader(match[1], field_type) + " node",
                      "  let !value = " + constructor(name) + " field", "  pure value", ""]
        elif body.startswith("D.enumeration "):
            pairs = re.findall(r'\("(\w+)", Domain.(\w+)\)', body)
            assert len(pairs) == len(definition.constructors), name
            lines += ["  value <- B.token node", "  case value of"]
            lines += ['    ".' + wire + '." -> pure ' + constructor(name, ctor) for wire, ctor in pairs]
            lines += ["    _ -> B.failure node " + json.dumps(name), ""]
        else:
            match = re.fullmatch(r'D.select "\w+" \((Nothing|Just \(Domain.(\w+) <\$> D.reference\))\) \(Map.fromList \[(.*)\]\)', body)
            assert match, (name, body)
            alternatives = re.findall(r'\("(\w+)", \(\\value -> Domain.(\w+) \(value\)\) <\$> \((decode\w+)\)\)', match[3])
            # Resolved SELECTs also have one constructor per reference target.
            # Parsing #n deliberately retains the unresolved Reference arm;
            # target-family resolution is not a parsing side effect.
            declared = dict(definition.constructors)
            assert all(ctor in declared and len(declared[ctor]) == 1
                       for _, ctor, _ in alternatives), name
            if match[2]:
                assert declared[match[2]][0][1].name == "M.Ref", name
            assert len(alternatives) == match[3].count('("'), name
            lines += ["  reference <- B.startsWith 35 node", "  if reference then do"]
            if match[2]:
                lines += ["    !value <- B.reference node", "    pure (" + constructor(name, match[2]) + " value)"]
            else:
                lines += ["    B.failure node " + json.dumps(name)]
            lines += ["  else do", "    (label, B.NodeBox valueNode) <- B.namedPayload node", "    case label of"]
            for wire, ctor, decode in alternatives:
                lines += ["      " + json.dumps(wire) + " -> do", "        !value <- build" + decode[6:] + " valueNode",
                          "        pure (" + constructor(name, ctor) + " value)"]
            lines += ["      _ -> B.failure node " + json.dumps(name), ""]

    component_blocks = re.findall(r"^decode Is(\w+) = D.arguments (\d+) \$ do\n(.*?)(?=\ndecode Is|\n\w+ ::|\Z)", components, re.M | re.S)
    assert len(component_blocks) == 915
    for name, count, body in component_blocks:
        record("Fields" + name, int(count), body)

    headers = {
        "FileDescription": ["D.array (D.text)", "D.text"],
        "FileName": ["D.text", "D.text", "D.array (D.text)", "D.array (D.text)", "D.text", "D.text", "D.text"],
        "FileSchema": ["D.array (D.text)"],
    }
    for name, expressions in headers.items():
        fields = definitions[name].constructors[0][1]
        assert len(fields) == len(expressions)
        body = "\n".join("  field_" + field + " <- " + expression for (field, _), expression in zip(fields, expressions))
        record(name, len(fields), body)

    emitted = set()
    while len(emitted) != len(helpers):
        for (expression, result), helper in list(helpers.items()):
            if helper in emitted:
                continue
            emitted.add(helper)
            lines += [helper + " :: B.Node -> B.Build s (" + ty(result) + ")", helper + " node = do"]
            if expression.startswith("D.optional "):
                assert result.name == "P.Maybe", result
                child = reader(expression[len("D.optional "):], result.args[0])
                lines += ["  absent <- B.startsWith 36 node", '  if absent then B.symbol "$" node >> pure Nothing',
                          "  else do", "    !value <- " + child + " node", "    pure (Just value)", ""]
            elif expression.startswith("D.derivedOr "):
                assert result.name == "C.Field", result
                match = re.fullmatch(r"D.derivedOr C.Derived \(C.Supplied <\$> (.*)\)", expression)
                assert match, expression
                child = reader(match[1], result.args[0])
                lines += ["  derived <- B.startsWith 42 node", '  if derived then B.symbol "*" node >> pure C.Derived',
                          "  else do", "    !value <- " + child + " node", "    pure (C.Supplied value)", ""]
            else:
                packed = expression.startswith("D.packedArray ")
                assert result.name == ("A.PrimArray" if packed else "S.SmallArray"), result
                child = reader(expression.split(" ", 1)[1], result.args[0])
                new = "A.newPrimArray count" if packed else 'S.newSmallArray count (error "unwritten aggregate element")'
                write = "A.writePrimArray" if packed else "S.writeSmallArray"
                freeze = "A.unsafeFreezePrimArray" if packed else "S.unsafeFreezeSmallArray"
                lines += ["  entries <- B.elements node", "  let !count = S.sizeofSmallArray entries",
                          "  target <- lift (" + new + ")", "  let fill !index",
                          "        | index == count = lift (" + freeze + " target)",
                          "        | otherwise = case S.indexSmallArray entries index of", "            B.NodeBox entry -> do",
                          "              !value <- " + child + " entry",
                          "              lift (" + write + " target index value)", "              fill (index + 1)", "  fill 0", ""]

    # Staging tags are static GADT witnesses, not saved render-function closures.
    # The final map uses exactly the existing immutable native Entity.
    wire_codes = None
    for space, prefix, tag, wrapper, render, output in [
        ("Domain", "", "Domain.Entity", "PendingEntity", "renderEntity", "Native.Entity"),
        ("Parts", "Fields", "Parts.Tag", "PendingComponent", "renderComponent", "C.Component Parts.Tag"),
    ]:
        names = [name for name, definition in definitions.items()
                 if definition.namespace == space and definition.kind == "record"]
        assert len(names) == 915
        family = "Pending" + space
        lines += ["type family " + family + " a where"]
        lines += ["  " + family + " " + space + "." + name + " = W.Wip" + name for name in names]
        lines += ["data " + wrapper + " where",
                  "  " + wrapper + " :: !(" + tag + " a) -> !(" + family + " a) -> " + wrapper,
                  render + " :: Span.RenderedStrings -> " + wrapper + " -> " + output,
                  render + " strings (" + wrapper + " tag value) = case tag of"]
        for name in names:
            entity = name.removeprefix(prefix) if prefix else name
            rhs = "W.render" + name + " strings value"
            rhs = "Native.fromEntity Domain.Is" + entity + " (" + rhs + ")" if space == "Domain" else "C.Component Parts.Is" + entity + " (" + rhs + ")"
            lines += ["  " + space + ".Is" + entity + " -> " + rhs]
        lookup_source = (stock / "AP214/Dispatch.hs").read_text() if space == "Domain" else components
        pairs = re.findall(r'\("(\w+)", (?:SomeEntity|SomeTag) Is(\w+)\)', lookup_source)
        assert len(pairs) == 915, (space, len(pairs))
        if wire_codes is None:
            wire_codes = {wire: i for i, (wire, _) in enumerate(sorted(pairs))}
            lines += ["recordCodes :: Map.Map Bytes.ByteString Int",
                      "recordCodes = Map.fromDistinctAscList",
                      "  [" + ",".join("(" + json.dumps(wire) + "," + str(i) + ")" for wire, i in wire_codes.items()) + "]"]
        assert set(wire_codes) == {wire for wire, _ in pairs}
        builder = "buildEntity" if space == "Domain" else "buildComponent"
        lines += [builder + " :: Bytes.ByteString -> B.Node -> B.Build s " + wrapper,
                  builder + " label node = case Map.findWithDefault (-1) label recordCodes of"]
        for wire, name in pairs:
            lines += ["  " + str(wire_codes[wire]) + " -> do", "    !value <- build" + prefix + name + " node",
                      "    pure (" + wrapper + " " + space + ".Is" + name + " value)"]
        lines += ["  _ -> B.failure node (\"known " + space + " record: \" ++ show label)", ""]

    destination = out / "pda/Stepladder/AP214/IndexedBuild.hs"
    destination.write_text("\n".join(lines) + "\n")
