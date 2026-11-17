{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE OverloadedRecordDot #-}
{-# LANGUAGE RankNTypes #-}
{-# LANGUAGE GADTs #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (unless, forM_)
import qualified Data.ByteString as Bytes
import qualified Data.ByteString.Short as Short
import qualified Data.ByteString.Builder as Builder
import qualified Data.ByteString.Lazy as Lazy
import Data.Primitive.PrimArray (primArrayToList, primArrayFromList)
import Data.Primitive.SmallArray (smallArrayFromList)
import qualified Data.Vector.Unboxed as U
import qualified Data.Map.Strict as Map
import Foreign.Marshal.Alloc (alloca)
import Foreign.Storable (peek, poke, sizeOf)
import qualified Stepladder.AP242 as Model
import qualified Stepladder.AP242.Decode as Read
import qualified Stepladder.AP242.Encode as Write
import qualified Stepladder.AP242.External as External
import qualified Stepladder.AP242.Records as RecordRead
import qualified Stepladder.AP242.Events as Events
import qualified Stepladder.AP242.Dispatch as Dispatch
import qualified Stepladder.Model.EventDecoder as Event
import qualified Stepladder.Model.RecordDecoder as Records
import qualified Stepladder.Model.Stream as Stream
import qualified Stepladder.Model.Header as H
import qualified Stepladder.Model.Encoder as E
import qualified Stepladder.Model.Decoder as D
import Stepladder.Model.Types
import qualified GeneratedRationalCurve as RationalCurve
import qualified GeneratedLengthUnit as LengthUnit
import qualified GeneratedRecordChoice as Choice

data Stored where
  Stored :: !(Dispatch.Entity a) -> !a -> Stored

data ComplexEntity
  = RationalCurve !RationalCurve.Composite
  | LengthUnit !LengthUnit.Composite
  | Named !Choice.Value

complexDecoder :: Records.Records s ComplexEntity
complexDecoder = Records.select $ \name -> case name of
  "BOUNDED_CURVE" -> Just (RationalCurve <$> RationalCurve.decode)
  "LENGTH_UNIT" -> Just (LengthUnit <$> LengthUnit.decode)
  "GEOMETRIC_REPRESENTATION_CONTEXT" -> Just (Named <$> Choice.decode)
  "NAMED_UNIT" -> Just (Named <$> Choice.decode)
  _ -> Nothing

encodeComplex :: ComplexEntity -> E.Builder
encodeComplex (RationalCurve value) = RationalCurve.encode value
encodeComplex (LengthUnit value) = LengthUnit.encode value
encodeComplex (Named value) = Choice.encode value

main :: IO ()
main = do
  let topology =
        [ Choice.Value Choice.IsEdge (Model.Edge (Model.Label "edge") (Ref 11) (Ref 12))
        , Choice.Value Choice.IsEdgeCurve (Model.EdgeCurve (Model.Label "curve") (Ref 11) (Ref 12) (Ref 13) True)
        , Choice.Value Choice.IsOrientedEdge (Model.OrientedEdge (Model.Label "oriented") (Ref 14) False)
        , Choice.Value Choice.IsFace (Model.Face (Model.Label "face") (primArrayFromList [Ref 15, Ref 16]))
        , Choice.Value Choice.IsFaceSurface (Model.FaceSurface (Model.Label "surface") (primArrayFromList [Ref 15, Ref 16]) (Ref 17) True)
        , Choice.Value Choice.IsOrientedFace (Model.OrientedFace (Model.Label "oriented") (Ref 18) False)
        , Choice.Value Choice.IsConnectedFaceSet (Model.ConnectedFaceSet (Model.Label "set") (primArrayFromList [Ref 19, Ref 20]))
        , Choice.Value Choice.IsOpenShell (Model.OpenShell (Model.Label "shell") (primArrayFromList [Ref 19, Ref 20]))
        , Choice.Value Choice.IsOrientedOpenShell (Model.OrientedOpenShell (Model.Label "oriented") (Ref 21) False)
        ]
      saveChoice = Lazy.toStrict . Builder.toLazyByteString . Choice.encode
  forM_ topology $ \expected -> do
    let source = saveChoice expected
    forM_ [0 .. Bytes.length source] $ \split -> do
      value <- either (fail . show) pure (Records.decodeComplexChunks Choice.decode
        [Bytes.take split source, Bytes.empty, Bytes.drop split source])
      unless (saveChoice value == source) (fail "generated topology dispatch changed fields or concrete type")
  forM_ ["(EDGE(*,#12)ORIENTED_EDGE(#14,.F.)REPRESENTATION_ITEM('')TOPOLOGICAL_REPRESENTATION_ITEM())",
         "(EDGE(#11,*)REPRESENTATION_ITEM('')TOPOLOGICAL_REPRESENTATION_ITEM())"] $ \source ->
    case Records.decodeComplexChunks Choice.decode [source] of
      Left _ -> pure ()
      Right _ -> fail "generated topology dispatch conflated supplied and derived endpoints"
  forM_ ["(NAMED_UNIT(*)SI_UNIT($,.SECOND.))", "(NAMED_UNIT(#42)TIME_UNIT())",
         "(NAMED_UNIT(#42))"] $ \source ->
    forM_ [0 .. Bytes.length source] $ \split -> do
      value <- either (fail . show) pure (Records.decodeComplexChunks complexDecoder
        [Bytes.take split source, Bytes.empty, Bytes.drop split source])
      unless (Lazy.toStrict (Builder.toLazyByteString (encodeComplex value)) == source)
        (fail "late unit dispatch lost supplied versus derived dimensions")
  forM_ ["(NAMED_UNIT(#42)SI_UNIT($,.SECOND.))", "(NAMED_UNIT(*)TIME_UNIT())",
         "(NAMED_UNIT($)TIME_UNIT())"] $ \source ->
    case Records.decodeComplexChunks complexDecoder [source] of
      Left _ -> pure ()
      Right _ -> fail "late unit dispatch accepted the wrong dimensions mode"
  -- Source record #10 from test/corpus/fractal-vise.step (line endings normalized).
  -- Source SHA256: 931e8a197c29df305aa9eaba1612ede7da225d6ed14b989f4423f9125d26ca14.
  -- Its name is empty and its numeric fields contain no semicolons; strip only this fixture's
  -- assignment/terminator, not a general STEP framing operation.
  viseRecord <- Bytes.readFile "test-ap242/fractal-vise-curve.step"
  unless (Bytes.take 5 viseRecord == "#10=(") (fail "unexpected fractal-vise fixture")
  let curveSource = Bytes.drop 4 (Bytes.takeWhile (/= 59) viseRecord)
      saveCurve = Lazy.toStrict . Builder.toLazyByteString . RationalCurve.encode
  forM_ [0 .. Bytes.length curveSource] $ \split -> do
    curve <- either (fail . show) pure (Records.decodeComplexChunks RationalCurve.decode
      [Bytes.take split curveSource, Bytes.empty, Bytes.drop split curveSource])
    unless (curve.partBSplineCurve.degree == 2 &&
            primArrayToList curve.partBSplineCurve.controlPointsList == map Ref [25890..25900] &&
            primArrayToList curve.partBSplineCurveWithKnots.knotMultiplicities == [3,2,2,2,2,3] &&
            map (\(Model.ParameterValue value) -> value)
              (primArrayToList curve.partBSplineCurveWithKnots.knots) ==
                [0.514409959277443,0.51510989010989,0.516483516483517,
                 0.517857142857143,0.519230769230769,0.51931078907429] &&
            primArrayToList curve.partRationalBSplineCurve.weightsData ==
                [0.987468529026072,0.987224526527238,1,0.974927912181824,
                 1,0.974927912181824,1,0.974927912181824,1,0.998539439412,0.99724904712005] &&
            curve.partBSplineCurve.closedCurve == FalseValue &&
            curve.partBSplineCurve.selfIntersect == FalseValue)
      (fail "composite reader lost real rational curve fields")
    case (curve.partBSplineCurve.curveForm, curve.partBSplineCurveWithKnots.knotSpec,
          curve.partRepresentationItem.name) of
      (Model.BSplineCurveFormUnspecified, Model.KnotTypeUnspecified, Model.Label "") -> pure ()
      _ -> fail "composite reader changed curve classification or name"
    restored <- either (fail . show) pure (Records.decodeComplexChunks RationalCurve.decode
      (map Bytes.singleton (Bytes.unpack (saveCurve curve))))
    unless (saveCurve restored == saveCurve curve) (fail "real composite curve semantic roundtrip changed")
  let unitSource = "(LENGTH_UNIT()NAMED_UNIT(*)SI_UNIT(.MILLI.,.METRE.))"
  unit <- either (fail . show) pure (Records.decodeComplexChunks LengthUnit.decode
    (map Bytes.singleton (Bytes.unpack unitSource)))
  unless (Lazy.toStrict (Builder.toLazyByteString (LengthUnit.encode unit)) == unitSource)
    (fail "composite unit lost derived dimensions or SI prefix")
  let pointComponents = "(CARTESIAN_POINT((1.25,-2.,3.5))/* boundary */GEOMETRIC_REPRESENTATION_ITEM()POINT()REPRESENTATION_ITEM('point'))"
      savePoint = Lazy.toStrict . Builder.toLazyByteString . External.encodeCartesianPoint
  forM_ [0 .. Bytes.length pointComponents] $ \split -> do
    point <- either (fail . show) pure (Records.decodeComplexChunks RecordRead.decodeCartesianPoint
      [Bytes.take split pointComponents, Bytes.empty, Bytes.drop split pointComponents])
    unless (point.name == Model.Label "point" &&
            primArrayToList point.coordinates == map Model.LengthMeasure [1.25,-2,3.5])
      (fail "external record continuation changed concrete point fields")
    restored <- either (fail . show) pure (Records.decodeComplexChunks RecordRead.decodeCartesianPoint
      (map Bytes.singleton (Bytes.unpack (savePoint point))))
    unless (savePoint restored == savePoint point) (fail "external event roundtrip changed point")
  forM_ ["()", "(CARTESIAN_POINT((1.)))", "(POINT()CARTESIAN_POINT((1.)))",
         "(CARTESIAN_POINT((1.))GEOMETRIC_REPRESENTATION_ITEM(2)POINT()REPRESENTATION_ITEM('p'))",
         "(CARTESIAN_POINT((1.))GEOMETRIC_REPRESENTATION_ITEM()POINT()REPRESENTATION_ITEM('p')POINT())",
         pointComponents <> ";", Bytes.init pointComponents] $ \invalid ->
    case Records.decodeComplexChunks RecordRead.decodeCartesianPoint [invalid] of
      Left _ -> pure ()
      Right _ -> fail "external reader accepted missing, reordered, surplus or malformed components"
  let description = "FILE_DESCRIPTION(('assembly','second'),'2;1');"
      fileName = "FILE_NAME('part.step','2026-11-07T12:00:00',('Carter'),('lab'),'stepladder','CAD','');"
      schema = "FILE_SCHEMA(('AP242 { 1 0 10303 442 }'));"
      prefix = "ISO-10303-21;HEADER;" <> description <> fileName <> schema <> "ENDSEC;DATA;"
      suffix = "ENDSEC;END-ISO-10303-21;"
      expectedHeader = H.Header
        (H.FileDescription (smallArrayFromList ["assembly","second"]) "2;1")
        (H.FileName "part.step" "2026-11-07T12:00:00" (smallArrayFromList ["Carter"])
          (smallArrayFromList ["lab"]) "stepladder" "CAD" "")
        (H.FileSchema (smallArrayFromList ["AP242 { 1 0 10303 442 }"]))
      document = prefix <> "#7=CARTESIAN_POINT('point',(1.,-2.,3.5));#19=INT_LITERAL(9007199254740993.0);" <> suffix
      load = Stream.foldCompleteExchangeChunks Dispatch.withEntity Dispatch.eventDecoder
        (\values identity tag value -> Map.insert identity (Stored tag value) values) Map.empty
      loadMixed = Stream.foldCompleteExchangeWithRecords Dispatch.withEntity Dispatch.eventDecoder complexDecoder
        (\(simple, complex) identity tag value -> (Map.insert identity (Stored tag value) simple, complex))
        (\(simple, complex) identity value -> (simple, Map.insert identity value complex))
        (Map.empty, Map.empty)
      plainContext = "(GEOMETRIC_REPRESENTATION_CONTEXT(3)REPRESENTATION_CONTEXT('plain','3D'))"
      parameterContext = "(GEOMETRIC_REPRESENTATION_CONTEXT(2)GEOMETRIC_REPRESENTATION_CONTEXT_WITH_PARAMETER($)REPRESENTATION_CONTEXT('parameter','2D'))"
      mixedDocument = prefix <> "#7=CARTESIAN_POINT('point',(1.,-2.,3.5));" <>
        viseRecord <> "#20=" <> unitSource <> ";" <>
        "#30=" <> plainContext <> ";#31=" <> parameterContext <> ";" <>
        "#32=(NAMED_UNIT(#42));#33=(NAMED_UNIT(*)SI_UNIT($,.SECOND.));" <> suffix
  expectedCurve <- either (fail . show) pure (Records.decodeComplexChunks RationalCurve.decode [curveSource])
  forM_ [plainContext, parameterContext] $ \source -> do
    value <- either (fail . show) pure
      (Records.decodeComplexChunks complexDecoder (map Bytes.singleton (Bytes.unpack source)))
    unless (Lazy.toStrict (Builder.toLazyByteString (encodeComplex value)) == source)
      (fail "standalone late component dispatch changed context fields")
  forM_ [0 .. Bytes.length mixedDocument] $ \split -> do
    (header, (simple, complex)) <- either (fail . show) pure
      (loadMixed [Bytes.take split mixedDocument, Bytes.empty, Bytes.drop split mixedDocument])
    unless (header == expectedHeader && Map.keys simple == [7] && Map.keys complex == [10,20,30,31,32,33])
      (fail "mixed exchange changed headers or entity identities")
    case Map.lookup 32 complex of
      Just (Named (Choice.Value Choice.IsNamedUnit value)) ->
        unless (value.dimensions == Ref 42) (fail "end-of-entity dispatch lost the inherited reference")
      _ -> fail "end-of-entity dispatch chose the wrong base entity"
    case (Map.lookup 30 complex, Map.lookup 31 complex) of
      (Just (Named (Choice.Value Choice.IsGeometricRepresentationContext plain)),
       Just (Named (Choice.Value Choice.IsGeometricRepresentationContextWithParameter parameter))) ->
        unless (plain.coordinateSpaceDimension == Model.DimensionCount 3 &&
                parameter.coordinateSpaceDimension == Model.DimensionCount 2 &&
                plain.contextIdentifier == Model.Identifier "plain" &&
                parameter.contextIdentifier == Model.Identifier "parameter")
          (fail "late component dispatch lost shared-prefix fields")
      _ -> fail "late component dispatch selected the wrong context type"
    case (Map.lookup 10 complex, Map.lookup 20 complex) of
      (Just (RationalCurve curve), Just (LengthUnit unitValue)) ->
        unless (saveCurve curve == saveCurve expectedCurve &&
          Lazy.toStrict (Builder.toLazyByteString (LengthUnit.encode unitValue)) == unitSource)
          (fail "mixed exchange constructed incorrect composite values")
      _ -> fail "mixed exchange selected incorrect composite types"
    let output = Lazy.toStrict (Builder.toLazyByteString
          (E.symbol "ISO-10303-21;" <> H.encodeHeader header <> E.symbol "DATA;" <>
            Map.foldMapWithKey (\identity (Stored tag value) -> E.symbol "#" <> E.integer64 identity <>
              E.symbol "=" <> Dispatch.encodeRecord tag value <> E.symbol ";") simple <>
            Map.foldMapWithKey (\identity value -> E.symbol "#" <> E.integer64 identity <>
              E.symbol "=" <> encodeComplex value <> E.symbol ";") complex <> E.symbol suffix))
    (rereadHeader, (rereadSimple, reread)) <- either (fail . show) pure
      (loadMixed (map Bytes.singleton (Bytes.unpack output)))
    unless (rereadHeader == header && Map.keys rereadSimple == [7] &&
            Map.map (Lazy.toStrict . Builder.toLazyByteString . encodeComplex) reread ==
            Map.map (Lazy.toStrict . Builder.toLazyByteString . encodeComplex) complex)
      (fail "mixed exchange semantic save/reread changed composites")
    case Map.lookup 7 rereadSimple of
      Just (Stored Dispatch.IsCartesianPoint point) ->
        unless (point.name == Model.Label "point" &&
                primArrayToList point.coordinates == map Model.LengthMeasure [1,-2,3.5])
          (fail "mixed exchange save/reread changed the simple entity")
      _ -> fail "mixed exchange save/reread lost the simple entity type"
  forM_ ["#10=(LENGTH_UNIT());", "#10=" <> unitSource,
         "#10=(LENGTH_UNIT()NAMED_UNIT(*)SI_UNIT(.MILLI.,.METRE.)LENGTH_UNIT());",
         "#10=(GEOMETRIC_REPRESENTATION_CONTEXT(3));",
         "#10=(GEOMETRIC_REPRESENTATION_CONTEXT(3)UNKNOWN_COMPONENT());",
         "#10=(UNKNOWN_COMPONENT());"] $ \body ->
    case loadMixed [prefix <> body <> suffix] of
      Left _ -> pure ()
      Right _ -> fail "mixed exchange accepted incomplete, extra or unknown components"
  forM_ [0 .. Bytes.length document] $ \split -> do
    (header, values) <- either (fail . show) pure (load [Bytes.take split document, Bytes.empty, Bytes.drop split document])
    unless (header == expectedHeader) (fail "typed header changed semantic fields")
    unless (Map.size values == 2) (fail "typed document fold lost entity identities")
    case (Map.lookup 7 values, Map.lookup 19 values) of
      (Just (Stored Dispatch.IsCartesianPoint point), Just (Stored Dispatch.IsIntLiteral literal)) ->
        unless (point.name == Model.Label "point" &&
                primArrayToList point.coordinates == map Model.LengthMeasure [1,-2,3.5] &&
                literal.theValue == 9007199254740993)
          (fail "typed document fold changed domain fields")
      _ -> fail "typed document fold selected incorrect concrete types"
  model <- either (fail . show) pure (load (map Bytes.singleton (Bytes.unpack document)))
  let bodyOf = Map.foldMapWithKey (\identity (Stored tag value) ->
        E.symbol "#" <> E.integer64 identity <> E.symbol "=" <>
        Dispatch.encodeRecord tag value <> E.symbol ";")
      saveModel (header, values) = Lazy.toStrict (Builder.toLazyByteString
        (E.symbol "ISO-10303-21;\n" <> H.encodeHeader header <> E.symbol "DATA;\n" <>
          bodyOf values <> E.symbol suffix))
      saved = saveModel model
  restoredModel <- either (fail . show) pure (load [saved])
  unless (fst restoredModel == expectedHeader && Map.keys (snd restoredModel) == [7,19] && saveModel restoredModel == saved)
    (fail "typed document writing changed source identities or semantic encoding")
  forM_ [schema, description <> schema, fileName <> description <> schema,
         description <> fileName <> schema <> schema,
         description <> fileName <> schema <> "!EXTENSION('metadata');",
         "FILE_DESCRIPTION(('assembly'));" <> fileName <> schema] $ \headers ->
    case load ["ISO-10303-21;HEADER;" <> headers <> "ENDSEC;DATA;" <> suffix] of
      Left _ -> pure ()
      Right _ -> fail "typed header accepted missing, reordered, repeated or unsupported records"
  case load ["ISO-10303-21;HEADER;" <> description <> fileName <> schema <>
             "ENDSEC;DATA('section',('AP242'));" <> suffix] of
    Left _ -> pure ()
    Right _ -> fail "typed exchange discarded DATA section metadata"
  forM_ ["#1=UNKNOWN_ENTITY();", "#1=(LENGTH_UNIT()NAMED_UNIT(#2));",
         "#0=INT_LITERAL(1);", "#9223372036854775808=INT_LITERAL(1);",
         "#1=INT_LITERAL(1.5);", "#1=INT_LITERAL(1)", "#1=INT_LITERAL("] $ \bodyText ->
    case load [prefix <> bodyText <> suffix] of
      Left _ -> pure ()
      Right _ -> fail "typed document fold accepted unsupported or malformed entity"
  forM_ [("CARTESIAN_POINT", "('point',(1.,-2.,3.5))"),
         ("NEXT_ASSEMBLY_USAGE_OCCURRENCE", "('id','motor',$,#5,#7,$)"),
         ("INT_LITERAL", "(9007199254740993.0)")] $ \(name, source) -> do
    let roundTrip = Dispatch.withEntity name (Left "unknown entity") $ \tag -> do
          direct <- either (Left . show) Right (D.decodeBytes (Dispatch.decoder tag) source)
          streamed <- either (Left . show) Right (Event.decodeCompleteArgumentChunks
            (Dispatch.eventDecoder tag) (map Bytes.singleton (Bytes.unpack source)))
          let save = Lazy.toStrict . Builder.toLazyByteString . Dispatch.encodeRecord tag
          pure (Dispatch.entityName tag == name && save direct == save streamed)
    unless (roundTrip == Right True) (fail ("schema dispatch changed constructor: " ++ show roundTrip))
  unless (Dispatch.withEntity "NOT_AN_ENTITY" True (\_ -> False))
    (fail "schema dispatch accepted an unknown entity")
  forM_ ["(1.0)", "(9007199254740993.0)", "(9223372036854775807.)",
         "(-9223372036854775808.)", "(12300.E-2)"] $
    checkEventRoundTrip Read.decodeIntLiteral Events.decodeIntLiteral Write.encodeIntLiteral
  literal <- either (fail . show) pure (Event.decodeCompleteArgumentChunks Events.decodeIntLiteral ["(9007199254740993.0)"])
  unless (literal.theValue == 9007199254740993)
    (fail "NUMBER to INTEGER redeclaration rounded through binary64")
  forM_ ["(1.5)", "(9007199254740993.1)", "(9223372036854775808.)"] $ \source -> do
    case D.decodeBytes Read.decodeIntLiteral source of
      Left _ -> pure ()
      Right _ -> fail "direct narrowed INTEGER accepted a fractional or overflowing NUMBER"
    case Event.decodeCompleteArgumentChunks Events.decodeIntLiteral [source] of
      Left _ -> pure ()
      Right _ -> fail "event narrowed INTEGER accepted a fractional or overflowing NUMBER"
  checkEventRoundTrip Read.decodeCartesianPoint Events.decodeCartesianPoint Write.encodeCartesianPoint
    "('quote'' slash\\\\ unicode\\X4\\0001F409\\X0\\',(1.,-2.,3.5))"
  checkEventRoundTrip Read.decodeBSplineCurveWithKnots Events.decodeBSplineCurveWithKnots Write.encodeBSplineCurveWithKnots
    "('curve',3,(#11,#12,#13,#14),.UNSPECIFIED.,.F.,.U.,(4,4),(0.,1.),.UNSPECIFIED.)"
  checkEventRoundTrip Read.decodeNextAssemblyUsageOccurrence Events.decodeNextAssemblyUsageOccurrence Write.encodeNextAssemblyUsageOccurrence
    "('id','motor',$,#5,#7,$)"
  checkEventRoundTrip Read.decodeLowOrderKinematicPairWithRange Events.decodeLowOrderKinematicPairWithRange Write.encodeLowOrderKinematicPairWithRange
    "('ranged',*,$,#1,#2,#3,.T.,.F.,.T.,.F.,.T.,.F.,0.,1.,2.,3.,4.,5.,6.,7.,8.,9.,10.,11.)"
  eventPoint <- either (fail . show) pure (Event.decodeCompleteArgumentChunks Events.decodeCartesianPoint
    ["('point',(", "1.,-2.", ",3.5))"])
  unless (eventPoint.name == Model.Label "point" &&
      primArrayToList eventPoint.coordinates == map Model.LengthMeasure [1,-2,3.5])
    (fail "generated event point constructor lost packed coordinates")
  eventRange <- either (fail . show) pure (Event.decodeCompleteArgumentChunks Events.decodeLowOrderKinematicPairWithRange
    ["('ranged',*,$,#1,#2,#3,.T.,.F.,.T.,.F.,.T.,.F.,", "0.,1.,2.,3.,4.,5.,6.,7.,8.,9.,10.,11.)"])
  unless (eventRange.lowOrderKinematicPair.name == Model.Label "ranged" &&
      eventRange.upperLimitActualTranslationZ == Just (Model.LengthMeasure 11))
    (fail "generated event parent grouping changed field construction")
  point <- roundTripped Read.decodeCartesianPoint Write.encodeCartesianPoint "('point',(1.,-2.,3.5))"
  unless (point.name == Model.Label "point" &&
      primArrayToList point.coordinates == map Model.LengthMeasure [1,-2,3.5])
    (fail "Cartesian point did not construct semantic numeric fields")
  curve <- roundTripped Read.decodeBSplineCurveWithKnots Write.encodeBSplineCurveWithKnots
    "('curve',3,(#11,#12,#13,#14),.UNSPECIFIED.,.F.,.U.,(4,4),(0.,1.),.UNSPECIFIED.)"
  unless (curve.degree == 3 && primArrayToList curve.controlPointsList == map Ref [11,12,13,14]
      && primArrayToList curve.knotMultiplicities == [4,4]
      && primArrayToList curve.knots == map Model.ParameterValue [0,1]
      && curve.closedCurve == FalseValue && curve.selfIntersect == UnknownValue)
    (fail "spline fields, reference packing or logical values differ")
  measure <- roundTripped Read.decodeMeasureValue Write.encodeMeasureValue "LENGTH_MEASURE(1.25)"
  unless (measure == Model.MeasureValueLengthMeasure (Model.LengthMeasure 1.25))
    (fail "SELECT lost numeric semantic alternative")
  case D.decodeBytes Read.decodeMeasureValue "#123" of
    Left _ -> pure ()
    Right _ -> fail "numeric-only SELECT accepted an entity reference"
  occurrence <- roundTripped Read.decodeNextAssemblyUsageOccurrence Write.encodeNextAssemblyUsageOccurrence "('id','motor',$,#5,#7,$)"
  unless (occurrence.relatingProductDefinition == Model.ProductDefinitionOrReferenceReference (Ref 5)
      && occurrence.relatedProductDefinition == Model.ProductDefinitionOrReferenceReference (Ref 7))
    (fail "assembly occurrence source/target identities differ")
  -- KINEMATIC_PAIR redeclares only ITEM_DEFINED_TRANSFORMATION.NAME as DERIVE.
  -- The inherited representation-item NAME remains supplied.
  pair <- roundTripped Read.decodeKinematicPair Write.encodeKinematicPair "('pair',*,$,#1,#2,#3)"
  let pairBytes = Lazy.toStrict (Builder.toLazyByteString (External.encodeKinematicPair pair))
  forM_ [0 .. Bytes.length pairBytes] $ \split -> do
    rebuilt <- either (fail . show) pure (Records.decodeComplexChunks RecordRead.decodeKinematicPair
      [Bytes.take split pairBytes, Bytes.empty, Bytes.drop split pairBytes])
    unless (Builder.toLazyByteString (Write.encodeKinematicPair rebuilt) ==
            Builder.toLazyByteString (Write.encodeKinematicPair pair))
      (fail "external event constructor changed derived or inherited kinematic fields")
  unless (Lazy.toStrict (Builder.toLazyByteString (External.encodeKinematicPair pair)) ==
      "(GEOMETRIC_REPRESENTATION_ITEM()ITEM_DEFINED_TRANSFORMATION(*,$,#1,#2)KINEMATIC_PAIR(#3)REPRESENTATION_ITEM('pair'))")
    (fail "external writer moved derived marker, reference or inherited name")
  externalPoint <- either (fail . show) pure (Event.decodeCompleteArgumentChunks Events.decodeCartesianPoint
    ["('point',(1.25))"])
  let savedExternalPoint = Lazy.toStrict (Builder.toLazyByteString (External.encodeCartesianPoint externalPoint))
  unless (savedExternalPoint ==
      "(CARTESIAN_POINT((125.E-2))GEOMETRIC_REPRESENTATION_ITEM()POINT()REPRESENTATION_ITEM('point'))")
    (fail ("external point writer lost field permutation or empty ancestors: " ++ show savedExternalPoint))
  unless (pair.name == Model.Label "pair" && pair.joint == Ref 3)
    (fail "derived redeclaration shifted constructor parameters")
  ranged <- roundTripped Read.decodeLowOrderKinematicPairWithRange Write.encodeLowOrderKinematicPairWithRange
    "('ranged',*,$,#1,#2,#3,.T.,.F.,.T.,.F.,.T.,.F.,0.,1.,2.,3.,4.,5.,6.,7.,8.,9.,10.,11.)"
  unless (ranged.lowOrderKinematicPair.name == Model.Label "ranged" &&
      ranged.lowOrderKinematicPair.joint == Ref 3 &&
      ranged.lowerLimitActualRotationX == Just (Model.PlaneAngleMeasure 0) &&
      ranged.upperLimitActualTranslationZ == Just (Model.LengthMeasure 11))
    (fail "static parent grouping changed wire order or range fields")
  let externalRange = E.symbol "(GEOMETRIC_REPRESENTATION_ITEM()ITEM_DEFINED_TRANSFORMATION(*,$,#1,#2)KINEMATIC_PAIR(#3)LOW_ORDER_KINEMATIC_PAIR(.T.,.F.,.T.,.F.,.T.,.F.)LOW_ORDER_KINEMATIC_PAIR_WITH_RANGE("
        <> E.real 0 <> foldMap (\number -> E.symbol "," <> E.real number) [1..11]
        <> E.symbol ")REPRESENTATION_ITEM('ranged'))"
  unless (Builder.toLazyByteString (External.encodeLowOrderKinematicPairWithRange ranged) ==
          Builder.toLazyByteString externalRange)
    (fail "external writer lost fields stored in the grouped parent record")
  rebuiltRange <- either (fail . show) pure (Records.decodeComplexChunks RecordRead.decodeLowOrderKinematicPairWithRange
    (map Bytes.singleton (Lazy.unpack (Builder.toLazyByteString externalRange))))
  unless (Builder.toLazyByteString (Write.encodeLowOrderKinematicPairWithRange rebuiltRange) ==
          Builder.toLazyByteString (Write.encodeLowOrderKinematicPairWithRange ranged))
    (fail "generated external reader changed grouped parent or range fields")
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
  mapM_ (\source -> do
      original <- decoded D.binary source
      restored <- roundTripped D.binary E.binary source
      unless (restored == original && Lazy.toStrict (Builder.toLazyByteString (E.binary original)) == source)
        (fail "binary writer changed bit count, bytes or canonical spelling"))
    ["\"0\"", "\"31\"", "\"1123\"", "\"0ABCD\""]
  label <- roundTripped Read.decodeLabel Write.encodeLabel "'quote'' slash\\\\ unicode\\X4\\0001F409\\X0\\'"
  unless (label == Model.Label "quote' slash\\ unicode\x1F409") (fail "semantic text writer changed Unicode or escapes")
  precise <- roundTripped D.number E.number "9007199254740993"
  unless (precise == IntegralNumber 9007199254740993) (fail "semantic writer rounded integer NUMBER")
  case D.decodeBytes D.binary "\"3A\"" of
    Left _ -> pure ()
    Right _ -> fail "binary accepted nonzero unused bits"
  let lengths = map Model.LengthMeasure [1,-2,3.5]
      references = map Ref [11,12,13] :: [Ref "CARTESIAN_POINT"]
  unless (U.toList (U.fromList lengths) == lengths &&
      U.toList (U.fromList references) == references &&
      sizeOf (Model.LengthMeasure 1) == 8 && sizeOf (Ref 1 :: Ref "CARTESIAN_POINT") == 8)
    (fail "numeric/reference fixed storage differs")
  alloca $ \pointer -> do
    poke pointer (Model.LengthMeasure 3.5)
    value <- peek pointer
    unless (value == Model.LengthMeasure 3.5) (fail "Storable measure round trip differs")
  putStrLn "AP242 constructors: numeric points, spline fields, typed SELECT, assembly identities, derived slots and packed storage passed"
  where
    decoded decoder source = either (\err -> fail (show source ++ ": " ++ show err)) pure (D.decodeBytes decoder source)
    roundTripped decoder encoder source = do
      original <- decoded decoder source
      let bytes = Lazy.toStrict (Builder.toLazyByteString (encoder original))
      restored <- decoded decoder bytes
      unless (Lazy.toStrict (Builder.toLazyByteString (encoder restored)) == bytes)
        (fail "semantic encoding changed on the second round trip")
      pure restored

-- Exercise typed construction and saving through both readers. Splits include
-- numeric tokens, references, escaped text, aggregate boundaries and '*' slots.
checkEventRoundTrip :: D.Decoder a -> (forall s. Event.Decoder s a)
                   -> (a -> Builder.Builder) -> Bytes.ByteString -> IO ()
checkEventRoundTrip direct streamed encode source = do
  reference <- either (fail . show) pure (D.decodeBytes direct source)
  let save = Lazy.toStrict . Builder.toLazyByteString . encode
      expected = save reference
  forM_ [0 .. Bytes.length source] $ \split -> do
    value <- either (fail . show) pure (Event.decodeCompleteArgumentChunks streamed
      [Bytes.take split source, Bytes.empty, Bytes.drop split source])
    unless (save value == expected)
      (fail ("event reader changed semantic encoding at split " ++ show split))
  restored <- either (fail . show) pure (Event.decodeCompleteArgumentChunks streamed
    (map Bytes.singleton (Bytes.unpack expected)))
  unless (save restored == expected)
    (fail "event reader/writer round trip changed with one-byte chunks")
