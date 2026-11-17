-- Author: Carter Schonwald
-- Wire planning is data. Names and provenance are never recovered from output text.
module Stepladder.Express.Plan
  ( SourcePlan, EditionPlan(..), compileSource, withStorageLayout, sourceLayout, sourceSyntax, sourceMeaning, commonFieldKeys, linkReferences, mapSourceEntityFields
  , ScalarCodec(..), AggregateStorage(..), ValueCodec(..), valueCodec, packedType, ScalarProjection(..), scalarProjection
  , ValueAdaptation(..), valueAdaptation, adaptedElement
  , FieldRead(..), fieldRead, WireParameter(..), CodecPlan(..), codecPlan ) where

import Data.Foldable (toList)
import qualified Data.Set as Set
import qualified Data.Map.Lazy as Map
import Stepladder.Express.Extract (SchemaLayout(..), layoutFromSource)
import qualified Stepladder.Express.Source as Source
import qualified Stepladder.Express.Semantics.Source as Semantic
import qualified Stepladder.Express.Semantics.Graph as Graph
import qualified Data.IntMap.Strict as IntMap
import Stepladder.Express.Entity
import Stepladder.Express.Mapping
import Stepladder.Express.Schema
import Stepladder.Express.Type

-- Retained source and its evaluated semantics travel together. Wire layout is
-- a projection, not a replacement for predicate scopes and residual obligations.
data SourcePlan = SourcePlan
  { sourceOccurrence :: !Semantic.Occurrence
  , sourceSyntax :: !Source.SchemaSource
  , sourceLayout :: !SchemaLayout
  , sourceMeaning :: !Semantic.Meaning
  , semanticRoots :: Map.Map TypeName (Either String (Graph.Normal Semantic.Name Semantic.TypeHead Semantic.Field,
      Graph.Residual Semantic.Name Semantic.TypeHead Semantic.Field Semantic.Obligation))
  }

-- An edition keeps its retained semantics beside its wire mappings. Lowering
-- must not reduce it to a schema-name string and lose the heap obligations.
data EditionPlan = EditionPlan
  { editionFlag :: !String
  , editionSource :: !SourcePlan
  , entityMappings :: Map.Map TypeName (Either String EntityMapping)
  }

compileSource :: String -> Source.SchemaSource -> Either String SourcePlan
compileSource occurrence source = do
  layout <- layoutFromSource source
  meaning <- either (Left . show) Right (Semantic.elaborate (Semantic.Occurrence occurrence) source)
  pure (makePlan (Semantic.Occurrence occurrence) source layout meaning)

-- Change only the chosen heap layout. Native source syntax, lexical scopes,
-- and edition predicates remain the original declarations.
withStorageLayout :: SchemaLayout -> SourcePlan -> SourcePlan
withStorageLayout layout plan = plan { sourceLayout = layout }

makePlan :: Semantic.Occurrence -> Source.SchemaSource -> SchemaLayout -> Semantic.Meaning -> SourcePlan
makePlan occurrence source layout meaning =
  let root name = do
        carrier <- maybe (Left ("missing semantic carrier: " ++ show name)) Right (Semantic.normalType name meaning)
        residual <- maybe (Left ("missing semantic residual: " ++ show name)) Right (Semantic.residualType name meaning)
        pure (carrier,residual)
      roots = Map.fromList [(name,root name) | (name,EntityType _) <- toList (schemaLayoutDeclarations layout)]
  in SourcePlan occurrence source layout meaning roots

-- Substitute source declaration keys using caller-selected correspondences.
-- This mapping does not prove semantic equality. Original source provenance
-- and residual predicate scopes remain untouched.
linkReferences :: SourcePlan -> [(TypeName,TypeName)] -> SourcePlan -> Either String SourcePlan
linkReferences common correspondences source = do
  targets <- traverse (\(old,new) -> do
    identity <- maybe (Left ("unknown shared reference target: " ++ show new)) Right
      (Semantic.typeIdentity new (sourceMeaning common))
    pure (old,identity)) correspondences
  meaning <- either (Left . show) Right (Semantic.elaborateWithReferences
    (sourceOccurrence source) (Map.fromList targets) (sourceSyntax source))
  pure (makePlan (sourceOccurrence source) (sourceSyntax source) (sourceLayout source) meaning)

-- Check the common layout's field identities against the evaluated record
-- carrier. Branch obligations remain in the paired residual; they are not
-- erased or treated as a Boolean admission certificate here.
commonFieldKeys :: SourcePlan -> TypeName -> Either String (Set.Set AttributeKey)
commonFieldKeys plan name = do
  result <- maybe (Left ("missing semantic entity: " ++ show name)) Right (Map.lookup name (semanticRoots plan))
  (Graph.Normal roots nodes,_) <- result
  records <- traverse (\root -> case IntMap.lookup root nodes of
    Just (Graph.Record fields) -> pure (Map.keys fields)
    _ -> Left ("entity carrier is not a record: " ++ show name)) (Set.toAscList roots)
  pure (Set.fromList [(owner,field) | Semantic.Field owner field <- concat records])

