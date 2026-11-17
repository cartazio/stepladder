-- Author: Carter Schonwald
-- Correspondence between an edition's wire fields and the chosen common entity.
-- This is codec planning, not a semantic-equivalence checker or strict validator.
module Stepladder.Express.Mapping
  ( AttributeKey, attributeKey, EntityMapping(..), mapEntityFields, missingTextWrappers
  ) where

import Control.Monad (unless)
import Data.Foldable (toList)
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Stepladder.Express.Entity
import Stepladder.Express.Schema
import Stepladder.Express.Type

type AttributeKey = (TypeName, TypeName)

attributeKey :: AttributeSlot -> AttributeKey
attributeKey slot = (declarationName (slotOrigin slot), slotOriginalName slot)

data EntityMapping = EntityMapping
  { wireEntity :: !Declaration
  , commonEntity :: !Declaration
  -- In wire order. A computed wire marker carries no value.
  , mappedFields :: ![(AttributeSlot, Maybe AttributeSlot)]
  -- Common optional fields which this encoding does not carry.
  , absentFields :: ![AttributeSlot]
  } deriving Show

-- | The caller chooses corresponding entities. Within those entities, explicit
-- renames take precedence; otherwise an unambiguous effective field name matches
-- across inherited/factored layouts. Qualified identities are never discarded.
-- No old value is silently dropped and no missing required value is fabricated.
mapEntityFields :: [(AttributeKey, AttributeKey)] -> Declaration -> Declaration
                -> Either String EntityMapping
mapEntityFields renames wire common = do
  source <- parameters wire
  target <- parameters common
  let sourceKeys = Set.fromList (map attributeKey source)
      targetKeys = Set.fromList (map attributeKey target)
      renamed = Map.fromList renames
      targetByKey = Map.fromList [(attributeKey slot, slot) | slot <- target]
      targetByLabel = Map.fromListWith (++) [(label slot, [slot]) | slot <- target]
  unless (Map.size renamed == length renames) (Left "duplicate source field mapping")
  unless (Set.size (Set.fromList (map snd renames)) == length renames)
    (Left "duplicate target field mapping")
  unless (all (\(a,b) -> Set.member a sourceKeys && Set.member b targetKeys) renames)
    (Left "field mapping names an absent source or target slot")
  matched <- traverse (match renamed targetByKey targetByLabel) source
  let mapped = [slot | (_,Just slot) <- matched]
      used = Set.fromList (map attributeKey mapped)
      absent = [slot | slot <- target, slotMode slot == Supplied,
                      Set.notMember (attributeKey slot) used]
  unless (Set.size used == length mapped) (Left "two wire fields map to one common field")
  mapM_ (\slot -> unless (attributePresence (slotAttribute slot) == Optional ||
    maybe False (const True) (missingTextWrappers (attributeType (slotAttribute slot))))
    (Left ("common field needs an absence-capable representation or an explicit adapter: " ++
      show (attributeKey slot)))) absent
  pure (EntityMapping wire common matched absent)
  where
    parameters = either (Left . show) (Right . toList) . entityParameterSlots
    label slot = case attributeName (slotAttribute slot) of
      DeclaredAttribute name -> name
      RedeclaredAttribute _ name renamed -> maybe name id renamed
    match renamed byKey byLabel slot = do
      candidate <- case Map.lookup (attributeKey slot) renamed of
        Just key -> Right (Just (byKey Map.! key))
        Nothing -> case Map.lookup (attributeKey slot) byKey of
          Just exact -> Right (Just exact)
          Nothing -> case Map.findWithDefault [] (label slot) byLabel of
            [] -> Right Nothing
            [one] -> Right (Just one)
            _ -> Left ("ambiguous common field; supply a qualified mapping: " ++ show (attributeKey slot))
      case (slotMode slot, candidate) of
        (Computed, Nothing) -> Right (slot, Nothing)
        (Computed, Just target) | slotMode target == Computed -> Right (slot, Nothing)
        -- The old wire supplies only '*'. Retain absence in shared storage;
        -- absentFields makes its writer reject a supplied value rather than
        -- silently replacing that value (and possibly its reference ID) by '*'.
        (Computed, Just target) | slotMode target == Supplied,
          attributePresence (slotAttribute target) == Optional -> Right (slot, Nothing)
        (Supplied, Just target) | slotMode target == Supplied -> do
          unless (attributePresence (slotAttribute slot) /= Optional ||
                  attributePresence (slotAttribute target) == Optional)
            (Left ("optional wire field needs an absence-capable common field: " ++ show (attributeKey slot)))
          pure (slot, Just target)
        _ -> Left ("field needs an explicit value/derived adapter: " ++ show (attributeKey slot))

-- TextValue already represents absence independently of schema optionality.
-- Return the actual newtype wrappers needed to construct/match MissingText.
missingTextWrappers :: TypeExpr Declaration -> Maybe [Declaration]
missingTextWrappers = go Set.empty
  where
    go _ (StringType _) = Just []
    go seen (NamedType declaration)
      | Set.member (declarationName declaration) seen = Nothing
      | otherwise = case declarationBody declaration of
          DefinedType body -> (declaration :) <$> go (Set.insert (declarationName declaration) seen) body
          _ -> Nothing
    go _ _ = Nothing
