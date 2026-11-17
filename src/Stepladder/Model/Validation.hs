{-# LANGUAGE GADTs, RankNTypes, ScopedTypeVariables, PackageImports, GeneralizedNewtypeDeriving #-}
-- Author: Carter Schonwald
-- Prepared schema checks observe native heap values; no encode/reparse round trip.
module Stepladder.Model.Validation
  ( Validation, Issue(..), prepare, prepareSources, validateEntity, validateEditions
  , validateValueInModel, validateValueEditionsInModel
  , validateValueWithCodec, validateValueEditionsWithCodec
  , ModelReport(..), modelStatus, validateModel, validateRecovered, acceptedEditions
  , validateModelEditions, validateRecoveredEditions, acceptedModelEditions, acceptedRecoveredEditions
  , Heap.Status(..), Heap.Report(..), Heap.status
  ) where
import Control.Monad.Trans.Class (MonadTrans(..))
import qualified Data.ByteString as B
import qualified Data.ByteString.Short as Short
import qualified Data.Text as Text
import Data.Bits (shiftR)
import qualified Data.Map.Strict as Map
import qualified Data.IntMap.Strict as IntMap
import qualified Data.Set as Set
import Data.Foldable (toList)
import Data.Int (Int64)
import Data.Typeable (Typeable)
import Data.Functor.Identity (Identity(..))
import qualified Stepladder.Internal.CPSReader as Reader
import Data.List.NonEmpty (NonEmpty(..))
import qualified Data.List.NonEmpty as NE
import qualified Stepladder.Model.Codec as Codec
import qualified Stepladder.Model.Component as Component
import qualified Stepladder.Model.Schema as Model
import qualified Stepladder.Model.Recovery as Recovery
import qualified Stepladder.Model.Instances as Instances
import qualified Stepladder.Model.Types as Native
import qualified Stepladder.Types as Raw
import qualified "stepladder" Stepladder.Express.Plan as Plan
import qualified "stepladder" Stepladder.Express.Extract as Extract
import qualified "stepladder" Stepladder.Express.Schema as Schema
import qualified "stepladder" Stepladder.Express.Entity as Entity
import qualified "stepladder" Stepladder.Express.Source as Source
import qualified "stepladder" Stepladder.Express.Routine as Routine
import qualified "stepladder" Stepladder.Express.Lexer as Lexer
import qualified "stepladder" Stepladder.Express.Type as T
import qualified "stepladder" Stepladder.Express.Evaluate as Eval
import qualified "stepladder" Stepladder.Express.Semantics.Source as Sem
import qualified "stepladder" Stepladder.Express.Semantics.Graph as Graph
import qualified "stepladder" Stepladder.Express.Semantics.Heap as Heap

data Issue
  = EntityIssue !B.ByteString !String
  | FieldIssue !Sem.Field !(Maybe Eval.ScalarValue) !String
  | ScalarIssue !Sem.ScalarIssue
  | WhereIssue !Sem.EntityWhereIssue
  | ObligationIssue !Sem.Obligation !String
  | DecodeIssue !Recovery.Diagnostic
  | DuplicateIdentity !Integer !Int
  | SubtypeIssue !B.ByteString ![B.ByteString] !String
  | UniqueIssue !B.ByteString !(Maybe T.TypeName)
      ![(Integer,[(Sem.Field,Either String Eval.ScalarValue)])] !String
  | RuleIssue !(Routine.Rule Source.SourceDeclaration) !String
  | AtPosition !Integer !Issue

-- Validation reads the existing heap through a CPS Reader transformer.
-- Keep its representation private; native and recovered maps use the same layer.
newtype ReadHeapT heap m a = ReadHeapT (Reader.ReaderC heap m a)
  deriving (Functor, Applicative, Monad)

instance MonadTrans (ReadHeapT heap) where
  lift = ReadHeapT . lift

runReadHeapT :: Applicative m => ReadHeapT heap m a -> heap -> m a
runReadHeapT (ReadHeapT action) heap = Reader.runReaderC action heap pure

readHeap :: ReadHeapT heap m heap
readHeap = ReadHeapT Reader.ask

type Access = Sem.Field -> Either String Eval.ScalarValue
data Target = Target ![B.ByteString] Access
type Resolve = Integer -> Either String (Maybe Target)
type Prepared = Set.Set T.TypeName -> Maybe Resolve -> Access -> Heap.Report Issue
type Derive = Maybe Resolve -> Access -> Access
type UniqueObservations = (Integer,[(Sem.Field,Either String Eval.ScalarValue)])
data UniqueIndex = UniqueIndex Unique !(Set.Set Integer)
  !(Map.Map [Eval.ScalarValue] [UniqueObservations]) ![UniqueObservations]
data Unique = Unique !B.ByteString !Int !(Maybe T.TypeName) ![Sem.Field]
  (Eval.ScalarValue -> Either String Eval.ScalarValue)
data Validation edition = Validation
  (Map.Map edition (Map.Map B.ByteString (Prepared,[B.ByteString],Derive)))
  (Map.Map edition (Map.Map B.ByteString [Unique]))
  (Map.Map edition (Heap.Report Issue))

-- Global obligations have a place even when every DATA section is empty.
-- Entity IDs and duplicate occurrences remain in their existing report maps.
data ModelReport identity = ModelReport
  { populationReport :: !(Heap.Report Issue)
  , sectionReports :: !(NonEmpty (Map.Map identity (NonEmpty (Heap.Report Issue))))
  }

modelStatus :: ModelReport identity -> Heap.Status
modelStatus (ModelReport population sections) = Heap.status (Heap.Conjunction
  (population : [report | section <- NE.toList sections,occurrences <- Map.elems section,
                         report <- NE.toList occurrences]))

populationObligations :: Ord edition => Validation edition -> edition -> Heap.Report Issue
populationObligations (Validation _ _ editions) edition = Map.findWithDefault
  (Heap.Deferred (EntityIssue B.empty "edition semantics were not supplied")) edition editions

referenceAccess :: Maybe Resolve -> Eval.ScalarValue -> Sem.Field -> Either String Eval.ScalarValue
referenceAccess resolver value field = case value of
  Eval.SelectedValue _ payload -> referenceAccess resolver payload field
  Eval.IndeterminateValue -> Right Eval.IndeterminateValue
  Eval.ReferenceValue identity -> case resolver of
    Nothing -> Left "reference field requires the model environment"
    Just resolve -> do
      target <- resolve identity
      case target of
        Nothing -> Left "reference target requires retained nonconforming data inspection"
        Just (Target _ access) -> access field
  _ -> Left "field selection requires an entity reference"

-- Parse and prepare once; repeated validation uses retained schema semantics.
prepareSources :: Ord edition => [(edition,String,B.ByteString)] -> Either String (Validation edition)
prepareSources sources = traverse compile sources >>= prepare
  where
    compile (edition,provenance,bytes) = do
      tokens <- either (Left . show) Right (Lexer.lexExpress bytes)
      syntax <- either (Left . show) Right (Source.parseSchemaSource tokens)
      plan <- Plan.compileSource provenance syntax
      pure (edition,plan)

prepare :: Ord edition => [(edition,Plan.SourcePlan)] -> Either String (Validation edition)
prepare plans
  | Map.size (Map.fromList plans) /= length plans = Left "duplicate edition validation source"
  | otherwise = do
      prepared <- traverse edition plans
      pure (Validation (Map.fromList [(flag,entities) | (flag,entities,_) <- prepared])
        (Map.fromList [(flag,unique) | (flag,_,unique) <- prepared])
        (Map.fromList [(flag,Heap.Conjunction
          [Heap.Deferred (RuleIssue rule "population RULE evaluation is not implemented")
          | Source.SourceRule rule <- toList (Source.sourceDeclarations (Plan.sourceSyntax plan))])
          | (flag,plan) <- plans]))
  where
    edition (flag,plan) = do
      bound <- either (Left . show) Right (Schema.bindSchema
        (toList (Extract.schemaLayoutDeclarations (Plan.sourceLayout plan))))
      let names = [name | (name,Schema.EntityType _) <- toList (Extract.schemaLayoutDeclarations (Plan.sourceLayout plan))]
      families <- traverse (\name -> do
        declaration <- maybe (Left "validation entity absent from bound layout") Right (Schema.lookupDeclaration name bound)
        lineage <- either (Left . show) (Right . toList) (Schema.entityLineage declaration)
        pure (name,map Schema.declarationName lineage)) names
      let descendants = Map.fromListWith Set.union
            [(parent,Set.singleton child) | (child,lineage) <- families,parent <- lineage,parent /= child]
      entities <- traverse (entity plan bound descendants) names
      unique <- traverse (\source -> do
        rules <- traverse (uniqueRule plan bound source) (zip [0..] (toList (Source.sourceUnique source)))
        let T.TypeName name = Source.sourceEntityName source
        pure (name,rules)) [source | Source.SourceEntity source <- toList (Source.sourceDeclarations (Plan.sourceSyntax plan))]
      pure (flag,Map.fromList entities,Map.fromList unique)
    uniqueRule plan bound source (index,Source.UniqueRule label fields) = do
      resolved <- traverse resolve (toList fields)
      let T.TypeName owner = Source.sourceEntityName source
      pure (Unique owner index label resolved (Sem.resolveObservedValue (Plan.sourceMeaning plan)))
      where
        resolve attribute = do
          let (declaring,labelName) = case attribute of
                Entity.DeclaredAttribute name -> (Source.sourceEntityName source,name)
                Entity.RedeclaredAttribute group name _ -> (group,name)
          declaration <- maybe (Left "UNIQUE field owner is absent") Right (Schema.lookupDeclaration declaring bound)
          slots <- either (Left . show) (Right . toList) (Schema.entityAttributeSlots declaration)
          let visible slot = case Entity.attributeName (Schema.slotAttribute slot) of
                Entity.DeclaredAttribute name -> name
                Entity.RedeclaredAttribute _ original renamed -> maybe original id renamed
          case [slot | slot <- slots,visible slot == labelName] of
            [slot] -> Right (Sem.Field (Schema.declarationName (Schema.slotOrigin slot)) (Schema.slotOriginalName slot))
            _ -> Left "UNIQUE field is absent or ambiguous"
    entity plan bound descendants label@(T.TypeName name) = do
      declaration <- maybe (Left "validation entity absent from bound layout") Right (Schema.lookupDeclaration label bound)
      slots <- either (Left . show) (Right . toList) (Schema.entityAttributeSlots declaration)
      lineage <- either (Left . show) (Right . toList) (Schema.entityLineage declaration)
      residual <- maybe (Left "validation entity missing residual semantics") Right
        (Sem.residualType label (Plan.sourceMeaning plan))
      derivedAccess <- Sem.prepareDerivedAccess (Plan.sourceMeaning plan) label
      let fieldChecks = map (field (Plan.sourceMeaning plan)) slots
          globalRules = [() | Source.SourceRule rule <- toList (Source.sourceDeclarations (Plan.sourceSyntax plan)),
                             any (`elem` map Schema.declarationName lineage) (toList (Routine.rulePopulations rule))]
          globalCheck = if null globalRules then Heap.Satisfied else
            Heap.Deferred (EntityIssue name "population RULE evaluation requires model-wide evaluation")
          subtypeRules = [rule | Source.SourceSubtype rule <- toList (Source.sourceDeclarations (Plan.sourceSyntax plan)),
            Source.subtypeRoot rule `elem` map Schema.declarationName lineage]
      let derive resolve = derivedAccess (referenceAccess resolve)
      pure (name,((\actual resolve native -> let access = derive resolve native in Heap.Conjunction
        (map (\rule -> subtypeCheck descendants actual (Source.subtypeRoot rule)
          (Source.subtypeAbstract rule) (fmap toList (Source.subtypeTotalOver rule)) (Source.subtypeExpression rule)) subtypeRules ++
         (maybe globalCheck (const Heap.Satisfied) resolve) : entityChecks (Plan.sourceMeaning plan) descendants actual (maybe False (const True) resolve) residual
          (\path -> Sem.readFieldPath access (referenceAccess resolve) path >>= Sem.resolveObservedValue (Plan.sourceMeaning plan))
          : map (\check -> check resolve access) fieldChecks)),
        [ancestor | declaration <- lineage, let T.TypeName ancestor = Schema.declarationName declaration],derive))
    field meaning slot resolve =
      let attribute = Schema.slotAttribute slot
          key = Sem.Field (Schema.declarationName (Schema.slotOrigin slot)) (Schema.slotOriginalName slot)
          inspect = inspectType (Entity.attributeType attribute)
          inspectType = inspectTypeSeen Set.empty
          inspectTypeSeen seen body = case body of
            T.StringType (Just width) -> sized width (T.StringType Nothing) (\value -> case value of Eval.TextValue text -> Just (toInteger (Text.length text)); _ -> Nothing)
            T.BinaryType (Just width) -> sized width (T.BinaryType Nothing) (\value -> case value of Eval.BinaryValue bits _ -> Just (toInteger bits); _ -> Nothing)
            T.SelectType choices -> \value -> Heap.Alternatives
              [case value of
                 Eval.SelectedValue _ payload -> inspectType (T.NamedType choice) payload
                 _ -> inspectTypeSeen seen (T.NamedType choice) value
              | choice <- toList choices, case value of
                  Eval.SelectedValue selected _ -> T.TypeName selected == Schema.declarationName choice
                  _ -> True]
            T.ListType bounds uniqueness element -> aggregate bounds False T.Required uniqueness element
            T.SetType bounds element -> aggregate bounds False T.Required T.Unique element
            T.BagType bounds element -> aggregate bounds False T.Required T.Repeated element
            T.ArrayType bounds presence uniqueness element -> aggregate (Just bounds) True presence uniqueness element
            T.NamedType declaration | Set.member (Schema.declarationName declaration) seen ->
              \_ -> Heap.Alternatives [] -- Revisited epsilon branch adds no members.
            T.NamedType declaration -> case Schema.declarationBody declaration of
              Schema.DefinedType body -> case Sem.prepareScalarInspection (Schema.declarationName declaration) meaning of
                Left reason -> \value -> Heap.Deferred (FieldIssue key (Just value) reason)
                Right check -> \value -> Heap.Conjunction
                  [inspectTypeSeen (Set.insert (Schema.declarationName declaration) seen) body value,
                   fmap (ScalarIssue . prefix key) (check value)]
              Schema.EntityType _ -> \value -> case (value,resolve) of
                (Eval.ReferenceValue identity,Just lookupTarget) -> case lookupTarget identity of
                  Left reason -> Heap.Failure (FieldIssue key (Just value) reason)
                  Right Nothing -> Heap.Deferred (FieldIssue key (Just value) "reference target requires complex assembly or retained nonconforming data inspection")
                  Right (Just (Target lineage _)) -> let T.TypeName expected = Schema.declarationName declaration in
                    if expected `elem` lineage then Heap.Satisfied else
                      Heap.Failure (FieldIssue key (Just value) "reference target has the wrong entity type")
                (Eval.ReferenceValue _,Nothing) -> Heap.Deferred (FieldIssue key (Just value) "reference target requires the model environment")
                _ -> Heap.Failure (FieldIssue key (Just value) "expected an entity reference")
            body -> primitive key body
          sized (T.Width bound fixed) carrier measure value = Heap.Conjunction
            [primitive key carrier value, case (Sem.evaluateBound meaning bound,measure value) of
              (Right (Eval.IntegerValue width),Just count) -> case Sem.checkWidth fixed width count of
                Heap.Holds -> Heap.Satisfied
                Heap.Fails reason -> Heap.Failure (FieldIssue key (Just value) reason)
                Heap.Stuck reason -> Heap.Deferred (FieldIssue key (Just value) reason)
              _ -> Heap.Deferred (FieldIssue key (Just value) "width or length requires further evaluation")]
          aggregate bounds isArray presence uniqueness element value = case value of
            Eval.AggregateValue values ->
              let count = toInteger (length values)
                  issue reason = FieldIssue key (Just value) reason
                  cardinality = case traverse (\(T.Bounds lower upper) ->
                    (,) <$> Sem.evaluateBound meaning lower <*> Sem.evaluateBound meaning upper) bounds of
                    Left reason -> Heap.Deferred (issue reason)
                    Right limits -> case Sem.checkAggregateBounds isArray limits count of
                      Heap.Holds -> Heap.Satisfied
                      Heap.Fails reason -> Heap.Failure (issue reason)
                      Heap.Stuck reason -> Heap.Deferred (issue reason)
                  uniquenessCheck = if uniqueness == T.Repeated then Heap.Satisfied else
                    case traverse (Sem.resolveObservedValue meaning) values of
                      Left reason -> Heap.Failure (issue reason)
                      Right resolved -> case Sem.checkUniqueValues resolved of
                        Heap.Holds -> Heap.Satisfied
                        Heap.Fails reason -> Heap.Failure (issue reason)
                        Heap.Stuck reason -> Heap.Deferred (issue reason)
                  itemCheck item = if item == Eval.IndeterminateValue && presence == T.Optional then Heap.Satisfied
                    else inspectType element item
              in Heap.Conjunction (cardinality : uniquenessCheck :
                   [fmap (AtPosition index) (itemCheck item) | (index,item) <- zip [1..] values])
            _ -> Heap.Failure (FieldIssue key (Just value) "expected an aggregate value")
      in \access -> case access key of
        Left reason -> Heap.Deferred (FieldIssue key Nothing reason)
        Right Eval.IndeterminateValue
          | Entity.attributePresence attribute == T.Optional -> Heap.Satisfied
          | otherwise -> Heap.Failure (FieldIssue key (Just Eval.IndeterminateValue) "required field is absent")
        Right value@(Eval.InvalidValue reason _) -> Heap.Failure (FieldIssue key (Just value) reason)
        Right value -> inspect value
    prefix key issue = issue { Heap.issuePath = Heap.FieldAt key : Heap.issuePath issue }
    primitive key body value =
      let finite number = not (isNaN number || isInfinite number)
          real = case value of
            Eval.IntegerValue _ -> True
            Eval.RealValue _ -> True
            Eval.Float64Value number -> finite number
            _ -> False
          known = case body of
            T.EnumerationType members -> Just (case value of
              Eval.ObservedEnumeration _ member -> T.TypeName member `elem` toList members
              Eval.EnumerationValue _ ordinal -> ordinal >= 0 && ordinal < length (toList members)
              _ -> False)
            T.BinaryType Nothing -> Just (case value of
              Eval.BinaryValue bits bytes -> bits >= 0 && toInteger (Short.length bytes) == (toInteger bits + 7) `div` 8 &&
                (bits == 0 || bits `mod` 8 == 0 || Short.index bytes 0 `shiftR` (bits `mod` 8) == 0)
              _ -> False)
            T.StringType Nothing -> Just (case value of Eval.TextValue _ -> True; _ -> False)
            T.IntegerType -> Just (case value of Eval.IntegerValue _ -> True; _ -> False)
            T.RealType Nothing -> Just real
            T.NumberType -> Just real
            T.BooleanType -> Just (case value of Eval.LogicalValue l -> l /= Eval.UnknownValue; _ -> False)
            T.LogicalType -> Just (case value of Eval.LogicalValue _ -> True; _ -> False)
            _ -> Nothing
      in case known of
        Just True -> Heap.Satisfied
        Just False -> Heap.Failure (FieldIssue key (Just value) "value does not have the edition's scalar carrier")
        Nothing -> Heap.Deferred (FieldIssue key (Just value) "non-scalar or constrained carrier requires further heap observation")

-- Inspect the root entity obligations only. Field subgraphs are checked by
-- qualified field observations; SELECT alternatives are not flattened to AND.
entityChecks :: Sem.Meaning -> Map.Map T.TypeName (Set.Set T.TypeName) -> Set.Set T.TypeName
  -> Bool -> Graph.Residual Sem.Name Sem.TypeHead Sem.Field Sem.Obligation
  -> (Sem.FieldPath -> Either String Eval.ScalarValue) -> Heap.Report Issue
entityChecks meaning descendants actual populationAvailable (Graph.Residual root equations) =
  let prepared = fmap (fmap prepareObligation) equations
      inspect access = walk Set.empty root
        where
          walk seen node
            | Set.member node seen = Heap.Deferred (EntityIssue B.empty "cyclic entity obligation")
            | otherwise = let next = walk (Set.insert node seen) in case IntMap.lookup node prepared of
                Just (Graph.Redirect target) -> next target
                Just (Graph.Join targets) -> Heap.Alternatives (map next targets)
                Just (Graph.Check check target) -> Heap.Conjunction [check access,next target]
                Just (Graph.Guard (Graph.Record _)) -> Heap.Satisfied
                _ -> Heap.Deferred (EntityIssue B.empty "unsupported entity carrier")
  in inspect
  where
    prepareObligation obligation = case obligation of
      Sem.EntityRestriction _ _ entity ->
        let preparedWhere = Sem.prepareEntityWhereInspection meaning obligation
            needsPopulation = (not populationAvailable && not (null (toList (Source.sourceUnique entity)))) ||
              not (null (toList (Source.sourceInverse entity)))
            population = if needsPopulation then Heap.Deferred (ObligationIssue obligation
              "UNIQUE or inverse population check requires model-wide evaluation") else Heap.Satisfied
        in \access -> Heap.Conjunction
          [either (Heap.Deferred . ObligationIssue obligation)
            (fmap WhereIssue . ($ access)) preparedWhere,population,
           subtypeCheck descendants actual (Source.sourceEntityName entity)
             (Source.sourceInstantiation entity == Entity.Abstract) Nothing (Source.sourceSubtypeConstraint entity)]
      Sem.ReferenceOrigin _ -> const Heap.Satisfied
      _ -> const (Heap.Deferred (ObligationIssue obligation "non-entity root obligation"))

-- These are conditions on one entity's type membership, not population scans.
-- A concrete supertype may occur alone. TOTAL_OVER, when present, separately
-- requires membership in at least one of its listed subtype families.
subtypeCheck :: Map.Map T.TypeName (Set.Set T.TypeName) -> Set.Set T.TypeName
  -> T.TypeName -> Bool -> Maybe [T.TypeName] -> Maybe (Entity.SubtypeConstraint T.TypeName)
  -> Heap.Report Issue
subtypeCheck descendants actual root@(T.TypeName name) abstract covered expression =
  Heap.Conjunction
    [require (not abstract || not (Set.disjoint actual (Map.findWithDefault Set.empty root descendants)))
       "abstract entity has no instantiated proper subtype",
     maybe Heap.Satisfied (\types -> require (any (`Set.member` actual) types)
       "entity violates TOTAL_OVER subtype coverage") covered,
     maybe Heap.Satisfied (\constraint ->
       if any (`Set.member` actual) (toList constraint)
         then require (holds constraint) "entity violates subtype combination constraint"
         else Heap.Satisfied) expression]
  where
    require True _ = Heap.Satisfied
    require False reason = Heap.Failure (SubtypeIssue name [member | T.TypeName member <- Set.toList actual] reason)
    holds (Entity.SubtypeName typ) = Set.member typ actual
    holds (Entity.OneOf alternatives) = length (filter holds (toList alternatives)) == 1
    holds (Entity.AllOf left right) = holds left && holds right
    holds (Entity.AndOr left right) = holds left || holds right

algebra :: Native.ScalarAlgebra Eval.ScalarValue
algebra = Native.ScalarAlgebra Eval.IntegerValue Eval.RealValue Eval.Float64Value logical Eval.BinaryValue singleton Eval.ObservedEnumeration Eval.SelectedValue Eval.AggregateValue (Eval.ReferenceValue . toInteger) Eval.TextValue Eval.IndeterminateValue
  where
    singleton (Eval.AggregateValue [value]) = value
    singleton value = Eval.InvalidValue "edition requires exactly one item" value
    logical Native.FalseValue = Eval.LogicalValue Eval.FalseValue
    logical Native.UnknownValue = Eval.LogicalValue Eval.UnknownValue
    logical Native.TrueValue = Eval.LogicalValue Eval.TrueValue

-- Recover the existing dictionary from Typeable, while retaining the actual
-- heap for reference-dependent predicates. No serialization or copied heap.
validateValueInModel :: (Ord edition, Typeable a)
  => Codec.TypeRegistry edition -> Validation edition -> edition
  -> Model.Model (Codec.Codec edition) (Codec.Codec edition)
  -> a -> Either String (Heap.Report Issue)
validateValueInModel registry validation edition model value = do
  codec <- Codec.lookupType registry
  pure (validateValueWithCodec codec validation edition model value)

validateValueEditionsInModel :: (Ord edition, Typeable a)
  => Codec.TypeRegistry edition -> Validation edition
  -> Model.Model (Codec.Codec edition) (Codec.Codec edition)
  -> a -> Either String (Map.Map edition (Heap.Report Issue))
validateValueEditionsInModel registry validation model value = do
  codec <- Codec.lookupType registry
  pure (validateValueEditionsWithCodec codec validation model value)

-- A statically recovered entity dictionary and a Typeable lookup use the same
-- heap validation path. Only dictionary lookup can fail before validation.
validateValueWithCodec :: Ord edition
  => Codec.Codec edition a -> Validation edition -> edition
  -> Model.Model (Codec.Codec edition) (Codec.Codec edition)
  -> a -> Heap.Report Issue
validateValueWithCodec codec validation edition (_,instances) value =
  validateEntityWith (Just (resolveReference validation edition instances))
    validation edition (Model.Simple codec value)

validateValueEditionsWithCodec :: Ord edition
  => Codec.Codec edition a -> Validation edition
  -> Model.Model (Codec.Codec edition) (Codec.Codec edition)
  -> a -> Map.Map edition (Heap.Report Issue)
validateValueEditionsWithCodec codec validation model value =
  eachEdition validation (\edition -> validateValueWithCodec codec validation edition model value)

validateEntity :: Ord edition => Validation edition -> edition
  -> Model.Entity (Codec.Codec edition) (Codec.Codec edition) -> Heap.Report Issue
validateEntity validation = validateEntityWith Nothing validation

validateEntityWith :: Ord edition => Maybe Resolve -> Validation edition -> edition
  -> Model.Entity (Codec.Codec edition) (Codec.Codec edition) -> Heap.Report Issue
validateEntityWith resolve (Validation editions _ _) edition entity = case Map.lookup edition editions of
  Nothing -> Heap.Deferred (EntityIssue B.empty "edition semantics were not supplied")
  Just declarations -> case entity of
    Model.External components ->
      let entries = [(Codec.declarationName codec,component)
            | component@(Component.Component codec _) <- toList components]
          supplied = Map.fromListWith (++) [(name,[component]) | (name,component) <- entries]
          names = Map.keysSet supplied
          known = [(name,prepared,lineage) | name <- Map.keys supplied,
                    Just (prepared,lineage,_) <- [Map.lookup name declarations]]
          ancestors = Set.fromList [ancestor | (name,_,lineage) <- known,
                                    ancestor <- lineage,ancestor /= name]
          required = Set.fromList (concat [lineage | (_,_,lineage) <- known])
          unknown = Set.difference names (Map.keysSet declarations)
          missing = Set.difference required names
          access = nativeAccess edition entity
          issues = [Heap.Failure (EntityIssue name "duplicate external component")
                   | (name,values) <- Map.toList supplied,length values /= 1] ++
            [Heap.Failure (EntityIssue name "component does not exist in this edition") | name <- Set.toList unknown] ++
            [Heap.Failure (EntityIssue name "required ancestor component is missing") | name <- Set.toList missing] ++
            [Heap.Failure (EntityIssue B.empty "empty external component collection") | null entries]
      in Heap.Conjunction (issues ++
           [retentionCheck codec edition value | Component.Component codec value <- toList components] ++
           [inspect (Set.map T.TypeName names) resolve access | (name,inspect,_) <- known,Set.notMember name ancestors])
    Model.Simple codec value ->
      let name = Codec.declarationName codec
          access = nativeAccess edition entity
      in case Map.lookup name declarations of
        Nothing -> Heap.Failure (EntityIssue name "entity does not exist in this edition")
        Just (inspect,lineage,_) -> Heap.Conjunction
          [retentionCheck codec edition value,inspect (Set.fromList (map T.TypeName lineage)) resolve access]

retentionCheck :: Codec.Codec edition a -> edition -> a -> Heap.Report Issue
retentionCheck codec edition value = case Codec.unrepresentedFields codec edition value of
  Left reason -> Heap.Failure (EntityIssue (Codec.declarationName codec) reason)
  Right fields -> Heap.Conjunction (map inspect fields)
  where
    inspect key@(owner,field) =
      let qualified = Sem.Field (T.TypeName owner) (T.TypeName field)
      in case Codec.nativeScalarField codec algebra key value of
        Left reason -> Heap.Deferred (FieldIssue qualified Nothing reason)
        Right observed -> Heap.Failure (FieldIssue qualified (Just observed)
          "supplied field has no representation in this edition")

validateEditions :: Ord edition => Validation edition
  -> Model.Entity (Codec.Codec edition) (Codec.Codec edition) -> Map.Map edition (Heap.Report Issue)
validateEditions validation entity = eachEdition validation (\edition -> validateEntity validation edition entity)

eachEdition :: Validation edition -> (edition -> result) -> Map.Map edition result
eachEdition (Validation editions _ _) inspect = Map.mapWithKey (\edition _ -> inspect edition) editions

validateModelEditions :: Ord edition => Validation edition
  -> Model.Model (Codec.Codec edition) (Codec.Codec edition) -> Map.Map edition (ModelReport Int64)
validateModelEditions validation model = eachEdition validation (\edition -> validateModel validation edition model)

validateRecoveredEditions :: Ord edition => Validation edition
  -> Recovery.Model (Model.Entity (Codec.Codec edition) (Codec.Codec edition))
  -> Map.Map edition (ModelReport Raw.EntityId)
validateRecoveredEditions validation model = eachEdition validation (\edition -> validateRecovered validation edition model)

acceptedModelEditions :: Ord edition => Validation edition
  -> Model.Model (Codec.Codec edition) (Codec.Codec edition) -> Set.Set edition
acceptedModelEditions validation = acceptedModels . validateModelEditions validation

acceptedRecoveredEditions :: Ord edition => Validation edition
  -> Recovery.Model (Model.Entity (Codec.Codec edition) (Codec.Codec edition)) -> Set.Set edition
acceptedRecoveredEditions validation = acceptedModels . validateRecoveredEditions validation

acceptedModels :: Map.Map edition (ModelReport identity) -> Set.Set edition
acceptedModels = Map.keysSet . Map.filter ((== Heap.Accepted) . modelStatus)

acceptedEditions :: Ord edition => Validation edition
  -> Model.Entity (Codec.Codec edition) (Codec.Codec edition) -> Set.Set edition
acceptedEditions validation = Map.keysSet . Map.filter ((== Heap.Accepted) . Heap.status) . validateEditions validation

validateModel :: Ord edition => Validation edition -> edition
  -> Model.Model (Codec.Codec edition) (Codec.Codec edition) -> ModelReport Int64
validateModel validation edition (_,instances) = ModelReport (populationObligations validation edition)
  (runIdentity (runReadHeapT (Instances.foldRecords record (pure Map.empty) instances) instances) :| [])
  where
    uniqueReports = populationUnique validation edition (resolveReference validation edition instances) []
      (Instances.foldRecords (\identity entity rest -> (toInteger identity,entity):rest) [] instances)
    record identity entity rest = do
      heap <- readHeap
      let report = Heap.Conjunction
            [validateEntityWith (Just (resolveReference validation edition heap)) validation edition entity,
             Map.findWithDefault Heap.Satisfied (toInteger identity) uniqueReports]
          checked = case Map.lookup identity (Instances.conflicts heap) of
            Nothing -> report
            Just occurrences -> Heap.Conjunction
              [Heap.Failure (DuplicateIdentity (fromIntegral identity) (length occurrences)),report]
      Map.insertWith (<>) identity (checked :| []) <$> rest

validateRecovered :: Ord edition => Validation edition -> edition
  -> Recovery.Model (Model.Entity (Codec.Codec edition) (Codec.Codec edition))
  -> ModelReport Raw.EntityId
validateRecovered validation edition model = ModelReport (populationObligations validation edition)
  (runIdentity (runReadHeapT (traverse inspectSection (Recovery.sections model)) allEntities))
  where
    allEntities = Map.unionsWith (<>) (map Recovery.entities (NE.toList (Recovery.sections model)))
    uniqueReports = populationUnique validation edition (resolveRecovered validation edition allEntities)
      [identity | (Raw.EntityId identity,occurrences) <- Map.toList allEntities,
        Recovery.Rejected _ _ <- NE.toList occurrences]
      [(identity,entity) | (Raw.EntityId identity,occurrences) <- Map.toList allEntities,
        Recovery.Accepted entity <- NE.toList occurrences]
    inspectSection section = traverseWithKey (Recovery.entities section)
    traverseWithKey = Map.traverseWithKey inspectOccurrences
    inspectOccurrences key@(Raw.EntityId identity) occurrences = do
      heap <- readHeap
      let count = maybe 0 NE.length (Map.lookup key heap)
          resolve = resolveRecovered validation edition heap
          inspect (Recovery.Accepted entity) = Heap.Conjunction
            [validateEntityWith (Just resolve) validation edition entity,
             Map.findWithDefault Heap.Satisfied identity uniqueReports]
          inspect (Recovery.Rejected _ diagnostics) = Heap.Conjunction
            (map (Heap.Deferred . DecodeIssue) (NE.toList diagnostics))
          check entry = if count == 1 then inspect entry else Heap.Conjunction
            [Heap.Failure (DuplicateIdentity identity count),inspect entry]
      pure (fmap check occurrences)

resolveRecovered :: Ord edition => Validation edition -> edition
  -> Map.Map Raw.EntityId (NonEmpty (Recovery.Entry (Model.Entity (Codec.Codec edition) (Codec.Codec edition))))
  -> Resolve
resolveRecovered validation edition heap = makeResolver validation edition $ \target ->
  case Map.lookup (Raw.EntityId target) heap of
    Nothing -> Left "reference target is missing"
    Just (_ :| (_:_)) -> Left "reference identity has multiple definitions"
    Just (Recovery.Rejected _ _ :| []) -> Right Nothing
    Just (Recovery.Accepted entity :| []) -> Right (Just entity)

-- Index each declared UNIQUE tuple once per participating entity occurrence.
-- Unknown comparisons defer the whole affected population, not just the item
-- whose value could not be compared. Concrete collisions still report failure.
populationUnique :: Ord edition => Validation edition -> edition -> Resolve -> [Integer]
  -> [(Integer,Model.Entity (Codec.Codec edition) (Codec.Codec edition))]
  -> Map.Map Integer (Heap.Report Issue)
populationUnique validation@(Validation _ editions _) edition resolve missing records =
  Map.foldl' finish Map.empty indices
  where
    rules = Map.findWithDefault Map.empty edition editions
    (indices,unavailable) = foldl' addRecord (Map.empty,missing) records
    addRecord (table,unknown) (identity,entity) = case referenceLineage validation edition entity of
      Right (Just lineage) ->
        (foldl' (addRule identity entity) table (concatMap (\name -> Map.findWithDefault [] name rules) lineage),unknown)
      _ -> (table,identity:unknown)
    addRule identity entity table rule@(Unique owner index _ fields normalize) =
      let observations = [(field,entityAccess validation edition (Just resolve) entity field >>= normalize) | field <- fields]
          tuple = traverse (\(_,value) -> either (const Nothing) Eval.valueEqualityKey value) observations
          entry = (identity,observations)
          update previous =
            let UniqueIndex _ members buckets unknown = maybe (UniqueIndex rule Set.empty Map.empty []) id previous
                present = Set.insert identity members
            in Just (case tuple of
              Nothing -> UniqueIndex rule present buckets (entry:unknown)
              Just key -> UniqueIndex rule present (Map.insertWith (++) key [entry] buckets) unknown)
      in Map.alter update (owner,index) table
    finish reports (UniqueIndex (Unique owner _ label _ _) members buckets unknown) =
      let add issue identities result = foldl' (\acc identity -> Map.insertWith
            (\new old -> Heap.Conjunction [old,new]) identity issue acc) result identities
          collided = Map.foldl' (\acc entries -> case entries of
            _:_:_ -> add (Heap.Failure (UniqueIssue owner label entries "equal UNIQUE tuples")) (map fst entries) acc
            _ -> acc) reports buckets
          unavailableEntries = [(identity,[]) | identity <- unavailable]
      in if null unknown && null unavailable then collided else
        add (Heap.Deferred (UniqueIssue owner label (unknown ++ unavailableEntries)
          "UNIQUE population contains unobserved or unsupported value comparisons")) (Set.toList members) collided