-- Named codecs are graph references; this plan never expands their bodies.
-- Encoding and both decoder protocols consume the same storage/value cases.
data ScalarCodec = BooleanCodec | LogicalCodec | IntegerCodec | NumberCodec
  | RealCodec | TextCodec | BinaryCodec deriving (Eq, Ord, Show)
data AggregateStorage = PackedStorage | BoxedStorage deriving (Eq, Ord, Show)
data ValueCodec = ReferenceCodec | NamedCodec !TypeName | ScalarCodec !ScalarCodec
  | AggregateCodec !AggregateStorage !Bool !ValueCodec deriving (Eq, Ord, Show)

valueCodec :: TypeExpr Declaration -> Either String ValueCodec
valueCodec expression = case expression of
  NamedType declaration -> pure (case declarationBody declaration of
    EntityType _ -> ReferenceCodec
    DefinedType _ -> NamedCodec (declarationName declaration))
  BooleanType -> pure (ScalarCodec BooleanCodec)
  LogicalType -> pure (ScalarCodec LogicalCodec)
  IntegerType -> pure (ScalarCodec IntegerCodec)
  NumberType -> pure (ScalarCodec NumberCodec)
  RealType _ -> pure (ScalarCodec RealCodec)
  StringType _ -> pure (ScalarCodec TextCodec)
  BinaryType _ -> pure (ScalarCodec BinaryCodec)
  ArrayType _ presence _ element -> aggregate presence element
  ListType _ _ element -> aggregate Required element
  SetType _ element -> aggregate Required element
  BagType _ element -> aggregate Required element
  _ -> Left "anonymous enumeration/SELECT codec needs a generated field declaration"
  where
    aggregate presence element = do
      child <- valueCodec element
      packed <- packedType Set.empty element
      pure (AggregateCodec (if packed && presence == Required then PackedStorage else BoxedStorage)
        (presence == Optional) child)

packedType :: Set.Set TypeName -> TypeExpr Declaration -> Either String Bool
packedType seen expression = case expression of
  IntegerType -> pure True
  RealType _ -> pure True
  NamedType declaration -> case declarationBody declaration of
    EntityType _ -> pure True
    DefinedType body
      | Set.member (declarationName declaration) seen -> Left "recursive storage alias"
      | otherwise -> packedType (Set.insert (declarationName declaration) seen) body
  _ -> pure False

-- Scalar observation is a fold out of the native value, not serialization.
data ScalarProjection = ScalarProjection ![TypeName] !ScalarCodec | ReferenceProjection | NamedProjection !TypeName
  | AggregateProjection ![TypeName] !AggregateStorage !Bool !ScalarProjection deriving (Eq, Ord, Show)
scalarProjection :: TypeExpr Declaration -> Either String ScalarProjection
scalarProjection (NamedType declaration) = pure (case declarationBody declaration of
  EntityType _ -> ReferenceProjection
  DefinedType _ -> NamedProjection (declarationName declaration))
scalarProjection input = do
  (base,wrappers) <- unwrapAliases Set.empty input
  codec <- valueCodec base
  case codec of
    ScalarCodec primitive -> Right (ScalarProjection wrappers primitive)
    ReferenceCodec -> Right ReferenceProjection
    AggregateCodec storage optional _ -> do
      element <- case base of
        ArrayType _ _ _ element -> pure element
        ListType _ _ element -> pure element
        SetType _ element -> pure element
        BagType _ element -> pure element
        _ -> Left "aggregate plan lacks an element type"
      AggregateProjection wrappers storage optional <$> scalarProjection element
    _ -> Left "field requires an enumeration, SELECT, or derived-value accessor"

unwrapAliases :: Set.Set TypeName -> TypeExpr Declaration
              -> Either String (TypeExpr Declaration,[TypeName])
unwrapAliases seen expression@(NamedType target)
  | Set.member (declarationName target) seen = Left "cyclic field type alias"
  | otherwise = case declarationBody target of
      DefinedType body -> do
        (base,wrappers) <- unwrapAliases (Set.insert (declarationName target) seen) body
        pure (base,declarationName target:wrappers)
      EntityType _ -> Right (expression,[])
unwrapAliases _ expression = Right (expression,[])

-- Bidirectional wire/common shape conversion. Membership constraints remain in
-- edition validation; singleton extraction is an encoding representability check.
data ValueAdaptation
  = SameValue
  | WireSingletonCommonSet
  | WireSetCommonSingleton
  deriving (Eq, Ord, Show)

valueAdaptation :: TypeExpr Declaration -> TypeExpr Declaration -> Either String ValueAdaptation
valueAdaptation wire common = case (wire,common) of
  (NamedType source,SetType _ (NamedType target))
    | declarationName source == declarationName target -> Right WireSingletonCommonSet
  (SetType _ (NamedType source),NamedType target)
    | declarationName source == declarationName target -> Right WireSetCommonSingleton
  _ -> Right SameValue

