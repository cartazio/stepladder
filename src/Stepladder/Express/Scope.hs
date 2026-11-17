-- Author: Carter Schonwald
-- Declaration scopes for elaboration, not runtime activation records. Collect
-- a complete frame before looking up references, so source order does not turn
-- forward references into missing names. Parent frames are shared, never tied
-- back to their children. Entity inheritance and expression binders are separate.
module Stepladder.Express.Scope
  ( Scope, Scoped, definingScope, scopedValue, Binding(..), ScopeError(..), EnumerationMember
  , enumerationType, enumerationOrdinal
  , BindingAddress, bindingAddress, scopeAddress
  , schemaScope, routineScope, ruleScope, lookupBinding, lookupValue, lookupType, resolveTypeNames, resolveTypeHead, enumerationCandidates
  ) where

import Control.Monad (foldM)
import Data.Foldable (toList)
import qualified Data.Map.Strict as Map
import Data.Primitive.SmallArray (SmallArray, smallArrayFromList, sizeofSmallArray)
import qualified Data.Set as Set
import Stepladder.Express.Routine
import Stepladder.Express.Source
import Stepladder.Express.Type
import Stepladder.Internal.Express.Parser (upper)

data Scope = Scope !TypeName !(Maybe Scope) !(Map.Map TypeName Binding)
  !(Map.Map TypeName (SmallArray EnumerationMember))

-- Relative to one schema environment, not a globally unique identity across
-- schema revisions. Used while preparing tables; runtime references use indices.
-- Components run from the binding outward, sharing no source-offset assumptions.
newtype BindingAddress = BindingAddress [TypeName] deriving (Eq, Ord, Show)

-- A routine scope has the same address as its declaration in its parent.
-- This identifies lexical ownership; it is not a runtime activation identity.
scopeAddress :: Scope -> BindingAddress
scopeAddress = BindingAddress . ancestry

bindingAddress :: TypeName -> Scope -> Maybe BindingAddress
bindingAddress name scope = do
  target <- lookupBinding name scope
  pure (BindingAddress (canonical name : ancestry (definingScope target)))

ancestry :: Scope -> [TypeName]
ancestry (Scope name parent _ _) = name : maybe [] ancestry parent

-- A resolved definition retains its lexical owner. Resolving the body of an
-- outer declaration in the caller's frame would accidentally make scope dynamic.
data Scoped a = Scoped { definingScope :: !Scope, scopedValue :: !a }

data Binding
  = DeclarationBinding !SourceDeclaration
  | ConstantBinding !ConstantDeclaration
  | ParameterBinding !ParameterMode !(TypeExpr TypeName)
  | LocalBinding !(TypeExpr TypeName)
  | PopulationBinding !(Scoped EntitySource)
  | EnumerationBinding !(SmallArray EnumerationMember)

-- A member retains its declaring type, not just its potentially ambiguous
-- spelling. The constructor is private: the ordinal indexes that enumeration.
data EnumerationMember = EnumerationMember
  { enumerationType :: !SourceDeclaration
  , enumerationOrdinal :: !Int
  } deriving Show

data ScopeError = DuplicateName !TypeName | UnknownName !TypeName
  | NotTypeName !TypeName | NotEntityName !TypeName | UnresolvedInterfaces
  | DuplicateEnumerationMember !TypeName !TypeName
  | CyclicTypeAlias !TypeName
  | UnresolvedTypeExtension !TypeName
  deriving (Eq, Show)

schemaScope :: SchemaSource -> Either ScopeError Scope
schemaScope source
  | sizeofSmallArray (sourceInterfaces source) /= 0 = Left UnresolvedInterfaces
  | otherwise = frame (sourceName source) Nothing
      (declarations (sourceDeclarations source) ++ constants (sourceConstants source))

routineScope :: Scope -> Routine SourceDeclaration -> Either ScopeError Scope
routineScope parent routine = frame (routineName routine) (Just parent)
  (algorithmBindings body ++
   [(name, ParameterBinding mode valueType) |
     Parameter mode names valueType <- toList (routineParameters routine), name <- toList names])
  where body = routineAlgorithm routine

-- A RULE's population bindings, algorithm declarations and WHERE predicates
-- share one scope. A population binding identifies an entity, not a materialized
-- collection: evaluation supplies the applicable instances from the model.
ruleScope :: Scope -> Rule SourceDeclaration -> Either ScopeError Scope
ruleScope parent rule = do
  populations <- traverse population (toList (rulePopulations rule))
  frame (ruleName rule) (Just parent) (populations ++ algorithmBindings (ruleAlgorithm rule))
  where
    population name = do
      target <- lookupType name parent
      case scopedValue target of
        SourceEntity entity -> Right (name,PopulationBinding (Scoped (definingScope target) entity))
        _ -> Left (NotEntityName (canonical name))

algorithmBindings :: Algorithm SourceDeclaration -> [(TypeName, Binding)]
algorithmBindings body = declarations (algorithmNested body) ++
  constants (algorithmConstants body) ++
  [(name, LocalBinding valueType) |
    Local names valueType _ <- toList (algorithmLocals body), name <- toList names]

declarations :: SmallArray SourceDeclaration -> [(TypeName, Binding)]
declarations = map (\value -> (declarationName value, DeclarationBinding value)) . toList

constants :: SmallArray ConstantDeclaration -> [(TypeName, Binding)]
constants = map (\value@(ConstantDeclaration name _ _) -> (name,ConstantBinding value)) . toList