resolveReference :: Ord edition => Validation edition -> edition
  -> Instances.Instances (Model.Entity (Codec.Codec edition) (Codec.Codec edition)) -> Resolve
resolveReference validation edition heap = makeResolver validation edition lookupEntity
  where
    lookupEntity identity
      | identity < toInteger (minBound :: Int64) || identity > toInteger (maxBound :: Int64) =
          Left "reference identity is outside the model ID range"
      | Map.member key (Instances.conflicts heap) = Left "reference identity has multiple definitions"
      | otherwise = case Map.lookup key (Instances.unique heap) of
          Nothing -> Left "reference target is missing"
          Just entity -> Right (Just entity)
      where key = fromInteger identity

-- The visited set belongs to a field evaluation, not the stored entity graph:
-- ordinary cycles and repeated references are legal; circular derivations defer.
makeResolver :: Ord edition => Validation edition -> edition
  -> (Integer -> Either String (Maybe (Model.Entity (Codec.Codec edition) (Codec.Codec edition))))
  -> Resolve
makeResolver validation edition lookupEntity = resolve Set.empty
  where
    resolve seen identity = do
      target <- lookupEntity identity
      case target of
        Nothing -> Right Nothing
        Just entity -> do
          lineage <- referenceLineage validation edition entity
          pure (fmap (\names -> Target names (\field ->
            if Set.member (identity,field) seen then Left "cyclic derived reference evaluation"
            else entityAccess validation edition
              (Just (resolve (Set.insert (identity,field) seen))) entity field)) lineage)

