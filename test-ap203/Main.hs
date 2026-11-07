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
import System.Environment (getArgs)
import qualified Data.Text.Encoding as Text
import qualified Stepladder.Reader as Raw
import qualified Stepladder.Codec as Raw
import qualified Stepladder.Types as Raw
import qualified Stepladder.AP203 as Domain
import qualified Stepladder.AP203.Dispatch as Simple
import qualified Stepladder.AP203.RecordDispatch as External
import qualified Stepladder.Model.Encoder as E
import qualified Stepladder.Model.Header as H
import qualified Stepladder.Model.Stream as Stream
import Stepladder.Model.Types (Ref(..))

data Entity where
  Simple :: !(Simple.Entity a) -> !a -> Entity
  External :: !External.Value -> Entity

load :: [B.ByteString] -> Either String (H.Header, Map.Map Int64 Entity)
load chunks = either (Left . show) Right $
  Stream.foldExchangeWithRecords Simple.withEntity Simple.eventDecoder External.decode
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
        External value -> External.encode value) <> E.symbol ";"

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
        "ENDSEC;END-ISO-10303-21;"
  forM_ [0 .. B.length source] $ \split -> do
    model@(_, entities) <- either fail pure (load [B.take split source, B.empty, B.drop split source])
    unless (Map.keys entities == [1,2,3,6]) (fail "AP203 identities changed")
    case Map.lookup 1 entities of
      Just (Simple Simple.IsCartesianPoint point) ->
        unless (point.name == Domain.Label "origin" &&
                primArrayToList point.coordinates == map Domain.LengthMeasure [1,2,3])
          (fail "AP203 point fields changed")
      _ -> fail "AP203 simple dispatch selected the wrong entity"
    case Map.lookup 2 entities of
      Just (External (External.Value External.IsOrientedEdge edge)) ->
        unless (edge.name == Domain.Label "edge" && edge.edgeElement == Ref 3 && not edge.orientation)
          (fail "AP203 oriented edge fields changed")
      _ -> fail "AP203 complex dispatch selected the wrong entity"
    case (Map.lookup 3 entities, Map.lookup 6 entities) of
      (Just (Simple Simple.IsEdge edge), Just (External (External.Value External.IsNamedUnit unit))) ->
        unless (edge.name == Domain.Label "base" && edge.edgeStart == Ref 4 && edge.edgeEnd == Ref 5 &&
                unit.dimensions == Ref 7)
          (fail "AP203 references changed across simple/complex construction")
      _ -> fail "AP203 base entity dispatch selected the wrong type"
    let output = save model
    restored <- either fail pure (load (map B.singleton (B.unpack output)))
    unless (save restored == output) (fail "AP203 semantic exchange roundtrip changed")
  putStrLn "AP203 full named universe compiled; mixed typed exchange read/write passed"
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
