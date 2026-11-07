{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE OverloadedRecordDot #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (unless)
import qualified Data.ByteString.Short as Short
import Data.Primitive.PrimArray (primArrayToList)
import qualified Data.Vector.Unboxed as U
import Foreign.Marshal.Alloc (alloca)
import Foreign.Storable (peek, poke, sizeOf)
import qualified Stepladder.AP242 as Model
import qualified Stepladder.AP242.Decode as Read
import qualified Stepladder.Model.Decoder as D
import Stepladder.Model.Types

main :: IO ()
main = do
  point <- decoded Read.decodeCartesianPoint "('point',(1.,-2.,3.5))"
  unless (point.name == Model.Label "point" &&
      primArrayToList point.coordinates == map Model.LengthMeasure [1,-2,3.5])
    (fail "Cartesian point did not construct semantic numeric fields")
  curve <- decoded Read.decodeBSplineCurveWithKnots
    "('curve',3,(#11,#12,#13,#14),.UNSPECIFIED.,.F.,.U.,(4,4),(0.,1.),.UNSPECIFIED.)"
  unless (curve.degree == 3 && primArrayToList curve.controlPointsList == map Ref [11,12,13,14]
      && primArrayToList curve.knotMultiplicities == [4,4]
      && primArrayToList curve.knots == map Model.ParameterValue [0,1]
      && curve.closedCurve == FalseValue && curve.selfIntersect == UnknownValue)
    (fail "spline fields, reference packing or logical values differ")
  measure <- decoded Read.decodeMeasureValue "LENGTH_MEASURE(1.25)"
  unless (measure == Model.MeasureValueLengthMeasure (Model.LengthMeasure 1.25))
    (fail "SELECT lost numeric semantic alternative")
  case D.decodeBytes Read.decodeMeasureValue "#123" of
    Left _ -> pure ()
    Right _ -> fail "numeric-only SELECT accepted an entity reference"
  occurrence <- decoded Read.decodeNextAssemblyUsageOccurrence "('id','motor',$,#5,#7,$)"
  unless (occurrence.relatingProductDefinition == Model.ProductDefinitionOrReferenceReference (Ref 5)
      && occurrence.relatedProductDefinition == Model.ProductDefinitionOrReferenceReference (Ref 7))
    (fail "assembly occurrence source/target identities differ")
  -- KINEMATIC_PAIR redeclares only ITEM_DEFINED_TRANSFORMATION.NAME as DERIVE.
  -- The inherited representation-item NAME remains supplied.
  pair <- decoded Read.decodeKinematicPair "('pair',*,$,#1,#2,#3)"
  unless (pair.name == Model.Label "pair" && pair.joint == Ref 3)
    (fail "derived redeclaration shifted constructor parameters")
  ranged <- decoded Read.decodeLowOrderKinematicPairWithRange
    "('ranged',*,$,#1,#2,#3,.T.,.F.,.T.,.F.,.T.,.F.,0.,1.,2.,3.,4.,5.,6.,7.,8.,9.,10.,11.)"
  unless (ranged.lowOrderKinematicPair.name == Model.Label "ranged" &&
      ranged.lowOrderKinematicPair.joint == Ref 3 &&
      ranged.lowerLimitActualRotationX == Just (Model.PlaneAngleMeasure 0) &&
      ranged.upperLimitActualTranslationZ == Just (Model.LengthMeasure 11))
    (fail "static parent grouping changed wire order or range fields")
  case D.decodeBytes Read.decodeKinematicPair "('pair','wrong',$,#1,#2,#3)" of
    Left _ -> pure ()
    Right _ -> fail "supplied value accepted in a computed parameter position"
  case D.decodeBytes Read.decodeCartesianPoint "('point',(1.,2.)) trailing" of
    Left _ -> pure ()
    Right _ -> fail "constructor decoder silently accepted trailing input"
  integer <- decoded D.number "9007199254740993"
  unless (integer == IntegralNumber 9007199254740993) (fail "NUMBER lost exact Int64 value")
  bits <- decoded D.binary "\"31\""
  unless (bits == Binary 1 (Short.pack [1])) (fail "binary bit length or packing differs")
  case D.decodeBytes D.binary "\"3A\"" of
    Left _ -> pure ()
    Right _ -> fail "binary accepted nonzero unused bits"
  let lengths = map Model.LengthMeasure [1,-2,3.5]
      references = map Ref [11,12,13] :: [Ref Model.CartesianPoint]
  unless (U.toList (U.fromList lengths) == lengths &&
      U.toList (U.fromList references) == references &&
      sizeOf (Model.LengthMeasure 1) == 8 && sizeOf (Ref 1 :: Ref Model.CartesianPoint) == 8)
    (fail "numeric/reference fixed storage differs")
  alloca $ \pointer -> do
    poke pointer (Model.LengthMeasure 3.5)
    value <- peek pointer
    unless (value == Model.LengthMeasure 3.5) (fail "Storable measure round trip differs")
  putStrLn "AP242 constructors: numeric points, spline fields, typed SELECT, assembly identities, derived slots and packed storage passed"
  where
    decoded decoder source = either (fail . show) pure (D.decodeBytes decoder source)
