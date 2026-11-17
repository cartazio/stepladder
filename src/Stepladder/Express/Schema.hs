{-# LANGUAGE DeriveTraversable #-}
-- | Bind the type and entity-layout declarations of one EXPRESS schema.
-- This is a declaration environment, not validation of a complete schema:
-- derived expressions, INVERSE/WHERE and imported scopes are separate.
module Stepladder.Express.Schema
  ( Schema, Declaration, DeclarationBody(..), BindingError(..), AliasError(..)
  , bindSchema, schemaSize, lookupDeclaration, declarationName, declarationBody
  , resolveAlias, LineageError(..), entityLineage
  , AttributeSlot(..), LayoutError(..), explicitAttributeSlots
  , SlotMode(..), entityParameterSlots, entityAttributeSlots
  , ParameterPlan(..), PlanError(..), compileEntityLayout
  ) where

import Control.Monad (foldM)
import qualified Data.ByteString as B
import Data.Foldable (toList)
import Data.Int (Int64)
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Data.Primitive.SmallArray
import Stepladder.Express.Entity
import Stepladder.Express.Type

data DeclarationBody reference
  = DefinedType !(TypeExpr reference)
  | EntityType !(EntityLayout reference)
  deriving (Eq, Show, Functor, Foldable, Traversable)

newtype Binding = Binding Int64 deriving (Eq, Ord)
data Schema = Schema !(Map.Map TypeName Binding)
  !(SmallArray (TypeName, DeclarationBody Binding))

-- | A declaration carries its owning schema. References cannot be looked up
-- accidentally in a different schema, and recursive entity graphs stay finite.
data Declaration = Declaration !Schema !Binding

instance Show Declaration where
  showsPrec precedence = showsPrec precedence . declarationName

data BindingError
  = DuplicateDeclaration !TypeName
  | UnknownDeclaration !TypeName !TypeName -- ^ Referring declaration, missing name.
  | ExpectedEntityDeclaration !TypeName !TypeName
  | EntityNameMismatch !TypeName !TypeName
  deriving (Eq, Show)

newtype AliasError = AliasCycle [TypeName] deriving (Eq, Show)

data LineageError
  = NotEntity !TypeName
  | InheritanceCycle ![TypeName]
  deriving (Eq, Show)

-- | Stable storage identity and the most recent declaration of a field.
-- Renaming or narrowing its type does not change its original identity.
data AttributeSlot = AttributeSlot
  { slotOrigin :: !Declaration
  , slotOriginalName :: !TypeName
  , slotDeclaration :: !Declaration
  , slotAttribute :: !(Attribute Declaration)
  , slotMode :: !SlotMode
  } deriving (Show)

-- | Computed inherited fields occupy a '*' parameter, not a supplied value.
data SlotMode = Supplied | Computed deriving (Eq, Show)

data LayoutError
  = LayoutLineage !LineageError
  | InvalidAttributeTarget !TypeName !TypeName !TypeName
  | AmbiguousAttributeTarget !TypeName !TypeName !TypeName
  | DuplicateAttribute !TypeName !TypeName
  deriving (Eq, Show)

-- | Semantic identity/constraints remain on the slot; the resolved type tells
-- a reader which scalar or aggregate decoder to use. Entity references and
-- SELECT alternatives stay schema-owned references rather than expanded trees.
data ParameterPlan = ParameterPlan
  { parameterSlot :: !AttributeSlot
  , parameterType :: !(TypeExpr Declaration)
  } deriving (Show)

data PlanError = PlanLayout !LayoutError | RecursiveValueType ![TypeName]
  deriving (Eq, Show)

-- | Compile once per entity kind, before reading its instances. Resolve aliases
-- inside aggregates, preserving bounds, optionality, uniqueness, and widths.
-- No numeric bounds or derived expressions are evaluated by this operation.
compileEntityLayout :: Declaration -> Either PlanError (SmallArray ParameterPlan)
compileEntityLayout declaration = do
  slots <- either (Left . PlanLayout) Right (entityParameterSlots declaration)
  traverse (\slot -> ParameterPlan slot <$> resolve Set.empty [] (attributeType (slotAttribute slot))) slots
  where
    resolve seen path expression = case expression of
      NamedType target@(Declaration schema binding) -> case snd (entryAt schema binding) of
        EntityType _ -> Right (NamedType target)
        DefinedType body
          | Set.member binding seen -> Left (RecursiveValueType (reverse (declarationName target:path)))
          | otherwise -> resolve (Set.insert binding seen) (declarationName target:path)
              (fmap (Declaration schema) body)
      ArrayType bounds presence uniqueness element ->
        ArrayType bounds presence uniqueness <$> resolve seen path element
      ListType bounds uniqueness element -> ListType bounds uniqueness <$> resolve seen path element
      SetType bounds element -> SetType bounds <$> resolve seen path element
      BagType bounds element -> BagType bounds <$> resolve seen path element
      -- SELECT is a finite dispatch table even when alternatives refer back to
      -- it. The selected branch is resolved when compiling that branch's decoder.
      _ -> Right expression

-- | Flatten explicit declarations in inherited parameter order. A qualified
-- redeclaration resolves in the named ancestor's scope, including inherited or
-- renamed fields. It replaces the slot, never appends one. This view ignores
-- derived headers; use 'entityParameterSlots' to mark computed '*' positions.
explicitAttributeSlots :: Declaration -> Either LayoutError (SmallArray AttributeSlot)
explicitAttributeSlots = attributeSlots False False

-- | Include the schema's derived headers when assigning serialized slots.
-- Newly derived attributes have no slot; redeclared explicit attributes keep
-- their position, marked 'Computed'. The caller must have supplied the complete
-- derived headers in each 'EntityLayout'; expressions are not evaluated here.
entityParameterSlots :: Declaration -> Either LayoutError (SmallArray AttributeSlot)
entityParameterSlots = attributeSlots True False

-- | All explicit and derived attributes, including newly derived observations
-- which have no Part 21 parameter. Shares inheritance/redeclaration resolution
-- with the wire-layout views; INVERSE attributes remain in the retained source.
entityAttributeSlots :: Declaration -> Either LayoutError (SmallArray AttributeSlot)
entityAttributeSlots = attributeSlots True True

attributeSlots :: Bool -> Bool -> Declaration -> Either LayoutError (SmallArray AttributeSlot)
attributeSlots includeDerived includeNewDerived declaration = do
  lineage <- either (Left . LayoutLineage) Right (entityLineage declaration)
  (_, _, slots, order) <- foldM addEntity (Map.empty, Map.empty, Map.empty, []) lineage
  pure (smallArrayFromList [slots Map.! key | key <- reverse order])
  where
    addEntity (scopes, ancestry, slots, order) owner = case declarationBody owner of
      DefinedType _ -> Left (LayoutLineage (NotEntity (declarationName owner)))
      EntityType entity -> do
        let name = declarationName owner
            parents = map declarationName (toList (entitySupertypes entity))
            inherited = Map.unionsWith Set.union [scopes Map.! parent | parent <- parents]
            ancestors = Set.unions [Set.insert parent (ancestry Map.! parent) | parent <- parents]
        explicit <- foldM (addAttribute Supplied owner scopes ancestors)
          (inherited, slots, order) (entityExplicitAttributes entity)
        (scope, updated, ordered) <- if includeDerived
          then foldM (\state (DerivedHeader label valueType) ->
            addAttribute Computed owner scopes ancestors state (Attribute label Required valueType))
            explicit (entityDerivedHeaders entity)
          else Right explicit
        pure (Map.insert name scope scopes, Map.insert name ancestors ancestry, updated, ordered)
    addAttribute mode owner scopes ancestors (scope, slots, order) attribute =
      let ownerName = declarationName owner in
      case attributeName attribute of
        DeclaredAttribute rawName ->
          let name = canonical rawName
              key = (ownerName, name)
          in if Map.member name scope then Left (DuplicateAttribute ownerName name)
             else Right (Map.insert name (Set.singleton key) scope,
               Map.insert key (AttributeSlot owner name owner attribute mode) slots,
               if mode == Supplied || includeNewDerived then key:order else order)
        RedeclaredAttribute target rawName renamed -> do
          let targetName = declarationName target
              name = canonical rawName
              bad = InvalidAttributeTarget ownerName targetName name
          keys <- if Set.member targetName ancestors
            then maybe (Left bad) Right (Map.lookup targetName scopes >>= Map.lookup name)
            else Left bad
          key <- case Set.toList keys of
            [one] -> Right one
            _ -> Left (AmbiguousAttributeTarget ownerName targetName name)
          previous <- maybe (Left bad) Right (Map.lookup key slots)
          let newName = maybe name canonical renamed
              withoutOld = Map.mapMaybe (\values ->
                let rest = Set.delete key values in if Set.null rest then Nothing else Just rest) scope
          Right (Map.insertWith Set.union newName (Set.singleton key) withoutOld,
            Map.insert key (previous {slotDeclaration = owner, slotAttribute = attribute, slotMode = mode}) slots, order)

-- | Ancestors before descendants, visiting parents in SUBTYPE OF order.
-- A shared ancestor contributes once, at its first visit. This is the entity
-- traversal for Part 21 internal mapping, not a flattened attribute layout:
-- redeclarations and derived slots still require their own treatment.
-- References stay inside the declaration's owning schema. Only inheritance
-- edges are traversed, so recursive entity-valued attributes are harmless.
entityLineage :: Declaration -> Either LineageError (SmallArray Declaration)
entityLineage (Declaration schema root) = do
  (_, reversed) <- visit Set.empty [] (Set.empty, []) root
  pure (smallArrayFromList (reverse reversed))
  where
    visit active path state@(done, ordered) binding
      | Set.member binding active =
          Left (InheritanceCycle (reverse (name:path)))
      | Set.member binding done = Right state
      | otherwise = case snd (entryAt schema binding) of
          DefinedType _ -> Left (NotEntity name)
          EntityType entity -> do
            (finished, ancestors) <- foldM
              (visit (Set.insert binding active) (name:path))
              (done, ordered) (entitySupertypes entity)
            pure (Set.insert binding finished, Declaration schema binding:ancestors)
      where name = fst (entryAt schema binding)

-- | Bind forward references once. Exact entity identity and aliases remain
-- explicit; equal declaration bodies do not merge declarations.
bindSchema :: [(TypeName, DeclarationBody TypeName)] -> Either BindingError Schema
bindSchema input = do
  names <- foldM insert Map.empty (zip [0..] input)
  entries <- traverse (bind names) input
  let schema = Schema names (smallArrayFromList entries)
  mapM_ (checkEntityReferences schema) entries
  pure schema
  where
    insert names (index, (rawName, _)) =
      let name = canonical rawName in
      if Map.member name names then Left (DuplicateDeclaration name)
      else Right (Map.insert name (Binding index) names)
    bind names (rawName, body) = do
      let owner = canonical rawName
      case body of
        EntityType entity | canonical (entityTypeName entity) /= owner ->
          Left (EntityNameMismatch owner (entityTypeName entity))
        _ -> pure ()
      bound <- traverse (\rawTarget ->
        let target = canonical rawTarget in
        maybe (Left (UnknownDeclaration owner target)) Right (Map.lookup target names)) body
      pure (owner, bound)

schemaSize :: Schema -> Int
schemaSize (Schema _ entries) = sizeofSmallArray entries

lookupDeclaration :: TypeName -> Schema -> Maybe Declaration
lookupDeclaration name schema@(Schema names _) =
  Declaration schema <$> Map.lookup (canonical name) names

declarationName :: Declaration -> TypeName
declarationName (Declaration schema binding) = fst (entryAt schema binding)

-- | Inspect one declaration layer. References are views into the same schema;
-- following a reference is explicit and does not expand its descendants.
declarationBody :: Declaration -> DeclarationBody Declaration
declarationBody (Declaration schema binding) =
  fmap (Declaration schema) (snd (entryAt schema binding))

-- | Follow only direct named aliases. Collections, SELECTs, and entity
-- references are boundaries, not recursively unfolded trees.
resolveAlias :: Declaration -> Either AliasError Declaration
resolveAlias = go Set.empty []
  where
    go seen path declaration@(Declaration schema binding)
      | Set.member binding seen = Left (AliasCycle (reverse (declarationName declaration:path)))
      | otherwise = case snd (entryAt schema binding) of
          DefinedType (NamedType target) ->
            go (Set.insert binding seen) (declarationName declaration:path) (Declaration schema target)
          _ -> Right declaration

entryAt :: Schema -> Binding -> (TypeName, DeclarationBody Binding)
entryAt (Schema _ entries) (Binding index) = indexSmallArray entries (fromIntegral index)

checkEntityReferences :: Schema -> (TypeName, DeclarationBody Binding) -> Either BindingError ()
checkEntityReferences schema (owner, EntityType entity) =
  mapM_ requireEntity (toList (entitySupertypes entity)
    ++ maybe [] toList (entitySubtypeConstraint entity)
    ++ concatMap (toList . attributeName) (toList (entityExplicitAttributes entity))
    ++ concatMap (toList . derivedName) (toList (entityDerivedHeaders entity)))
  where
    requireEntity binding = case entryAt schema binding of
      (_, EntityType _) -> Right ()
      (name, _) -> Left (ExpectedEntityDeclaration owner name)
checkEntityReferences _ _ = Right ()

canonical :: TypeName -> TypeName
canonical (TypeName name) = TypeName (B.map upper name)
  where upper byte | byte >= 97 && byte <= 122 = byte - 32
                   | otherwise = byte
