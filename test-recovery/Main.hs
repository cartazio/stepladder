{-# LANGUAGE GADTs, OverloadedStrings, OverloadedRecordDot #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (unless, forM_)
import qualified Data.ByteString as B
import qualified Data.ByteString.Builder as Builder
import qualified Data.ByteString.Lazy as Lazy
import qualified Data.List.NonEmpty as NE
import qualified Data.Map.Strict as Map
import qualified Data.Text as Text
import System.Environment (getArgs)
import qualified Stepladder.AP242.Dispatch as Tags
import qualified Stepladder.AP242.Components as Parts
import qualified Stepladder.AP242.ComponentDecode as PartRead
import qualified Stepladder.Model.Schema as S
import qualified Stepladder.Model.Recovery as R
import qualified Stepladder.Model.Decoder as D
import qualified Stepladder.Reader as Raw
import qualified Stepladder.Types as Raw

schema :: S.Schema Tags.Entity Parts.Tag
schema = S.Schema Tags.withEntity Tags.decoder Tags.eventDecoder Tags.encodeRecord
  Parts.withComponent PartRead.decode Parts.decode Parts.encode

context :: R.Context
context = R.Context "recovery regression fixture" "pinned AP242 WG12 N11521; decoding checks only"

checks :: R.Checks Tags.Entity Parts.Tag
checks = R.Checks Tags.fields PartRead.fields

source :: B.ByteString
source = "ISO-10303-21;HEADER;FILE_DESCRIPTION(('test'),'2;1');\n\
  \FILE_NAME('test','',(''),(''),'','',$);\n\
  \FILE_SCHEMA(('AP242_MANAGED_MODEL_BASED_3D_ENGINEERING_MIM_LF'));\n\
  \ENDSEC;DATA;\n\
  \#1=CARTESIAN_POINT('ok',(1.,2.,3.));\n\
  \#2=OVER_RIDING_STYLED_ITEM('bad',(),#1,$);\n\
  \#3=DATUM_REFERENCE_ELEMENT($,$,$,.F.,#1,$);\n\
  \#4=PRESENTATION_STYLE_ASSIGNMENT($);\n\
  \#5=UNKNOWN_ENTITY('keep',123456789012345678901234567890,$,*);\n\
  \#6=CARTESIAN_POINT('later',(4.,5.,6.));\n\
  \#2=UNKNOWN_ENTITY('duplicate');\n\
  \#7=(CARTESIAN_POINT($)REPRESENTATION_ITEM(42));\n\
  \ENDSEC;END-ISO-10303-21;"

save :: R.Model (S.Entity Tags.Entity Parts.Tag) -> B.ByteString
save = Lazy.toStrict . Builder.toLazyByteString . R.encode schema

main :: IO ()
main = do
  case Tags.fields Tags.IsIntLiteral of
    [R.Field _ _ decoder] -> do
      unless (D.decodeBytes decoder "9007199254740993.0" == Right ())
        (fail "recovery field metadata lost exact NUMBER narrowing")
      case D.decodeBytes decoder "1.5" of
        Left _ -> pure ()
        Right () -> fail "recovery field metadata accepted nonintegral NUMBER"
    _ -> fail "recovery field metadata lost inherited field layout"
  raw <- either (fail . show) pure (Raw.readStepBytes source)
  let recovered = R.recover context schema checks raw
      section = NE.head recovered.sections
      entries = concatMap NE.toList (Map.elems section.entities)
      rejected = [bad | R.Rejected bad _ <- entries]
      diagnostics = concat [NE.toList ds | R.Rejected _ ds <- entries]
  unless (length entries == 8 && length rejected == 6) (fail "lost or misclassified entities")
  unless (NE.length (section.entities Map.! Raw.EntityId 2) == 2) (fail "duplicate source ID overwritten")
  unless (length recovered.headerDiagnostics == 1) (fail "missing header diagnostic")
  unless (length diagnostics == 7) (fail "failed to accumulate independent component/record diagnostics")
  let missingRef = [d | R.Rejected e ds <- entries, e.entityId == Raw.EntityId 3, d <- NE.toList ds]
  case missingRef of
    [d] -> do
      unless (d.valuePath == Just [R.Argument 2]) (fail "incorrect missing-reference field path")
      unless (d.actualValue == Just Raw.Omitted && d.actualToken == Just "$") (fail "lost offending input")
      case d.reason of
        R.DecoderFailure _ -> pure ()
        _ -> fail "lost structured decoder failure"
    _ -> fail "missing reference diagnostic absent"
  reloaded <- either (fail . show) pure (Raw.readStepBytes (save recovered))
  let again = R.recover context schema checks reloaded
      rejectedAgain = [e | s <- NE.toList again.sections, es <- Map.elems s.entities, R.Rejected e _ <- NE.toList es]
  unless (Map.fromListWith (++) [(e.entityId,[e]) | e <- rejected] ==
          Map.fromListWith (++) [(e.entityId,[e]) | e <- rejectedAgain]) (fail "generic failed entities changed on save")
  unless (raw.header == reloaded.header) (fail "header absence was rewritten")
  unless (save again == save recovered) (fail "recovery canonical round trip changed")
  let bothBad = Raw.Entity (Raw.EntityId 8)
        (Raw.Record "CARTESIAN_POINT" [Raw.IntegerValue 42,Raw.Aggregate [Raw.Omitted]] NE.:| [])
      two = R.recover context schema checks
        (Raw.StepFile raw.header (Raw.DataSection Nothing [bothBad] NE.:| []))
  case Map.elems (NE.head two.sections).entities of
    [(R.Rejected _ ds NE.:| [])] -> do
      unless (map R.valuePath (NE.toList ds) ==
        [Just [R.Argument 0],Just [R.Argument 1,R.Element 0]])
        (fail "sibling field failures did not accumulate with nested paths")
      unless (map R.attribute (NE.toList ds) ==
        [Just ("REPRESENTATION_ITEM","NAME"),Just ("CARTESIAN_POINT","COORDINATES")])
        (fail "lost EXPRESS attribute provenance")
    _ -> fail "two bad fields were not retained"
  forM_ [(badName,badCoordinates) | badName <- [False,True], badCoordinates <- [False,True]] $ \(badName,badCoordinates) -> do
    let name = if badName then Raw.IntegerValue 42 else Raw.StringValue "point"
        coordinates = Raw.Aggregate [if badCoordinates then Raw.Omitted else Raw.RealValue "1."]
        entity = Raw.Entity (Raw.EntityId 123456789012345678901234567890)
          (Raw.Record "CARTESIAN_POINT" [name,coordinates] NE.:| [])
        file = Raw.StepFile raw.header (Raw.DataSection (Just [Raw.StringValue "first"]) [entity] NE.:|
          [Raw.DataSection Nothing [entity]])
        result = R.recover context schema checks file
        failures = [ds | s <- NE.toList result.sections, es <- Map.elems s.entities, R.Rejected _ ds <- NE.toList es]
        expected = fromEnum badName + fromEnum badCoordinates
    unless (sum (map NE.length failures) == 2 * expected) (fail "field failure subset law")
    saved <- either (fail . show) pure (Raw.readStepBytes (save result))
    unless (map Raw.sectionParameters (NE.toList saved.dataSections) == [Just [Raw.StringValue "first"],Nothing])
      (fail "section scope/parameters lost")
    unless (map (map Raw.entityId . Raw.sectionEntities) (NE.toList saved.dataSections) == replicate 2 [entity.entityId])
      (fail "arbitrary-precision instance ID lost")
    unless (save (R.recover context schema checks saved) == save result) (fail "failure subset roundtrip")
  let nested = Raw.Entity (Raw.EntityId 9)
        (Raw.Record "MEASURE_WITH_UNIT" [Raw.Typed "LENGTH_MEASURE" Raw.Omitted,Raw.Omitted] NE.:| [])
      nestedResult = R.recover context schema checks
        (Raw.StepFile raw.header (Raw.DataSection Nothing [nested] NE.:| []))
      nestedDiagnostics = [d | es <- Map.elems (NE.head nestedResult.sections).entities,
        R.Rejected _ ds <- NE.toList es, d <- NE.toList ds]
  unless (map R.valuePath nestedDiagnostics == [Just [R.Argument 0,R.Payload],Just [R.Argument 1]])
    (fail "SELECT payload or following field path wrong")
  forM_ (diagnostics ++ nestedDiagnostics) $ \d -> case (d.byteOffset,d.actualToken) of
    (Just offset,Just token) -> unless (token `B.isPrefixOf` B.drop offset d.canonicalArguments)
      (fail "diagnostic replay offset does not identify token")
    _ -> pure ()
  let cases =
        [ (Raw.Record "CARTESIAN_POINT" [Raw.IntegerValue 42] NE.:| [],
            [R.ArityMismatch 2 1])
        , (Raw.Record "REPRESENTATION_ITEM" [Raw.StringValue "p"] NE.:|
            [Raw.Record "CARTESIAN_POINT" [Raw.Aggregate [Raw.RealValue "1."]]],
            [R.UnorderedComponents])
        ]
  forM_ cases $ \(records,expectedReasons) -> do
    let entity = Raw.Entity (Raw.EntityId 10) records
        result = R.recover context schema checks
          (Raw.StepFile raw.header (Raw.DataSection Nothing [entity] NE.:| []))
        reasons = [d.reason | es <- Map.elems (NE.head result.sections).entities,
          R.Rejected _ ds <- NE.toList es, d <- NE.toList ds]
    unless (all (`elem` reasons) expectedReasons) (fail "lost structural decoding diagnostic")
  let badHeader = Raw.Record "FILE_NAME" (replicate 7 Raw.Omitted)
      headers = R.recover context schema checks
        (Raw.StepFile [badHeader] (Raw.DataSection Nothing [] NE.:| []))
  unless (length headers.headerDiagnostics == 7 && headers.context == context)
    (fail "header fields did not accumulate or caller provenance was lost")
  case Raw.readStepBytes (B.take (B.length source - 20) source) of
    Left _ -> pure ()
    Right _ -> fail "structural truncation became recoverable schema failure"
  putStrLn "Recovery: typed successes, generic failures, diagnostics, duplicate IDs, headers, components and round trips passed"
  paths <- getArgs
  mapM_ probe paths
  where
    probe path = do
      bytes <- B.readFile path
      raw <- either (fail . show) pure (Raw.readStepBytes bytes)
      let provenance = R.Context (Text.pack path) context.schema
          result = R.recover provenance schema checks raw
          entries = [e | s <- NE.toList result.sections, es <- Map.elems s.entities, e <- NE.toList es]
          failed = [(e.entityId,NE.toList ds) | R.Rejected e ds <- entries]
      print (path, length entries, length failed, result.headerDiagnostics, failed)
      saved <- either (fail . show) pure (Raw.readStepBytes (save result))
      unless (save (R.recover context schema checks saved) == save result) (fail "real fixture recovery round trip")
      unless (raw.header == saved.header) (fail "real fixture header changed")
      let originalRejected = [e | s <- NE.toList result.sections, es <- Map.elems s.entities, R.Rejected e _ <- NE.toList es]
          savedById = Map.fromList [(e.entityId,e) | s <- NE.toList saved.dataSections, e <- s.sectionEntities]
      forM_ originalRejected $ \e -> unless (Map.lookup e.entityId savedById == Just e)
        (fail "real fixture rejected entity changed")
      bytesAfter <- B.readFile path
      unless (bytesAfter == bytes) (fail "original fixture modified")
