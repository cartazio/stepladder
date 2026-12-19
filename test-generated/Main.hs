{-# LANGUAGE OverloadedStrings, OverloadedRecordDot #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (unless, forM_)
import qualified GeneratedNaming as Names
import qualified GeneratedNamingDecode as Read
import qualified GeneratedNamingEncode as Write
import qualified GeneratedNamingExternal as External
import qualified GeneratedNamingRecords as RecordRead
import qualified Stepladder.Model.RecordDecoder as Records
import qualified GeneratedNamingEvents as Events
import qualified GeneratedNamingDispatch as Dispatch
import qualified Stepladder.Model.EventDecoder as Event
import qualified Data.ByteString as Bytes
import qualified Data.ByteString.Builder as B
import qualified Data.ByteString.Lazy as L
import Data.Primitive.PrimArray (sizeofPrimArray, indexPrimArray)
import Data.Primitive.SmallArray (sizeofSmallArray, indexSmallArray)
import Stepladder.Model.Decoder (decodeBytes)
import Stepladder.Model.Types (Ref(..))

main :: IO ()
main = do
  -- Alternate dispatch and atom suspensions, including forwarded events.
  let mixedSuspensions = Event.arguments 3 $
        (,,) <$> Event.optional Event.integer64
             <*> Event.derivedOr 0 Event.integer64 <*> Event.real
  forM_ [("($,*,2.5)", (Nothing, 0, 2.5)),
         ("(7,8,9.)", (Just 7, 8, 9))] $ \(source, expected) -> do
    let partitions = [ [Bytes.take split source, Bytes.empty, Bytes.drop split source]
                     | split <- [0 .. Bytes.length source] ]
                     ++ [map Bytes.singleton (Bytes.unpack source)]
    forM_ partitions $ \pieces ->
      unless (Event.decodeArgumentChunks mixedSuspensions pieces == Right expected)
        (fail "tagged suspension lost or duplicated a forwarded event")
  forM_ ["()", "(1,2)", "(1", "(1))"] $ \source ->
    forM_ [0 .. Bytes.length source] $ \split ->
      case Event.decodeArgumentChunks (Event.arguments 1 Event.integer64)
          [Bytes.take split source, Bytes.empty, Bytes.drop split source] of
        Left _ -> pure ()
        Right _ -> fail "argument completion accepted missing, extra, or incomplete fields"
  -- Empty aggregates never invoke their element decoder. Nonempty aggregates
  -- must reject an element decoder that leaves the forwarded event unconsumed.
  let nestedPacked = Event.arguments 1 (Event.array (Event.packedArray Event.real))
      nestedSource = "(((1.,2.),(),(3.)))"
  forM_ [0 .. Bytes.length nestedSource] $ \split -> do
    rows <- either (fail . show) pure (Event.decodeArgumentChunks nestedPacked
      [Bytes.take split nestedSource, Bytes.empty, Bytes.drop split nestedSource])
    let unpacked = [ [indexPrimArray row j | j <- [0 .. sizeofPrimArray row - 1]]
                   | i <- [0 .. sizeofSmallArray rows - 1], let row = indexSmallArray rows i ]
    unless (unpacked == [[1,2],[],[3]])
      (fail "packed suspension lost nested rows or empty aggregates")
  let stationary = Event.arguments 1 (Event.packedArray (pure (0 :: Int)))
      dormant = Event.arguments 1 (Event.packedArray
        (error "empty aggregate forced its decoder" `asTypeOf` pure (0 :: Int)))
  forM_ [0 .. 4] $ \split ->
    case Event.decodeArgumentChunks dormant
      [Bytes.take split "(())", Bytes.empty, Bytes.drop split "(())"] of
      Right values | sizeofPrimArray values == 0 -> pure ()
      _ -> fail "empty packed aggregate invoked its element decoder"
  forM_ [0 .. 5] $ \split ->
    case Event.decodeArgumentChunks stationary
      [Bytes.take split "((1))", Bytes.empty, Bytes.drop split "((1))"] of
      Left (Event.Expected "event-consuming element decoder") -> pure ()
      _ -> fail "packed aggregate accepted an unconsumed forwarded event"
  case Records.decodeComplexChunks (Records.branch (const (Just (pure ())))) ["()"] of
    Left _ -> pure ()
    Right _ -> fail "end-aware protocol accepted an empty external entity"
  let fieldDecoder = Event.arguments 1 (Event.derivedOr Nothing (Just <$> Event.reference))
  forM_ [("(*)", Nothing), ("(#42)", Just (Ref 42 :: Ref Names.Vector))] $ \(source, expected) ->
    forM_ [0 .. Bytes.length source] $ \split ->
      unless (Event.decodeArgumentChunks fieldDecoder
          [Bytes.take split source, Bytes.empty, Bytes.drop split source] == Right expected)
        (fail "pending attribute confused a derived marker and a supplied reference")
  case Event.decodeArgumentChunks fieldDecoder ["($)"] of
    Left _ -> pure ()
    Right _ -> fail "pending required attribute accepted an absent value"
  let fromName = Dispatch.withEntity "INTEGER_CHILD" (Left "unknown entity") $ \tag -> do
        value <- either (Left . show) Right
          (Event.decodeArgumentChunks (Dispatch.eventDecoder tag) ["(9007199254740993.0)"])
        pure (L.toStrict (B.toLazyByteString (Dispatch.encodeRecord tag value)))
  unless (fromName == Right "INTEGER_CHILD(9007199254740993)")
    (fail "result-indexed name dispatch lost the concrete constructor or encoder")
  unless (Dispatch.withEntity "UNKNOWN_ENTITY" True (\_ -> False))
    (fail "unknown entity selected a constructor")
  let exact = Names.WholeAlias (Names.WholeValue 9007199254740993)
      integerSource = "(9007199254740993.0)"
  directInteger <- either (fail . show) pure (decodeBytes Read.decodeIntegerChild integerSource)
  unless (L.toStrict (B.toLazyByteString (External.encodeIntegerChild directInteger)) ==
      "(INTEGER_CHILD()NUMERIC_PARENT(9007199254740993))")
    (fail "external writer lost inherited numeric narrowing or empty child component")
  unless (directInteger.numericPayload == exact) (fail "aliased NUMBER narrowing lost exact integer")
  let externalInteger = "(INTEGER_CHILD()NUMERIC_PARENT(9007199254740993.0))"
  forM_ [0 .. Bytes.length externalInteger] $ \split -> do
    value <- either (fail . show) pure (Records.decodeComplexChunks RecordRead.decodeIntegerChild
      [Bytes.take split externalInteger, Bytes.empty, Bytes.drop split externalInteger])
    unless (value.numericPayload == exact) (fail "generated external reader rounded narrowed NUMBER")
    let saved = L.toStrict (B.toLazyByteString (External.encodeIntegerChild value))
    restored <- either (fail . show) pure (Records.decodeComplexChunks RecordRead.decodeIntegerChild
      (map Bytes.singleton (Bytes.unpack saved)))
    unless (restored.numericPayload == exact) (fail "generated external semantic roundtrip changed value")
  forM_ [0 .. Bytes.length integerSource] $ \split -> do
    streamedInteger <- either (fail . show) pure (Event.decodeArgumentChunks Events.decodeIntegerChild
      [Bytes.take split integerSource, Bytes.empty, Bytes.drop split integerSource])
    unless (streamedInteger.numericPayload == exact) (fail "event aliased NUMBER narrowing lost exact integer")
    let saved = L.toStrict (B.toLazyByteString (Write.encodeIntegerChild streamedInteger))
    restored <- either (fail . show) pure (decodeBytes Read.decodeIntegerChild saved)
    unless (restored.numericPayload == exact) (fail "aliased integer writer changed value")
  let arguments = "(2.5,3.5,42)"
  forM_ [0 .. Bytes.length arguments] $ \split -> do
    streamed <- either (fail . show) pure (Event.decodeArgumentChunks Events.decodeVector
      [Bytes.take split arguments, Bytes.empty, Bytes.drop split arguments])
    unless (streamed.class_ == Names.Constructor_Value__CHOICE_uITEM 2.5 &&
        streamed.field_VECTOR__A_uB == Names.Type_A_uB 3.5 &&
        streamed.field_VECTOR__A_u_uB == Names.Type_A_u_uB 42)
      (fail "generated event constructor changed semantic fields across input chunks")
  aliasEvent <- either (fail . show) pure (Event.decodeArgumentChunks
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
