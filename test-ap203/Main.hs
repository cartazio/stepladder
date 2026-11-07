{-# LANGUAGE GADTs, OverloadedStrings, OverloadedRecordDot #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString as B
import qualified Data.ByteString.Builder as Builder
import qualified Data.ByteString.Lazy as Lazy
import Data.Int (Int64)
import Data.Foldable (toList)
import Data.List.NonEmpty (NonEmpty(..))
import qualified Data.Map.Strict as Map
import Data.Primitive.PrimArray (primArrayToList)
import Data.Primitive.SmallArray (SmallArray, sizeofSmallArray)
import System.Environment (getArgs)
import qualified Data.Text.Encoding as Text
import qualified Stepladder.Reader as Raw
import qualified Stepladder.Codec as Raw
import qualified Stepladder.Types as Raw
import qualified Stepladder.AP203 as Domain
import qualified Stepladder.AP203.Dispatch as Simple
import qualified Stepladder.AP203.Components as Parts
import qualified Stepladder.Model.Component as C
import qualified Stepladder.Model.Encoder as E
import qualified Stepladder.Model.Header as H
import qualified Stepladder.Model.Stream as Stream
import qualified Stepladder.Model.RecordDecoder as R
import Stepladder.Model.Types (Ref(..))

data Entity where
  Simple :: !(Simple.Entity a) -> !a -> Entity
  External :: !(SmallArray (C.Component Parts.Tag)) -> Entity

load :: [B.ByteString] -> Either String (H.Header, Map.Map Int64 Entity)
load chunks = either (Left . show) Right $
  Stream.foldExchangeWithRecords Simple.withEntity Simple.eventDecoder (C.decode Parts.withComponent Parts.decode)
    (\entities identity tag value -> Map.insert identity (Simple tag value) entities)
    (\entities identity value -> Map.insert identity (External value) entities) Map.empty chunks

save :: (H.Header, Map.Map Int64 Entity) -> B.ByteString
save (header, entities) = Lazy.toStrict $ Builder.toLazyByteString $
  E.symbol "ISO-10303-21;" <> H.encodeHeader header <> E.symbol "DATA;" <>
  Map.foldMapWithKey record entities <> E.symbol "ENDSEC;END-ISO-10303-21;"
  where
    record identity entity = E.symbol "#" <> E.integer64 identity <> E.symbol "=" <>
      (case entity of
        Simple tag value -> Simple.encodeRecord tag value
        External value -> C.encode Parts.encode value) <> E.symbol ";"

-- Diagnostic-only isolation after a real load fails. Generic parsing and
-- re-encoding here locate a reproducing entity; they are not a loading fallback.
locateFailure :: B.ByteString -> IO ()
locateFailure bytes = case Raw.readStepBytes bytes of
  Left problem -> putStrLn ("diagnostic syntax read failed: " ++ show problem)
  Right exchange -> search exchange
    [(section, entity) | section <- toList exchange.dataSections, entity <- Raw.sectionEntities section]
  where
    search _ [] = putStrLn "failure did not reproduce on isolated re-encoded entities"
    search exchange ((section, entity):rest) =
      let isolated = exchange { Raw.dataSections = section { Raw.sectionEntities = [entity] } :| [] }
      in case load [Text.encodeUtf8 (Raw.writeStep isolated)] of
        Right _ -> search exchange rest
        Left problem -> putStrLn ("isolated " ++ show entity.entityId ++ " " ++
          show (map Raw.recordName (toList entity.entityRecords)) ++ ": " ++ problem)

main :: IO ()
main = do
  let source = "ISO-10303-21;HEADER;FILE_DESCRIPTION(('AP203 construction'),'2;1');" <>
        "FILE_NAME('model','2026-11-07',('Carter'),(''),'stepladder','','');" <>
        "FILE_SCHEMA(('CONFIG_CONTROL_DESIGN'));ENDSEC;DATA;" <>
        "#1=CARTESIAN_POINT('origin',(1.,2.,3.));" <>
        "#2=(EDGE(*,*)ORIENTED_EDGE(#3,.F.)REPRESENTATION_ITEM('edge')TOPOLOGICAL_REPRESENTATION_ITEM());" <>
        "#3=EDGE('base',#4,#5);#6=(NAMED_UNIT(#7));" <>
        "#8=(LENGTH_UNIT()NAMED_UNIT(*)SI_UNIT(.MILLI.,.METRE.));" <>
        "#9=(BOUNDED_CURVE()B_SPLINE_CURVE(2,(#1,#1,#1),.UNSPECIFIED.,.F.,.F.)" <>
        "B_SPLINE_CURVE_WITH_KNOTS((3,3),(0.,1.),.UNSPECIFIED.)CURVE()" <>
        "GEOMETRIC_REPRESENTATION_ITEM()RATIONAL_B_SPLINE_CURVE((1.,2.,1.))REPRESENTATION_ITEM('spline'));" <>
        "ENDSEC;END-ISO-10303-21;"
  forM_ [0 .. B.length source] $ \split -> do
    model@(_, entities) <- either fail pure (load [B.take split source, B.empty, B.drop split source])
    unless (Map.keys entities == [1,2,3,6,8,9]) (fail "AP203 identities changed")
    case Map.lookup 1 entities of
      Just (Simple Simple.IsCartesianPoint point) ->
        unless (point.name == Domain.Label "origin" &&
                primArrayToList point.coordinates == map Domain.LengthMeasure [1,2,3])
          (fail "AP203 point fields changed")
      _ -> fail "AP203 simple dispatch selected the wrong entity"
    case Map.lookup 2 entities of
      Just (External parts) -> case (C.lookupComponent Parts.IsOrientedEdge parts,
          C.lookupComponent Parts.IsRepresentationItem parts, C.lookupComponent Parts.IsEdge parts) of
        (Just edge, Just item, Just endpoints) ->
          unless (item.name == Domain.Label "edge" && edge.edgeElement == Ref 3 && not edge.orientation &&
                  endpoints.edgeStart == C.Derived && endpoints.edgeEnd == C.Derived)
            (fail "AP203 oriented edge fields changed")
        _ -> fail "AP203 oriented edge lost component membership"
      _ -> fail "AP203 complex dispatch selected the wrong entity"
    case (Map.lookup 3 entities, Map.lookup 6 entities) of
      (Just (Simple Simple.IsEdge edge), Just (External parts)) -> case C.lookupComponent Parts.IsNamedUnit parts of
        Just unit -> unless (edge.name == Domain.Label "base" && edge.edgeStart == Ref 4 && edge.edgeEnd == Ref 5 &&
                unit.dimensions == C.Supplied (Ref 7))
          (fail "AP203 references changed across simple/complex construction")
        _ -> fail "AP203 base unit lost component membership"
      _ -> fail "AP203 base entity dispatch selected the wrong type"
    case Map.lookup 8 entities of
      Just (External parts) -> case (C.lookupComponent Parts.IsNamedUnit parts, C.lookupComponent Parts.IsSiUnit parts) of
        (Just unit, Just si) -> unless (sizeofSmallArray parts == 3 && unit.dimensions == C.Derived &&
            si.prefix == Just Domain.SiPrefixMilli && si.name == Domain.SiUnitNameMetre)
          (fail "AP203 SI length intersection lost shared fields")
        _ -> fail "AP203 SI length intersection lost component membership"
      _ -> fail "AP203 SI length intersection was not constructed"
    case Map.lookup 9 entities of
      Just (External parts) -> case (C.lookupComponent Parts.IsBSplineCurve parts,
          C.lookupComponent Parts.IsBSplineCurveWithKnots parts,
          C.lookupComponent Parts.IsRationalBSplineCurve parts) of
        (Just curve, Just knots, Just rational) ->
          unless (sizeofSmallArray parts == 7 && curve.degree == 2 &&
            primArrayToList curve.controlPointsList == [Ref 1, Ref 1, Ref 1] &&
            primArrayToList knots.knotMultiplicities == [3,3] &&
            primArrayToList knots.knots == map Domain.ParameterValue [0,1] &&
            primArrayToList rational.weightsData == [1,2,1])
            (fail "AP203 component buffer growth changed packed spline fields")
        _ -> fail "AP203 spline lost component membership"
      _ -> fail "AP203 spline intersection was not constructed"
    let output = save model
    restored <- either fail pure (load (map B.singleton (B.unpack output)))
    unless (save restored == output) (fail "AP203 semantic exchange roundtrip changed")
  forM_ ["()", "(LENGTH_UNIT()LENGTH_UNIT())", "(SI_UNIT($,.METRE.)NAMED_UNIT(*))",
          "(UNKNOWN_COMPONENT())", "(LENGTH_UNIT(1))", "(SI_UNIT($))"] $ \invalid ->
    forM_ [0 .. B.length invalid] $ \split ->
      case R.decodeComplexChunks (C.decode Parts.withComponent Parts.decode)
          [B.take split invalid, B.empty, B.drop split invalid] of
        Left _ -> pure ()
        Right _ -> fail ("accepted malformed external components: " ++ show invalid)
  putStrLn "AP203 typed simple/composite exchange read/write and malformed component tests passed"
  -- Optional real-file probes perform full typed construction or report the
  -- first unsupported entity. They never skip entities to manufacture success.
  arguments <- getArgs
  let (diagnose, paths) = case arguments of
        "--diagnose" : rest -> (True, rest)
        _ -> (False, arguments)
  forM_ paths $ \path -> do
    bytes <- B.readFile path
    model <- case load [bytes] of
      Right value -> pure value
      Left problem -> do
        if diagnose then locateFailure bytes else pure ()
        fail (path ++ ": " ++ problem)
    let output = save model
    restored <- either fail pure (load [output])
    unless (save restored == output) (fail (path ++ ": semantic roundtrip changed"))
    putStrLn (path ++ ": " ++ show (Map.size (snd model)) ++ " typed entities roundtripped")
