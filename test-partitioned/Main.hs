{-# LANGUAGE OverloadedStrings, OverloadedRecordDot #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (unless, forM_)
import qualified PartitionedNaming as Names
import qualified PartitionedNaming.Measures as Measures
import qualified PartitionedNaming.Decode as Read
import qualified PartitionedNaming.Encode as Write
import qualified PartitionedNaming.External as External
import qualified PartitionedNaming.Records as RecordRead
import qualified Stepladder.Model.RecordDecoder as Records
import qualified PartitionedNaming.Events as Events
import qualified PartitionedNaming.Dispatch as Dispatch
import qualified PartitionedNaming.Components as Components
import qualified PartitionedNaming.ComponentDecode as ComponentRead
import qualified PartitionedNaming.Components.Geometry as GeometryComponents
import qualified Stepladder.Model.EventDecoder as Event
import qualified Data.ByteString as Bytes
import qualified Data.ByteString.Builder as B
import qualified Data.ByteString.Lazy as L
import Stepladder.Model.Decoder (decodeBytes)
import Stepladder.Model.Types (Ref(..))

main :: IO ()
main = do
  case Records.decodeComplexChunks (Records.branch (const (Just (pure ())))) ["()"] of
    Left _ -> pure ()
    Right _ -> fail "end-aware protocol accepted an empty external entity"
  let fieldDecoder = Event.arguments 1 (Event.derivedOr Nothing (Just <$> Event.reference))
  forM_ [("(*)", Nothing), ("(#42)", Just (Ref 42 :: Ref "VECTOR"))] $ \(source, expected) ->
    forM_ [0 .. Bytes.length source] $ \split ->
      unless (Event.decodeCompleteArgumentChunks fieldDecoder
          [Bytes.take split source, Bytes.empty, Bytes.drop split source] == Right expected)
        (fail "pending attribute confused a derived marker and a supplied reference")
  case Event.decodeCompleteArgumentChunks fieldDecoder ["($)"] of
    Left _ -> pure ()
    Right _ -> fail "pending required attribute accepted an absent value"
  let fromName = Dispatch.withEntity "INTEGER_CHILD" (Left "unknown entity") $ \tag -> do
        value <- either (Left . show) Right
          (Event.decodeCompleteArgumentChunks (Dispatch.eventDecoder tag) ["(9007199254740993.0)"])
        pure (L.toStrict (B.toLazyByteString (Dispatch.encodeRecord tag value)))
  unless (fromName == Right "INTEGER_CHILD(9007199254740993)")
    (fail "result-indexed name dispatch lost the concrete constructor or encoder")
  unless (Dispatch.withEntity "UNKNOWN_ENTITY" True (\_ -> False))
    (fail "unknown entity selected a constructor")
  let exact :: Names.WholeAlias
      exact = Measures.WholeAlias (Measures.WholeValue 9007199254740993)
      integerSource = "(9007199254740993.0)"
  directInteger <- either (fail . show) pure (decodeBytes Read.decodeIntegerChild integerSource)
  unless (L.toStrict (B.toLazyByteString (External.encodeIntegerChild directInteger)) ==
      "(INTEGER_CHILD()NUMERIC_PARENT(9007199254740993))")
    (fail "external writer lost inherited numeric narrowing or empty child component")
  unless (directInteger.amount == exact) (fail "aliased NUMBER narrowing lost exact integer")
  let externalInteger = "(INTEGER_CHILD()NUMERIC_PARENT(9007199254740993.0))"
  forM_ [0 .. Bytes.length externalInteger] $ \split -> do
    value <- either (fail . show) pure (Records.decodeComplexChunks RecordRead.decodeIntegerChild
      [Bytes.take split externalInteger, Bytes.empty, Bytes.drop split externalInteger])
    unless (value.amount == exact) (fail "generated external reader rounded narrowed NUMBER")
    let saved = L.toStrict (B.toLazyByteString (External.encodeIntegerChild value))
    restored <- either (fail . show) pure (Records.decodeComplexChunks RecordRead.decodeIntegerChild
      (map Bytes.singleton (Bytes.unpack saved)))
    unless (restored.amount == exact) (fail "generated external semantic roundtrip changed value")
  forM_ [0 .. Bytes.length integerSource] $ \split -> do
    streamedInteger <- either (fail . show) pure (Event.decodeCompleteArgumentChunks Events.decodeIntegerChild
      [Bytes.take split integerSource, Bytes.empty, Bytes.drop split integerSource])
    unless (streamedInteger.amount == exact) (fail "event aliased NUMBER narrowing lost exact integer")
    let saved = L.toStrict (B.toLazyByteString (Write.encodeIntegerChild streamedInteger))
    restored <- either (fail . show) pure (decodeBytes Read.decodeIntegerChild saved)
    unless (restored.amount == exact) (fail "aliased integer writer changed value")
  let componentSource = "(2.5,3.5,42)"
  forM_ [0 .. Bytes.length componentSource] $ \split -> do
    component <- either (fail . show) pure
      (Event.decodeCompleteArgumentChunks (Components.decode Components.IsVector)
        [Bytes.take split componentSource, Bytes.empty, Bytes.drop split componentSource])
    let categoryValue :: GeometryComponents.FieldsVector
        categoryValue = component
        saved = L.toStrict (B.toLazyByteString
          (Components.encode Components.IsVector categoryValue))
    unless (saved == "VECTOR(25.E-1,35.E-1,42)")
      (fail ("partitioned contributed-field codecs changed values or facade identity: " ++ show saved))
  tokenComponent <- either (fail . show) pure
    (decodeBytes (ComponentRead.decode Components.IsVector) componentSource)
  unless (L.toStrict (B.toLazyByteString (Components.encode Components.IsVector tokenComponent))
      == "VECTOR(25.E-1,35.E-1,42)" && length (ComponentRead.fields Components.IsVector) == 3)
    (fail "partitioned token component reader or diagnostic field coverage changed")
  let componentByName = Components.withComponent "INTEGER_CHILD" (Left "missing") $ \tag -> do
        value <- either (Left . show) Right
          (Event.decodeCompleteArgumentChunks (Components.decode tag) ["()"])
        pure (L.toStrict (B.toLazyByteString (Components.encode tag value)))
  unless (componentByName == Right "INTEGER_CHILD()")
    (fail "partitioned component name dispatch changed empty contribution")
  let arguments = "(2.5,3.5,42)"
  forM_ [0 .. Bytes.length arguments] $ \split -> do
    streamed <- either (fail . show) pure (Event.decodeCompleteArgumentChunks Events.decodeVector
      [Bytes.take split arguments, Bytes.empty, Bytes.drop split arguments])
    unless (streamed.class_ == Names.Constructor_Value__CHOICE_uITEM 2.5 &&
        streamed.field_VECTOR__A_uB == Names.Type_A_uB 3.5 &&
        streamed.field_VECTOR__A_u_uB == Names.Type_A_u_uB 42)
      (fail "generated event constructor changed semantic fields across input chunks")
  aliasEvent <- either (fail . show) pure (Event.decodeCompleteArgumentChunks
    (Event.arguments 1 Events.decodeWrappedChoice) ["(ALIAS_CHOICE(DIST", "ANCE(2.)))"])
  unless (aliasEvent == Names.WrappedChoiceAliasChoice
    (Names.AliasChoice (Names.InnerChoiceDistance (Names.Distance 2))))
    (fail "generated event SELECT lost the nested alias")
  value <- either (fail . show) pure (decodeBytes Read.decodeVector "(2.5,3.5,42)")
  unless (value.class_ == Names.Constructor_Value__CHOICE_uITEM 2.5 &&
      value.field_VECTOR__A_uB == Names.Type_A_uB 3.5 &&
      value.field_VECTOR__A_u_uB == Names.Type_A_u_uB 42)
    (fail "allocated field/type/constructor names did not preserve decoded values")
  choice <- either (fail . show) pure (decodeBytes Read.decodeChoice ".ITEM.")
  unless (choice == Names.Constructor_Alternative__CHOICE__ITEM)
    (fail "enum alternative collided with the numeric constructor")
  nested <- either (fail . show) pure (decodeBytes Read.decodeOuterChoice "DISTANCE(2.)")
  unless (nested == Names.OuterChoiceInnerChoice (Names.InnerChoiceDistance (Names.Distance 2)))
    (fail "nested SELECT did not dispatch by its leaf type")
  let encoded = L.toStrict . B.toLazyByteString
      reference = Names.OuterChoiceInnerChoice (Names.InnerChoiceVector (Ref 7))
  unless (encoded (Write.encodeOuterChoice reference) == "#7")
    (fail "SELECT entity reference acquired a type wrapper")
  restored <- either (fail . show) pure (decodeBytes Read.decodeOuterChoice (encoded (Write.encodeOuterChoice nested)))
  unless (restored == nested) (fail "nested SELECT writer added a redundant type wrapper")
  unless (encoded (Write.encodeOuterChoice (Names.OuterChoiceDistance (Names.Distance 2))) ==
      encoded (Write.encodeOuterChoice nested))
    (fail "overlapping SELECT paths changed the selected leaf's encoding")
  alias <- either (fail . show) pure (decodeBytes Read.decodeWrappedChoice "ALIAS_CHOICE(DISTANCE(2.))")
  aliasRestored <- either (fail . show) pure (decodeBytes Read.decodeWrappedChoice (encoded (Write.encodeWrappedChoice alias)))
  unless (aliasRestored == alias) (fail "simple defined alias lost its required type wrapper")
  mapM_ (\source -> case decodeBytes Read.decodeOuterChoice source of
      Left _ -> pure ()
      Right _ -> fail "SELECT accepted a tag for an entity or nested SELECT")
    ["VECTOR(#7)", "INNER_CHOICE(DISTANCE(2.))"]
  putStrLn "Generated constructors: names, SELECT paths and exact alias-preserving NUMBER narrowing passed"
