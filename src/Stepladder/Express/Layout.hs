{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Generation-time grouping of the effective serialized attribute layout.
module Stepladder.Express.Layout
  ( RecordLayout(..), recordLayout, componentParameters, constructorArity, maxConstructorFields
  , ParentView(..), FieldView(..), immediateParentViews
  , Extent(..), aggregateExtent, literalBound
  , ExternalComponent(..), externalComponents
  , CompositeLayout(..), composeLayout
  ) where

import Control.Monad (foldM)
import qualified Data.ByteString.Char8 as B
import Data.Foldable (toList)
import Data.List (sortOn)
import Data.List.NonEmpty (NonEmpty)
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Stepladder.Express.Entity (Attribute, entitySupertypes)
import Stepladder.Express.Schema
import Stepladder.Express.Type (TypeName, TypeExpr(..), Bounds(..), BoundExpr(..))
import qualified Stepladder.Express.Expression as E

-- | Cardinality knowledge available before reading instances. Unresolved
-- expressions remain in the source TypeExpr; this classification never guesses
-- their values. A bounded extent does not imply a particular storage strategy.
data Extent = ExactExtent !Integer | BoundedExtent !Integer !Integer
            | UnboundedExtent !Integer | UnresolvedExtent
  deriving (Eq, Show)

aggregateExtent :: TypeExpr reference -> Either String (Maybe Extent)
aggregateExtent expression = case expression of
  ArrayType (Bounds lower upper) _ _ _ -> Just <$> case (literalBound lower, literalBound upper) of
    (Just lo, Just hi)
      | hi < lo -> Left "array upper index precedes lower index"
      | otherwise -> Right (ExactExtent (hi - lo + 1))
    _ -> Right UnresolvedExtent
  ListType bounds _ _ -> Just <$> cardinality bounds
  SetType bounds _ -> Just <$> cardinality bounds
  BagType bounds _ -> Just <$> cardinality bounds
  _ -> Right Nothing
  where
    unbounded (BoundExpr (E.Expression _ (E.Constant E.Indeterminate))) = True
    unbounded _ = False
    cardinality Nothing = Right (UnboundedExtent 0)
    cardinality (Just (Bounds lower upper)) = case (literalBound lower, literalBound upper) of
      (Just lo, _) | lo < 0 -> Left "negative aggregate minimum cardinality"
      (_, Just hi) | hi < 0 -> Left "negative aggregate maximum cardinality"
      (Just lo, Just hi)
        | hi < lo -> Left "aggregate maximum cardinality below minimum"
        | hi == lo -> Right (ExactExtent lo)
        | otherwise -> Right (BoundedExtent lo hi)
      (Just lo, Nothing) | unbounded upper -> Right (UnboundedExtent lo)
      _ -> Right UnresolvedExtent

-- | Recognize only an explicitly written integer bound. This is not a
-- substitute for contextual expression evaluation: names and arithmetic remain
-- unresolved until the schema compiler evaluates them.
literalBound :: BoundExpr -> Maybe Integer
literalBound (BoundExpr expression) = integer expression
  where
    integer (E.Expression _ node) = case node of
      E.Literal E.IntegerLiteral text -> case B.readInteger text of
        Just (value,rest) | B.null rest -> Just value
        _ -> Nothing
      E.Unary E.Negative value -> negate <$> integer value
      E.Unary E.Positive value -> integer value
      E.Parenthesized value -> integer value
      _ -> Nothing

data RecordLayout = RecordLayout
  { inheritedRecord :: !(Maybe Declaration)
  , localParameters :: ![AttributeSlot]
  } deriving Show

-- | One immediate parent and its serialized field vocabulary, in parent order.
-- This is generation-time correspondence, not proof of a value coercion.
data ParentView = ParentView !Declaration ![FieldView] deriving Show

-- | Parent declaration followed by the child's effective declaration of the
-- same field. Keep both: redeclarations may rename, narrow, or derive a field.
-- Computed slots do not imply that an observable value is stored or evaluated.
data FieldView = FieldView !AttributeSlot !AttributeSlot deriving Show

immediateParentViews :: Declaration -> Either String [ParentView]
immediateParentViews child = do
  childSlots <- parameters child
  let byIdentity = Map.fromList [(identity slot, slot) | slot <- childSlots]
      project slot = case Map.lookup (identity slot) byIdentity of
        Just effective -> Right (FieldView slot effective)
        Nothing -> Left ("missing inherited field " ++ show (identity slot))
      parentView parent = do
        slots <- parameters parent
        ParentView parent <$> traverse project slots
  case declarationBody child of
    EntityType entity -> traverse parentView (toList (entitySupertypes entity))
    DefinedType _ -> Left ("expected entity parent view for " ++ show (declarationName child))
  where
    parameters = either (Left . show) (Right . toList) . entityParameterSlots
    identity slot = (declarationName (slotOrigin slot), slotOriginalName slot)

maxConstructorFields :: Int
maxConstructorFields = 19

-- | Part 21 12.2.5.3 and 12.2.8: an externally mapped component carries
-- only attributes introduced by this declaration. Redeclarations remain at
-- their original supertype position; empty ancestor components still exist.
-- A later component may redeclare these fields as derived, so this is the
-- declared layout, not a claim that all fields must be supplied in an instance.
componentParameters :: Declaration -> Either String [AttributeSlot]
componentParameters declaration = do
  slots <- either (Left . show) (Right . toList) (entityParameterSlots declaration)
  pure [slot | slot <- slots, declarationName (slotOrigin slot) == declarationName declaration]

-- | One external wire component of a known named leaf. Each field carries its
-- zero-based position in that leaf's full parameter layout and its effective
-- declaration, including descendant narrowing and derived '*' markers.
-- These are generation-time lists; no per-instance mapping is implied.
data ExternalComponent = ExternalComponent !Declaration ![(Int, AttributeSlot)]
  deriving Show

-- | A schema-owned intersection of entity interfaces. Leaves are irredundant
-- and sorted. Each inherited field occurs once. Composite parameter positions
-- follow external component order; no named leaf's internal order is implied.
-- This calculates storage/wire correspondence, not EXPRESS constraint validity.
data CompositeLayout = CompositeLayout
  { compositeLeaves :: ![Declaration]
  , compositeRecords :: ![ExternalComponent]
  } deriving Show

composeLayout :: Schema -> NonEmpty TypeName -> Either String CompositeLayout
composeLayout schema requested = do
  selected <- traverse resolve (toList requested)
  families <- traverse lineage selected
  let declarations = Map.fromList [(declarationName owner, owner) | family <- families, owner <- family]
      ancestors = Set.fromList [declarationName owner | (leaf, family) <- zip selected families,
                                owner <- family, declarationName owner /= declarationName leaf]
      leaves = Map.elems (Map.fromList [(declarationName owner, owner) | owner <- selected,
                              Set.notMember (declarationName owner) ancestors])
  inherited <- traverse parameters leaves
  effective <- foldM insert Map.empty (concat inherited)
  components <- traverse (component effective) (Map.elems declarations)
  let numbered = snd (foldl' number (0, []) components)
  pure (CompositeLayout leaves (reverse numbered))
  where
    resolve name = maybe (Left ("unknown composite entity " ++ show name)) Right (lookupDeclaration name schema)
    lineage = either (Left . show) (Right . toList) . entityLineage
    parameters = either (Left . show) (Right . toList) . entityParameterSlots
    identity slot = (declarationName (slotOrigin slot), slotOriginalName slot)
    insert fields slot = case Map.lookup (identity slot) fields of
      Nothing -> Right (Map.insert (identity slot) slot fields)
      Just prior -> do
        chosen <- specific prior slot
        pure (Map.insert (identity slot) chosen fields)
    specific prior current
      | declarationName (slotDeclaration prior) == declarationName (slotDeclaration current) = Right prior
      | otherwise = do
          priorAncestors <- map declarationName <$> lineage (slotDeclaration prior)
          currentAncestors <- map declarationName <$> lineage (slotDeclaration current)
          if declarationName (slotDeclaration prior) `elem` currentAncestors then Right current
          else if declarationName (slotDeclaration current) `elem` priorAncestors then Right prior
          else Left ("incomparable redeclarations of " ++ show (identity current) ++ " by " ++
            show (declarationName (slotDeclaration prior), declarationName (slotDeclaration current)))
    component effective owner = do
      declared <- componentParameters owner
      fields <- traverse (\slot -> maybe (Left "missing composite field") Right
        (Map.lookup (identity slot) effective)) declared
      pure (owner, fields)
    number (!offset, records) (owner, fields) =
      let !next = offset + length fields
      in (next, ExternalComponent owner (zip [offset..] fields) : records)

-- | Part 21 external mapping for the ancestry of one named entity. Preserve
-- empty components and sort by canonical entity name, not inheritance order.
-- A combination of incomparable leaves requires a separate composition step.
externalComponents :: Declaration -> Either String [ExternalComponent]
externalComponents declaration = do
  lineage <- either (Left . show) (Right . toList) (entityLineage declaration)
  slots <- either (Left . show) (Right . toList) (entityParameterSlots declaration)
  let byOrigin = Map.fromListWith (flip (++))
        [(declarationName (slotOrigin slot), [(position, slot)])
        | (position, slot) <- zip [0..] slots]
  pure [ExternalComponent owner (Map.findWithDefault [] (declarationName owner) byOrigin)
       | owner <- sortOn declarationName lineage]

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
