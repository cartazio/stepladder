-- Author: Carter Schonwald
-- Generation-time grouping of the effective serialized attribute layout.
module Stepladder.Express.Layout
  ( RecordLayout(..), recordLayout, constructorArity, maxConstructorFields ) where

import Data.Foldable (toList)
import Stepladder.Express.Entity (Attribute)
import Stepladder.Express.Schema
import Stepladder.Express.Type (TypeName)

data RecordLayout = RecordLayout
  { inheritedRecord :: !(Maybe Declaration)
  , localParameters :: ![AttributeSlot]
  } deriving Show

maxConstructorFields :: Int
maxConstructorFields = 19

constructorArity :: RecordLayout -> Int
constructorArity (RecordLayout inherited parameters) =
  maybe 0 (const 1) inherited + length (filter ((== Supplied) . slotMode) parameters)

-- Reuse a parent only if its effective slots match exactly: same origin,
-- presence, narrowed type, name and computed/supplied mode, in wire order.
-- There is no inheritance traversal or field rearrangement in a loaded model.
recordLayout :: Declaration -> Either String RecordLayout
recordLayout declaration = do
  parameters <- either (Left . show) (Right . toList) (entityParameterSlots declaration)
  let flat = RecordLayout Nothing parameters
  if constructorArity flat <= maxConstructorFields then Right flat else do
    lineage <- either (Left . show) (Right . reverse . toList) (entityLineage declaration)
    choose parameters [parent | parent <- lineage, declarationName parent /= declarationName declaration]
  where
    choose _ [] = Left ("no schema-defined grouping below 20 fields for " ++ show (declarationName declaration))
    choose parameters (parent:rest) = do
      prefix <- either (Left . show) (Right . toList) (entityParameterSlots parent)
      let grouped = RecordLayout (Just parent) (drop (length prefix) parameters)
      if not (null prefix) && map signature prefix == map signature (take (length prefix) parameters)
         && constructorArity grouped <= maxConstructorFields
        then recordLayout parent >> Right grouped
        else choose parameters rest

signature :: AttributeSlot -> (TypeName, TypeName, Attribute TypeName, SlotMode)
signature slot = (declarationName (slotOrigin slot), slotOriginalName slot,
  fmap declarationName (slotAttribute slot), slotMode slot)
