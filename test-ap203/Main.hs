{-# LANGUAGE GADTs, OverloadedStrings, OverloadedRecordDot #-}
{-# LANGUAGE CPP #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString as B
import qualified Data.ByteString.Builder as Builder
import qualified Data.ByteString.Lazy as Lazy
import Data.Foldable (toList)
import Data.List.NonEmpty (NonEmpty(..))
#if defined(USE_AP214) || defined(USE_AP242)
import Data.List (permutations)
import qualified Data.ByteString.Char8 as BC
#endif
import qualified Data.Map.Strict as Map
import qualified Stepladder.Model.Instances as Instances
import Data.Primitive.PrimArray (primArrayToList)
import Data.Primitive.SmallArray (sizeofSmallArray)
import System.Environment (getArgs)
import qualified Data.Text.Encoding as Text
import qualified Stepladder.Reader as Raw
import qualified Stepladder.Codec as Raw
import qualified Stepladder.Types as Raw
#ifdef USE_AP242
import qualified Stepladder.AP242 as Domain
import qualified Stepladder.AP242.Dispatch as Simple
import qualified Stepladder.AP242.Components as Parts
import qualified Stepladder.AP242.ComponentDecode as ComponentRead
import qualified Stepladder.Model.Decoder as Direct
import Stepladder.AP242.Model (Entity(..))
import qualified Stepladder.AP242.Model as Model
#elif defined(USE_AP214)
import qualified Stepladder.AP214 as Domain
import qualified Stepladder.AP214.Dispatch as Simple
import qualified Stepladder.AP214.Components as Parts
import qualified Stepladder.AP214.ComponentDecode as ComponentRead
import qualified Stepladder.Model.Decoder as Direct
import Stepladder.AP214.Model (Entity(..))
import qualified Stepladder.AP214.Model as Model
#else
import qualified Stepladder.AP203 as Domain
import qualified Stepladder.AP203.Dispatch as Simple
import qualified Stepladder.AP203.Components as Parts
import Stepladder.AP203.Model (Entity(..))
import qualified Stepladder.AP203.Model as Model
#endif
import qualified Stepladder.Model.Component as C
import qualified Stepladder.Model.RecordDecoder as R
import Stepladder.Model.Types (Ref(..))
#if defined(USE_AP214) || defined(USE_AP242)
import Stepladder.Model.Types (TextValue(..))
#endif

load :: [B.ByteString] -> Either String Model.Model
load = either (Left . show) Right . Model.readCompleteChunks

save :: Model.Model -> B.ByteString
save = Lazy.toStrict . Builder.toLazyByteString . Model.encode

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
#if defined(USE_AP214) || defined(USE_AP242)
  forM_ [("EDGE", "(*,*)"), ("EDGE", "(#4,#5)"),
         ("TOPOLOGICAL_REPRESENTATION_ITEM", "()"),
         ("REPRESENTATION_ITEM", "('it''s a name')")] $ \(name, arguments) ->
    Parts.withComponent name (fail "missing component test tag") $ \tag -> do
      value <- either (fail . show) pure (Direct.decodeBytes (ComponentRead.decode tag) arguments)
      unless (Lazy.toStrict (Builder.toLazyByteString (Parts.encode tag value)) == name <> arguments)
        (fail "direct component domain write differs")
  forM_ ["(*,$)", "(*)", "(*,*,*)", "(#4,#5) junk"] $ \arguments ->
    case Direct.decodeBytes (ComponentRead.decode Parts.IsEdge) arguments of
      Left _ -> pure ()
      Right _ -> fail "direct component accepted missing/extra/invalid field"
#endif
  let source = "ISO-10303-21;HEADER;FILE_DESCRIPTION(('typed construction'),'2;1');" <>
        "FILE_NAME('model','2026-11-07',('Carter'),(''),'stepladder','','');" <>
#ifdef USE_AP242
        "FILE_SCHEMA(('AP242_MANAGED_MODEL_BASED_3D_ENGINEERING_MIM_LF'));ENDSEC;DATA;" <>
#elif defined(USE_AP214)
        "FILE_SCHEMA(('AUTOMOTIVE_DESIGN'));ENDSEC;DATA;" <>
#else
        "FILE_SCHEMA(('CONFIG_CONTROL_DESIGN'));ENDSEC;DATA;" <>
#endif
        "#1=CARTESIAN_POINT('origin',(1.,2.,3.));" <>
        "#2=(EDGE(*,*)ORIENTED_EDGE(#3,.F.)REPRESENTATION_ITEM('edge')TOPOLOGICAL_REPRESENTATION_ITEM());" <>
        "#3=EDGE('base',#4,#5);#6=(NAMED_UNIT(#7));" <>
        "#8=(LENGTH_UNIT()NAMED_UNIT(*)SI_UNIT(.MILLI.,.METRE.));" <>
        "#9=(BOUNDED_CURVE()B_SPLINE_CURVE(2,(#1,#1,#1),.UNSPECIFIED.,.F.,.F.)" <>
        "B_SPLINE_CURVE_WITH_KNOTS((3,3),(0.,1.),.UNSPECIFIED.)CURVE()" <>
        "GEOMETRIC_REPRESENTATION_ITEM()RATIONAL_B_SPLINE_CURVE((1.,2.,1.))REPRESENTATION_ITEM('spline'));" <>
        "ENDSEC;END-ISO-10303-21;"
#if defined(USE_AP214) || defined(USE_AP242)
  direct <- either (fail . show) pure (Model.readBytesDirect source)
  evented <- either fail pure (load [source])
  unless (save direct == save evented) (fail "direct/evented complete models differ")
  let (header, _) = B.breakSubstring "DATA;" source
      ending = "ENDSEC;END-ISO-10303-21;"
      records = ["#1=CARTESIAN_POINT('a',(1.));", "#2=CARTESIAN_POINT('b',(2.,3.));",
                 "#3=CARTESIAN_POINT('c',(4.,5.,6.));"]
  -- Preserve scalar sequences, including multi-codepoint graphemes. Neither
  -- decoding nor writing may normalize, split, or drop combining/format marks.
  forM_ ["e\x0301", "\x00e9", "\x1f469\x200d\x1f4bb", "\x1f44d\x1f3fd",
         "\x1f1fa\x1f1f8", "\x0915\x094d\x0937"] $ \label -> do
    let bytes = header <> "DATA;#1=CARTESIAN_POINT('" <> Text.encodeUtf8 label <>
          "',(1.,2.,3.));" <> ending
        checkLabel model = case Map.lookup 1 (Instances.unique (snd model)) of
          Just (Simple Simple.IsCartesianPoint point) ->
            unless (point.name == Domain.Label (SuppliedText label))
              (fail "Unicode scalar sequence changed in typed point label")
          _ -> fail "Unicode test point missing"
    decoded <- either (fail . show) pure (Model.readBytesDirect bytes)
    checkLabel decoded
    let written = save decoded
    restored <- either (fail . show) pure (Model.readBytesDirect written)
    checkLabel restored
    forM_ [0 .. B.length bytes] $ \split -> do
      streamed <- either fail pure (load [B.take split bytes, B.empty, B.drop split bytes])
      checkLabel streamed
      unless (save streamed == written) (fail "Unicode chunk split changed typed output")
  -- Names absent in real assembly exports must not prevent typed construction.
  -- Keep absence distinct from supplied empty text, including external records.
  let unnamedRecords = "#1=ITEM_DEFINED_TRANSFORMATION($,$,#4,#5);" <>
        "#2=PRODUCT_DEFINITION_SHAPE($,$,#6);" <>
        "#3=(REPRESENTATION_RELATIONSHIP($,$,#7,#8)" <>
        "REPRESENTATION_RELATIONSHIP_WITH_TRANSFORMATION(#1)SHAPE_REPRESENTATION_RELATIONSHIP());" <>
        "#4=CARTESIAN_POINT($,(1.,2.,3.));#5=CARTESIAN_POINT('',(1.,2.,3.));"
      unnamedSource = header <> "DATA;" <> unnamedRecords <> ending
  unnamedDirect <- either (fail . show) pure (Model.readBytesDirect unnamedSource)
  case (Map.lookup 4 (Instances.unique (snd unnamedDirect)), Map.lookup 5 (Instances.unique (snd unnamedDirect))) of
    (Just (Simple Simple.IsCartesianPoint absent), Just (Simple Simple.IsCartesianPoint empty)) ->
      unless (absent.name == Domain.Label MissingText && empty.name == Domain.Label (SuppliedText "") &&
              primArrayToList absent.coordinates == primArrayToList empty.coordinates)
        (fail "text presence changed point geometry or was not decoded")
    _ -> fail "unnamed entities did not construct typed points"
  let unnamedSaved = save unnamedDirect
  unless (unnamedRecords `B.isInfixOf` unnamedSaved)
    (fail "missing text was replaced, dropped, or confused with empty text")
  forM_ [0 .. B.length unnamedSource] $ \split -> do
    unnamed <- either fail pure (load [B.take split unnamedSource, B.empty, B.drop split unnamedSource])
    unless (save unnamed == unnamedSaved) (fail "missing-text direct/evented disagreement")
  unnamedReloaded <- either fail pure (load [unnamedSaved])
  unless (save unnamedReloaded == unnamedSaved) (fail "missing-text round trip changed values")
  forM_ ["#1=CARTESIAN_POINT(*,(1.));", "#1=CARTESIAN_POINT(123,(1.));",
         "#1=ITEM_DEFINED_TRANSFORMATION($,$,$,#5);"] $ \body -> do
    let invalid = header <> "DATA;" <> body <> ending
    case (Model.readBytesDirect invalid, load [invalid]) of
      (Left _, Left _) -> pure ()
      _ -> fail "text presence weakened scalar or operand decoding"
  ordered <- either fail pure (load [header <> "DATA;" <> B.concat records <> ending])
  forM_ (permutations records) $ \shuffled -> do
    let bytes = header <> "DATA;" <> B.concat shuffled <> ending
    eventModel <- either fail pure (load [bytes])
    directModel <- either (fail . show) pure (Model.readBytesDirect bytes)
    unless (save eventModel == save ordered && save directModel == save ordered)
      (fail "source ordering changed entity identities or values")
  let points = ["#" <> BC.pack (show identity) <> "=CARTESIAN_POINT('',(" <>
        BC.pack (show identity) <> "));" | identity <- [1 .. 2049 :: Int]]
      checkOrder rows = do
        let bytes = header <> "DATA;" <> B.concat rows <> ending
        eventModel <- either fail pure (load [B.take 137 bytes, B.empty, B.drop 137 bytes])
        directModel <- either (fail . show) pure (Model.readBytesDirect bytes)
        unless (Map.keys (Instances.unique (snd eventModel)) == [1 .. 2049] && save eventModel == save directModel)
          (fail "entity batches changed source identities")
        pure (save eventModel)
  ascending <- checkOrder points
  descending <- checkOrder (reverse points)
  interleaved <- checkOrder (drop 256 points <> take 256 points)
  unless (ascending == descending && ascending == interleaved)
    (fail "cross-batch ordering changed typed model")
  forM_ [header <> "DATA;" <> ending,
         header <> "DATA;ENDSEC;DATA;#1=CARTESIAN_POINT('',(1.,2.,3.));" <> ending] $ \valid -> do
    directModel <- either (fail . show) pure (Model.readBytesDirect valid)
    eventModel <- either fail pure (load [valid])
    unless (save directModel == save eventModel) (fail "direct/evented section framing differs")
  forM_ [source <> "junk", B.drop 1 source, B.take (B.length source - 1) source,
         header <> "DATA;#0=CARTESIAN_POINT('',(1.,2.,3.));" <> ending,
         header <> "DATA;#1=UNKNOWN_ENTITY();" <> ending,
         header <> "DATA;#1=CARTESIAN_POINT('missing');" <> ending,
         header <> "DATA;#1=CARTESIAN_POINT('',(1.,2.,3.),4.);" <> ending,
         header <> "DATA;ENDSEC ;END-ISO-10303-21;"] $ \invalid -> do
    case Model.readBytesDirect invalid of
      Left _ -> pure ()
      Right _ -> fail "direct reader accepted malformed exchange framing"
    case load [invalid] of
      Left _ -> pure ()
      Right _ -> fail "evented reader accepted malformed exchange or entity"
  forM_ ["()", "(LENGTH_UNIT()LENGTH_UNIT())", "(SI_UNIT($,.METRE.)NAMED_UNIT(*))",
          "(UNKNOWN_COMPONENT())", "(LENGTH_UNIT(1))", "(SI_UNIT($))"] $ \invalid -> do
    let malformed = header <> "DATA;#1=" <> invalid <> ";ENDSEC;END-ISO-10303-21;"
    case Model.readBytesDirect malformed of
      Left _ -> pure ()
      Right _ -> fail "direct reader accepted malformed complex entity"
    case load [malformed] of
      Left _ -> pure ()
      Right _ -> fail "evented reader accepted malformed complex entity"
  -- Conflicting instance definitions are evidence, never implicit updates.
  -- Exercise normalization, section boundaries and the former batch boundary.
  let firstDefinition = "#1=CARTESIAN_POINT('first',(1.));"
      laterDefinitions = "#001=CARTESIAN_POINT('second',(2.));#1=CARTESIAN_POINT('third',(3.));"
      fillers = B.concat ["#" <> BC.pack (show identity) <> "=CARTESIAN_POINT('',(0.));"
                         | identity <- [2 .. 260 :: Int]]
      checkConflicts model = do
        let instances = snd model
        unless (Instances.recordCount instances == 262 &&
                Map.keys (Instances.unique instances) == [2 .. 260] &&
                Map.keys (Instances.conflicts instances) == [1])
          (fail "conflicting identity was dropped or given an implicit winner")
        occurrences <- maybe (fail "missing conflicting definitions") pure
          (Map.lookup 1 (Instances.conflicts instances))
        unless (length occurrences == 3) (fail "lost a conflicting occurrence")
        forM_ (zip (toList occurrences) ["first", "second", "third"]) $ \(entity, label) ->
          case entity of
            Simple Simple.IsCartesianPoint point ->
              unless (point.name == Domain.Label (SuppliedText label))
                (fail "conflicting occurrence order or value changed")
            _ -> fail "conflicting occurrence lost its typed value"
  forM_ ["", "ENDSEC;DATA;"] $ \boundary -> do
    let conflicting = header <> "DATA;" <> firstDefinition <> fillers <>
          boundary <> laterDefinitions <> ending
    directConflict <- either (fail . show) pure (Model.readBytesDirect conflicting)
    checkConflicts directConflict
    let encoded = save directConflict
    forM_ [0, 1, B.length conflicting `div` 2, B.length conflicting - 1, B.length conflicting] $ \split -> do
      streamed <- either fail pure (load [B.take split conflicting, B.empty, B.drop split conflicting])
      checkConflicts streamed
      unless (save streamed == encoded) (fail "conflict preservation differs between readers")
    restored <- either fail pure (load [encoded])
    checkConflicts restored
    unless (save restored == encoded) (fail "writer silently repaired conflicting identities")
  -- Conflicts already present on both sides of a batch merge, followed by a
  -- final singleton occurrence, must concatenate in source order.
  let repeatedRecords = [(1 + position `mod` 4, show position) | position <- [0 .. 768 :: Int]]
      repeatedSource = header <> "DATA;" <> B.concat
        ["#" <> BC.pack (show identity) <> "=CARTESIAN_POINT('" <>
         BC.pack label <> "',(0.));" | (identity, label) <- repeatedRecords] <> ending
      checkRepeated (_, instances) = do
        unless (Instances.recordCount instances == 769 && Map.null (Instances.unique instances))
          (fail "batch merge lost records or retained a conflicted winner")
        forM_ [1 .. 4] $ \identity -> do
          occurrences <- maybe (fail "batch merge lost a conflict") pure
            (Map.lookup identity (Instances.conflicts instances))
          let expected = [Domain.Label (SuppliedText (Text.decodeUtf8 (BC.pack label)))
                         | (key, label) <- repeatedRecords, fromIntegral key == identity]
          actual <- mapM (\entity -> case entity of
            Simple Simple.IsCartesianPoint point -> pure point.name
            _ -> fail "batch merge changed entity type") (toList occurrences)
          unless (actual == expected) (fail "batch merge changed occurrence order")
  repeatedDirect <- either (fail . show) pure (Model.readBytesDirect repeatedSource)
  repeatedStream <- either fail pure (load [repeatedSource])
  checkRepeated repeatedDirect
  checkRepeated repeatedStream
  unless (save repeatedDirect == save repeatedStream) (fail "batch merge reader disagreement")
  repeatedRestored <- either fail pure (load [save repeatedStream])
  checkRepeated repeatedRestored
#endif
  forM_ [0 .. B.length source] $ \split -> do
    model@(_, instances) <- either fail pure (load [B.take split source, B.empty, B.drop split source])
    let entities = Instances.unique instances
    unless (Map.keys entities == [1,2,3,6,8,9]) (fail "source identities changed")
    case Map.lookup 1 entities of
      Just (Simple Simple.IsCartesianPoint point) ->
        unless (point.name == Domain.Label "origin" &&
                primArrayToList point.coordinates == map Domain.LengthMeasure [1,2,3])
          (fail "point fields changed")
      _ -> fail "simple dispatch selected the wrong entity"
    case Map.lookup 2 entities of
      Just (External parts) -> case (C.lookupComponent Parts.IsOrientedEdge parts,
          C.lookupComponent Parts.IsRepresentationItem parts, C.lookupComponent Parts.IsEdge parts) of
        (Just edge, Just item, Just endpoints) ->
          unless (item.name == Domain.Label "edge" && edge.edgeElement == Ref 3 && not edge.orientation &&
                  endpoints.edgeStart == C.Derived && endpoints.edgeEnd == C.Derived)
            (fail "oriented edge fields changed")
        _ -> fail "oriented edge lost component membership"
      _ -> fail "complex dispatch selected the wrong entity"
    case (Map.lookup 3 entities, Map.lookup 6 entities) of
      (Just (Simple Simple.IsEdge edge), Just (External parts)) -> case C.lookupComponent Parts.IsNamedUnit parts of
        Just unit -> unless (edge.name == Domain.Label "base" && edge.edgeStart == Ref 4 && edge.edgeEnd == Ref 5 &&
                unit.dimensions == C.Supplied (Ref 7))
          (fail "references changed across simple/complex construction")
        _ -> fail "base unit lost component membership"
      _ -> fail "base entity dispatch selected the wrong type"
    case Map.lookup 8 entities of
      Just (External parts) -> case (C.lookupComponent Parts.IsNamedUnit parts, C.lookupComponent Parts.IsSiUnit parts) of
        (Just unit, Just si) -> unless (sizeofSmallArray parts == 3 && unit.dimensions == C.Derived &&
            si.prefix == Just Domain.SiPrefixMilli && si.name == Domain.SiUnitNameMetre)
          (fail "SI length intersection lost shared fields")
        _ -> fail "SI length intersection lost component membership"
      _ -> fail "SI length intersection was not constructed"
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
            (fail "component buffer growth changed packed spline fields")
        _ -> fail "spline lost component membership"
      _ -> fail "spline intersection was not constructed"
    let output = save model
    restored <- either fail pure (load (map B.singleton (B.unpack output)))
    unless (save restored == output) (fail "semantic exchange roundtrip changed")
  forM_ ["()", "(LENGTH_UNIT()LENGTH_UNIT())", "(SI_UNIT($,.METRE.)NAMED_UNIT(*))",
          "(UNKNOWN_COMPONENT())", "(LENGTH_UNIT(1))", "(SI_UNIT($))"] $ \invalid ->
    forM_ [0 .. B.length invalid] $ \split ->
      case R.decodeComplexChunks (C.decode Parts.withComponent Parts.decode)
          [B.take split invalid, B.empty, B.drop split invalid] of
        Left _ -> pure ()
        Right _ -> fail ("accepted malformed external components: " ++ show invalid)
#ifdef USE_AP242
  putStrLn "AP242 typed simple/composite exchange read/write and malformed component tests passed"
#elif defined(USE_AP214)
  putStrLn "AP214 typed simple/composite exchange read/write and malformed component tests passed"
#else
  putStrLn "AP203 typed simple/composite exchange read/write and malformed component tests passed"
#endif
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
#if defined(USE_AP214) || defined(USE_AP242)
    directModel <- either (fail . show) pure (Model.readBytesDirect bytes)
    unless (save directModel == output) (fail (path ++ ": direct/evented semantic models differ"))
#endif
    restored <- either fail pure (load [output])
    unless (save restored == output) (fail (path ++ ": semantic roundtrip changed"))
    putStrLn (path ++ ": " ++ show (Instances.recordCount (snd model)) ++ " typed entities roundtripped")
