# Adapt only the old tests' observations to the new one-closure map and positional patterns.
from pathlib import Path
import sys,re
s=Path(sys.argv[1]).read_text()
s=s.replace('import Stepladder.AP214.Model (Entity(..))','''#ifndef NATIVE_STOCK
import qualified Slots
import GHC.Exts (Any)
import Unsafe.Coerce (unsafeCoerce)
#endif
import Data.Primitive.SmallArray (SmallArray)''')
s=s.replace('load :: [B.ByteString]', '''-- Test-only materialized view. This is never imported by the loader.
data Observation where
  Simple :: Simple.Entity a -> a -> Observation
  External :: SmallArray (C.Component Parts.Tag) -> Observation
observe :: Model.Entity -> Observation
#ifdef NATIVE_STOCK
observe (Model.Simple tag value) = Simple tag value
observe (Model.External parts) = External parts
#else
data ComplexRecord = ComplexRecord !Domain.Stamp !(SmallArray (C.Component Parts.Tag))
observe x = case Slots.stamp (unsafeCoerce x :: Any) of
  Domain.Named t -> Simple t (unsafeCoerce x)
  Domain.Complex -> case unsafeCoerce x of ComplexRecord _ parts -> External parts
#endif
observed key table = fmap observe (Map.lookup key table)

load :: [B.ByteString]''')
s=s.replace('Map.lookup ', 'observed ').replace('fmap observe (observed key table)','fmap observe (Map.lookup key table)')
for x in ('point','absent','empty'):
    s=s.replace('Simple.IsCartesianPoint '+x+')','Simple.IsCartesianPoint (Domain.CartesianPoint '+x+'Name '+x+'Coordinates))')
    s=s.replace(x+'.name',x+'Name').replace(x+'.coordinates',x+'Coordinates')
s=s.replace('Simple.IsEdge edge)', 'Simple.IsEdge (Domain.Edge edgeName edgeStart edgeEnd))').replace('edge.name','edgeName').replace('edge.edgeStart','edgeStart').replace('edge.edgeEnd','edgeEnd')
assert s.count('observed ')==11 and s.count('Simple.IsCartesianPoint (Domain.CartesianPoint')==5
assert s.count("  paths <- getArgs") == 1
s=s.replace("  paths <- getArgs", '  supplied <- getArgs\n  let paths = if null supplied then ["test/corpus/voron-manta.step"] else supplied')
old = """case R.decodeComplexChunks (C.decode Parts.withComponent Parts.decode)
          [B.take split invalid, B.empty, B.drop split invalid] of"""
new = """case load [fst (B.breakSubstring "DATA;" source) <> "DATA;#1=",
          B.take split invalid, B.empty, B.drop split invalid,
          ";ENDSEC;END-ISO-10303-21;"] of"""
assert s.count(old) == 1
s = s.replace(old, new)
print(s)
