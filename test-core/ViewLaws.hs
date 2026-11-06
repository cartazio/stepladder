{-# LANGUAGE OverloadedStrings #-}
module ViewLaws (checkViews) where

import Control.Monad (unless)
import Data.Foldable (toList)
import Data.Int (Int64)
import Data.List.NonEmpty (NonEmpty(..))
import qualified Data.Text as Text
import Stepladder.Core
import Stepladder.Types

checkViews :: IO ()
checkViews = do
  let large = toInteger (maxBound :: Int64) + 1
      leaves =
        [IntegerValue (-large), IntegerValue 0, IntegerValue large
        , RealValue "1.", RealValue "1.234567890123456789"
        , StringValue "", StringValue "😀😀", StringValue "long string value"
        , Enumeration "T", Enumeration "LONG_ENUMERATION"
        , BinaryValue "0F", BinaryValue "0ABCDEF012345"
        , Reference (EntityId 1), Reference (EntityId large), Omitted, Derived
        , Aggregate [], Aggregate [Typed "MEASURE" (RealValue "-0.")]]
      fields = leaves ++ [Aggregate leaves, Typed "LONG_TYPE_NAME" (Aggregate leaves)]
      records = Record "A" fields :| [Record "LONG_RECORD_NAME" [Aggregate fields]]
      simple = Entity (EntityId 7) (Record "A" fields :| [])
      document = StepFile [Record "HEADER_ONLY" []]
        (DataSection Nothing [simple, simple, Entity (EntityId 9) records] :|
          [DataSection (Just [StringValue "section"]) [Entity (EntityId 11) records]])
  core <- either (fail . show) pure (share document)
  let actual = reverse (foldCoreRecords collect [] core)
      expected = concatMap sectionRecords (toList (dataSections document))
  unless (actual == expected) (fail "Core views changed binding order, record form or value meaning")
  monadic <- foldCoreRecordsM (\acc identifier record -> pure (collect acc identifier record)) [] core
  unless (reverse monadic == expected) (fail "monadic Core traversal changed order")
  let stopped = foldCoreRecordsM (\n _ _ -> if n == (2 :: Int) then Left n else Right (n+1)) 0 core
  unless (stopped == Left 2) (fail "monadic Core traversal ignored early failure")
  let names = ["", "A", "a", "12345678", "123456789", "😀😀", "😀😀x", "éééé", "LONG_RECORD_NAME"]
      nameDocument = StepFile [] (DataSection Nothing
        [Entity (EntityId 1) (Record name [] :| []) | name <- names] :| [])
      slicedNames = map (Text.drop 1 . ("x" <>)) names
  nameCore <- either (fail . show) pure (share nameDocument)
  foldCoreRecordsM (\() _ record ->
    unless (all (\query -> coreRecordHasName query record == (query == coreRecordName record))
      (names ++ slicedNames)) (fail "packed name predicate disagrees with Text equality")) () nameCore
  -- Retain a view independently of traversal. Its owner is intrinsic, not a
  -- caller-supplied table, so inspecting another Core cannot redirect handles.
  other <- either (fail . show) pure (share (StepFile [] (DataSection Nothing [] :| [])))
  unless (foldCoreRecords (\n _ _ -> n+1) (0 :: Int) other == 0)
    (fail "empty Core traversal visited a record")
  case foldCoreRecords (\_ _ record -> Just record) Nothing core of
    Nothing -> fail "missing retained view"
    Just record -> unless (coreRecordName record == "LONG_RECORD_NAME"
      && values (coreRecordValues record) == [Aggregate fields])
      (fail "retained record view lost its owner")
  putStrLn "Core views: scalar tags, nested values, bounds, source order and simple/complex bindings passed"
  where
    collect acc identifier record =
      (identifier, coreRecordForm record, Record (coreRecordName record)
        (values (coreRecordValues record))) : acc
    sectionRecords section = concatMap entityRecordsWithForm (sectionEntities section)
    entityRecordsWithForm entity =
      let records = toList (entityRecords entity)
          form = if length records == 1 then SimpleRecord else ComplexComponent
      in [(entityId entity, form, record) | record <- records]
    values fields
      | missing (-1) && missing (coreValuesLength fields) =
          [value child | i <- [0 .. coreValuesLength fields - 1]
                       , Just child <- [coreValueAt fields i]]
      | otherwise = error "Core view accepted an out-of-bounds field"
      where missing i = case coreValueAt fields i of Nothing -> True; Just _ -> False
    value cursor = case viewCoreValue cursor of
      IntegerView x -> IntegerValue x
      RealView x -> RealValue x
      StringView x -> StringValue x
      EnumerationView x -> Enumeration x
      BinaryView x -> BinaryValue x
      ReferenceView x -> Reference x
      AggregateView children -> Aggregate (values children)
      TypedView name child -> Typed name (value child)
      OmittedView -> Omitted
      DerivedView -> Derived