adaptedElement :: TypeExpr Declaration -> Either String (TypeExpr Declaration)
adaptedElement expression = do
  (body,wrappers) <- unwrapAliases Set.empty expression
  case (body,wrappers) of
    (SetType _ element,[]) -> Right element
    _ -> Left "singleton adaptation requires a direct common SET field"

data FieldRead = CommonValue | IntegralNumberValue ![TypeName]
  deriving (Eq, Ord, Show)

data WireParameter
  = DerivedParameter !AttributeKey
  | SuppliedParameter !AttributeKey !Bool !AttributeKey !Bool !FieldRead !ValueAdaptation
  deriving (Eq, Ord, Show)

data CodecPlan = CodecPlan
  { wireRecord :: !TypeName
  , commonRecord :: !TypeName
  , parameters :: ![WireParameter]
  , missingFields :: ![AttributeKey]
  , failureSchema :: !(Maybe TypeName)
  } deriving (Eq, Ord, Show)

codecPlan :: TypeName -> EntityMapping -> Either String CodecPlan
codecPlan schema mapping = do
  fields <- traverse parameter (mappedFields mapping)
  let absent = map attributeKey (absentFields mapping)
      canFail (SuppliedParameter _ oldOptional _ newOptional _ adaptation) =
        (newOptional && not oldOptional) || adaptation /= SameValue
      canFail _ = False
  pure (CodecPlan (declarationName (wireEntity mapping)) (declarationName (commonEntity mapping))
    fields absent (if null absent && not (any canFail fields) then Nothing else Just schema))
  where
    optional slot = attributePresence (slotAttribute slot) == Optional
    parameter (source,Nothing) = pure (DerivedParameter (attributeKey source))
    parameter (source,Just target) = do
      adaptation <- valueAdaptation (attributeType (slotAttribute source)) (attributeType (slotAttribute target))
      expression <- case adaptation of
        SameValue -> pure (attributeType (slotAttribute target))
        WireSingletonCommonSet -> adaptedElement (attributeType (slotAttribute target))
        WireSetCommonSingleton -> pure (attributeType (slotAttribute target))
      reader <- fieldRead (source {slotAttribute = (slotAttribute target) {attributeType = expression}})
      pure (SuppliedParameter (attributeKey source) (optional source)
        (attributeKey target) (optional target) reader adaptation)

-- Native introducing NUMBER fields can carry an exact integral decimal even
-- when a refinement's shared Haskell field is INTEGER. This is a wire action,
-- not a semantic validity predicate.
fieldRead :: AttributeSlot -> Either String FieldRead
fieldRead slot = do
  original <- case declarationBody (slotOrigin slot) of
    EntityType entity -> case [attributeType attribute
      | attribute <- toList (entityExplicitAttributes entity)
      , DeclaredAttribute name <- [attributeName attribute]
      , name == slotOriginalName slot] of
        [expression] -> Right expression
        _ -> Left "attribute origin does not introduce exactly one matching field"
    _ -> Left "attribute origin is not an entity"
  (wire,_) <- unwrapAliases Set.empty original
  (domain,wrappers) <- unwrapAliases Set.empty (attributeType (slotAttribute slot))
  pure (case (wire,domain) of
    (NumberType,IntegerType) -> IntegralNumberValue wrappers
    _ -> CommonValue)

-- Preserve explicit caller mappings; otherwise follow direct derived equations
-- only when the same qualified field in the common entity is computed.
mapSourceEntityFields :: SourcePlan -> [(AttributeKey,AttributeKey)]
  -> Declaration -> Declaration -> Either String EntityMapping
mapSourceEntityFields common renames wire modern = do
  equations <- Semantic.derivedFieldAliases (sourceMeaning common) (declarationName modern)
  source <- either (Left . show) (Right . toList) (entityParameterSlots wire)
  target <- either (Left . show) (Right . toList) (entityParameterSlots modern)
  let key (Semantic.Field owner field) = (owner,field)
      aliases = Map.fromListWith Set.union [(key a,Set.singleton (key b)) | (a,b) <- equations]
      slots = Map.fromList [(attributeKey slot,slot) | slot <- target]
      explicit = Map.fromList renames
      follow seen field
        | Set.member field seen = Left ("cyclic derived field alias: " ++ show field)
        | otherwise = case Map.lookup field slots of
            Just slot | slotMode slot == Supplied -> Right field
            _ -> case Set.toList (Map.findWithDefault Set.empty field aliases) of
              [next] -> follow (Set.insert field seen) next
              [] -> Left ("derived field has no direct supplied alias: " ++ show field)
              _ -> Left ("ambiguous derived field alias: " ++ show field)
      inferred slot = case Map.lookup (attributeKey slot) slots of
        Just targetSlot | slotMode slot == Supplied && slotMode targetSlot == Computed &&
                          Map.notMember (attributeKey slot) explicit -> do
          destination <- follow Set.empty (attributeKey slot)
          pure [(attributeKey slot,destination)]
        _ -> pure []
  additional <- concat <$> traverse inferred source
  mapEntityFields (renames ++ additional) wire modern