declarationName :: SourceDeclaration -> TypeName
declarationName declaration = case declaration of
  SourceType name _ _ -> name
  SourceExtendedType name _ _ -> name
  SourceEntity entity -> sourceEntityName entity
  SourceRoutine routine -> routineName routine
  SourceRule rule -> ruleName rule
  SourceSubtype constraint -> subtypeName constraint

frame :: TypeName -> Maybe Scope -> [(TypeName,Binding)] -> Either ScopeError Scope
frame label parent entries = do
  ordinary <- foldM insert Map.empty entries
  members <- foldM enumeration Map.empty (Map.elems ordinary)
  pure (Scope (canonical label) parent ordinary (fmap (smallArrayFromList . reverse) members))
  where
    insert table (rawName,value)
      | DeclarationBinding (SourceExtendedType _ _ _) <- value = Left (UnresolvedTypeExtension name)
      | Map.member name table = Left (DuplicateName name)
      | otherwise = Right (Map.insert name value table)
      where name = canonical rawName
    enumeration table (DeclarationBinding owner@(SourceType name (EnumerationType items) _)) =
      snd <$> foldM (member owner name) (Set.empty,table) (zip [0..] (toList items))
    enumeration table _ = Right table
    member owner typeName (seen,table) (ordinal,rawName)
      | Set.member name seen = Left (DuplicateEnumerationMember typeName name)
      | otherwise = Right (Set.insert name seen,
          Map.insertWith (++) name [EnumerationMember owner ordinal] table)
      where name = canonical rawName

-- Nearest ordinary binding. This does not select among enumeration members or
-- infer whether an entity name is being used as a population or constructor.
lookupBinding :: TypeName -> Scope -> Maybe (Scoped Binding)
lookupBinding name scope@(Scope _ parent ordinary _) = case Map.lookup (canonical name) ordinary of
  Just value -> Just (Scoped scope value)
  Nothing -> parent >>= lookupBinding name

-- Value resolution visits ordinary names and enum members together, one lexical
-- frame at a time. An outer ordinary name must not bypass an inner enum member.
lookupValue :: TypeName -> Scope -> Maybe (Scoped Binding)
lookupValue name scope@(Scope _ parent ordinary members) =
  case Map.lookup key ordinary of
    Just value -> Just (Scoped scope value)
    Nothing -> case Map.lookup key members of
      Just values -> Just (Scoped scope (EnumerationBinding values))
      Nothing -> parent >>= lookupValue name
  where key = canonical name

-- Part 11:2004 10.2(d): an inner non-type binding does not hide an outer
-- named type. This includes constants and routines, not only parameters/locals.
-- The older Lardet/Lubell parser documentation describes a narrower exception.
-- Checked against the identical Russian adoption GOST R ISO 10303-11-2009:
-- https://allgosts.ru/amp/25/040/gost_r_iso_10303-11-2009
-- Generic type-label bindings still require their own elaboration.
lookupType :: TypeName -> Scope -> Either ScopeError (Scoped SourceDeclaration)
lookupType rawName = search False
  where
    name = canonical rawName
    search foundNonType scope@(Scope _ parent ordinary _) = case Map.lookup name ordinary of
      Just (DeclarationBinding value@(SourceType _ _ _)) -> Right (Scoped scope value)
      Just (DeclarationBinding value@(SourceEntity _)) -> Right (Scoped scope value)
      Just (PopulationBinding target) ->
        Right (Scoped (definingScope target) (SourceEntity (scopedValue target)))
      Just _ -> outer True parent
      Nothing -> outer foundNonType parent
    outer foundNonType = maybe
      (Left (if foundNonType then NotTypeName name else UnknownName name))
      (search foundNonType)

-- Resolve named types without expanding their definitions. Recursive SELECTs
-- and entity graphs therefore stay finite. Generic labels and expressions still
-- require elaboration; this pass does not claim to check them.
resolveTypeNames :: Scope -> TypeExpr TypeName
                 -> Either ScopeError (TypeExpr (Scoped SourceDeclaration))
resolveTypeNames scope = traverse (\name -> lookupType name scope)

-- Unfold only aliases, not SELECTs, aggregates or entities. Track declarations
-- by lexical address so same-spelled aliases in different scopes stay distinct.
resolveTypeHead :: Scope -> TypeExpr TypeName -> Either ScopeError (Scoped (TypeExpr TypeName))
resolveTypeHead = go Set.empty
  where
    go seen scope value@(NamedType name) = do
      target <- lookupType name scope
      case scopedValue target of
        SourceType label body _ ->
          let owner = definingScope target
              key = BindingAddress (canonical label : ancestry owner)
          in if Set.member key seen then Left (CyclicTypeAlias label)
             else go (Set.insert key seen) owner body
        _ -> Right (Scoped (definingScope target) value)
    go _ scope value = Right (Scoped scope value)

-- Preserve all candidates at the nearest defining frame. No map insertion or
-- source-order preference may silently select one enumeration's member.
enumerationCandidates :: TypeName -> Scope -> SmallArray (Scoped EnumerationMember)
enumerationCandidates name scope = case lookupValue name scope of
  Just (Scoped owner (EnumerationBinding values)) -> fmap (Scoped owner) values
  _ -> smallArrayFromList []

canonical :: TypeName -> TypeName
canonical (TypeName name) = TypeName (upper name)