entityAccess :: Ord edition => Validation edition -> edition -> Maybe Resolve
  -> Model.Entity (Codec.Codec edition) (Codec.Codec edition) -> Access
entityAccess (Validation editions _ _) edition resolve entity key@(Sem.Field (T.TypeName owner) _) = do
  declarations <- maybe (Left "edition semantics were not supplied") Right (Map.lookup edition editions)
  case entity of
    Model.Simple codec _ -> case Map.lookup (Codec.declarationName codec) declarations of
      Nothing -> Left "entity is unavailable in this edition"
      Just (_,_,derive) -> derive resolve (nativeAccess edition entity) key
    Model.External components ->
      let present = [(name,lineage,derive) | Component.Component codec _ <- toList components,
            let name = Codec.declarationName codec,Just (_,lineage,derive) <- [Map.lookup name declarations]]
          ancestors = Set.fromList [parent | (name,lineage,_) <- present,parent <- lineage,parent /= name]
          readings = [derive resolve (nativeAccess edition entity) key | (name,lineage,derive) <- present,
            Set.notMember name ancestors,owner `elem` lineage]
      in case readings of
        [] -> Left "field owner is absent from the entity"
        first:rest | all (== first) rest -> first
                   | otherwise -> Left "complex entity has conflicting field derivations"

nativeAccess :: edition -> Model.Entity (Codec.Codec edition) (Codec.Codec edition) -> Access
nativeAccess edition entity (Sem.Field (T.TypeName owner) (T.TypeName field)) = case entity of
  Model.Simple codec value -> Codec.scalarField codec edition algebra (owner,field) value
  Model.External components -> case
    [component | component@(Component.Component codec _) <- toList components,Codec.declarationName codec == owner] of
      [Component.Component codec value] -> Codec.scalarField codec edition algebra (owner,field) value
      [] -> Left "field owner component is missing"
      _ -> Left "field owner has duplicate components"

referenceLineage :: Ord edition => Validation edition -> edition
  -> Model.Entity (Codec.Codec edition) (Codec.Codec edition)
  -> Either String (Maybe [B.ByteString])
referenceLineage (Validation editions _ _) edition entity = case entity of
  Model.External components -> do
    declarations <- maybe (Left "edition semantics were not supplied") Right (Map.lookup edition editions)
    let names = [Codec.declarationName codec | Component.Component codec _ <- toList components]
    if null names || length names /= Set.size (Set.fromList names)
      then Left "reference target has empty or duplicate components" else pure ()
    lineages <- traverse (\name -> maybe (Left "reference target component is unavailable in this edition")
      (\(_,lineage,_) -> Right lineage) (Map.lookup name declarations)) names
    let required = Set.fromList (concat lineages)
    if required == Set.fromList names then Right (Just (Set.toList required))
      else Left "reference target is missing ancestor components"
  Model.Simple codec _ -> case Map.lookup edition editions >>= Map.lookup (Codec.declarationName codec) of
    Nothing -> Left "reference target is unavailable in this edition"
    Just (_,lineage,_) -> Right (Just lineage)
