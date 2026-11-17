-- Author: Carter Schonwald
-- First EXPRESS-facing entry into the shared semantic core.
-- Uses existing lexical Scope/BindingAddress and retained DomainRule syntax.
-- Unsupported forms are explicit obligations, never opaque structural matches.
module Stepladder.Express.Semantics.Source
  ( Occurrence(..), Name(..), Field(..), IndexName(..), TypeHead(..), Obligation(..), BridgeError(..)
  , derivedFieldAliases, prepareDerivedAccess, FieldPath(..), readFieldPath
  , Meaning, elaborate, elaborateWithReferences, typeIdentity, normalType, residualType, sourceContext, resolveObservedValue, evaluateBound, checkAggregateBounds, checkUniqueValues, checkWidth, prepareScalarObligation, prepareScalarInspection, ScalarIssue, prepareEntityWhere, EntityWhereIssue(..), prepareEntityWhereInspection
  ) where
import qualified Data.Text as Text
import qualified Data.Map.Strict as M
import Data.Foldable (toList)
import Data.Functor.Identity (Identity(..))
import Data.Maybe (isJust, catMaybes)
import Stepladder.Express.Scope
import Stepladder.Express.Source hiding (Reference)
import Stepladder.Express.Type
import Stepladder.Express.Routine (DomainRule)
import qualified Stepladder.Express.Evaluate as E
import qualified Stepladder.Express.Semantics.Heap as Heap
import qualified Stepladder.Express.Expression as X
import Stepladder.Internal.Express.Parser (isBuiltinFunction)
import qualified Stepladder.Express.Entity as A
import qualified Stepladder.Express.Schema as S
import Data.Primitive.SmallArray (smallArrayFromList)
import Stepladder.Express.Semantics.Graph
import qualified Stepladder.Express.Semantics.Scalar as V

-- Source provenance: source occurrence plus a binding address within that source.
-- Equality of these keys is not a test of declaration semantics.
newtype Occurrence = Occurrence String deriving (Eq, Ord, Show)
data Name = Name !Occurrence !BindingAddress deriving (Eq, Ord, Show)
-- Qualified field origin survives diamonds and renamed redeclarations. Source
-- occurrence provenance stays in the residual, not in this cross-edition key.
data Field = Field !TypeName !TypeName deriving (Eq, Ord, Show)
-- A field's identity is not the path used to reach it through the heap.
data FieldPath = LocalField !Field | ReferencedField !FieldPath !Field
  deriving (Eq, Ord, Show)

readFieldPath :: (Field -> Either String E.ScalarValue)
  -> (E.ScalarValue -> Field -> Either String E.ScalarValue)
  -> FieldPath -> Either String E.ScalarValue
readFieldPath local reference path = case path of
  LocalField field -> local field
  ReferencedField base field -> readFieldPath local reference base >>= (\value -> reference value field)
data IndexName = IndexField !Field | IndexGlobal !Name | IndexBuiltin !TypeName
  deriving (Eq, Ord, Show)
data TypeHead = Boolean | Logical | Integer | Number | Real | String | Binary
  | ListOf | SetOf | BagOf
  | ArrayOf | OptionalValue | IndexExpression !(V.Value IndexName)
  | EnumerationOf | EnumerationItem !TypeName | EntityReference !Name
  deriving (Eq, Ord, Show)
-- Scope is the defining lexical environment, not the caller's scope.
-- The core never compares obligation closures as structural tags.
data Obligation = Predicate !Name !Scope !DomainRule
  | TypeRestriction !Name !Scope !(TypeExpr Name)
  | EntityRestriction !Name !Scope !EntitySource
  | ReferenceOrigin !Name
data BridgeError
  = BindingFailure !ScopeError
  | MissingBinding !TypeName
  | NeedsTypeElaboration !TypeName !(TypeExpr TypeName)
  | NeedsDeclarationElaboration !SourceDeclaration
  | NonIntegerIndex !TypeName !(E.Scalar IndexName)
  | LayoutBinding !S.BindingError
  | LayoutFailure !S.LayoutError
  | LineageFailure !S.LineageError
  | IndexNormalization !TypeName !V.Error
  deriving Show
data Meaning = Meaning !Occurrence !Scope !SchemaSource !S.Schema !(Evaluation Name TypeHead Field Obligation)

-- Global rules/subtype declarations and INVERSE expressions are retained here;
-- normalType is structural sharing, never a whole-schema equivalence verdict.
sourceContext :: Meaning -> SchemaSource
sourceContext (Meaning _ _ source _ _) = source

elaborate :: Occurrence -> SchemaSource -> Either BridgeError Meaning
elaborate occurrence = elaborateWithReferences occurrence M.empty

-- A reference target is resolved through an explicit correspondence. Its
-- original source address is an annotation, not an extra carrier distinction.
elaborateWithReferences :: Occurrence -> M.Map TypeName Name -> SchemaSource -> Either BridgeError Meaning
elaborateWithReferences occurrence sharedTargets source = do
  scope <- either (Left . BindingFailure) Right (schemaScope source)
  layout <- either (Left . LayoutBinding) Right
    (S.bindSchema (catMaybes (map projection (toList (sourceDeclarations source)))))
  entries <- catMaybes <$> traverse (declaration scope layout) (toList (sourceDeclarations source))
  pure (Meaning occurrence scope source layout (evaluate (M.fromList entries)))
  where
    projection (SourceType label body _) = Just (label,S.DefinedType body)
    projection (SourceEntity entity) = Just (sourceEntityName entity,S.EntityType
      (A.EntityLayout (sourceEntityName entity) (sourceInstantiation entity)
        (sourceSubtypeConstraint entity) (sourceSupertypes entity) (sourceExplicit entity)
        (smallArrayFromList
          ([header | DerivedAttribute header _ <- toList (sourceDerived entity)] ++
           [A.DerivedHeader name (inverseType multiplicity target) |
             InverseAttribute name multiplicity target _ <- toList (sourceInverse entity)]))))
    projection _ = Nothing
    inverseType SingleInverse target = NamedType target
    inverseType (InverseSet bounds) target = SetType bounds (NamedType target)
    inverseType (InverseBag bounds) target = BagType bounds (NamedType target)
    resolve scope label = do
      _ <- either (Left . BindingFailure) Right (lookupType label scope)
      maybe (Left (MissingBinding label)) (Right . Name occurrence)
        (bindingAddress label scope)
    declaration scope layout (SourceType label body predicates) = do
      owner <- resolve scope label
      term <- typ layout scope label body
      pure (Just (owner,foldr (\predicate rest -> Constrained (Predicate owner scope predicate) rest)
        term (toList predicates)))
    declaration scope layout (SourceEntity entity) = do
      let label = sourceEntityName entity
      owner <- resolve scope label
      target <- maybe (Left (MissingBinding label)) Right (S.lookupDeclaration label layout)
      slots <- either (Left . LayoutFailure) Right (S.entityAttributeSlots target)
      fields <- traverse (field layout scope) (toList slots)
      ancestors <- either (Left . LineageFailure) Right (S.entityLineage target)
      restrictions <- traverse (entityRestriction scope . S.declarationName) (toList ancestors)
      pure (Just (owner,foldr Constrained (Node (Record (M.fromList fields))) restrictions))
    declaration _ _ (SourceRoutine _) = Right Nothing
    declaration _ _ (SourceRule _) = Right Nothing
    declaration _ _ (SourceSubtype _) = Right Nothing
    declaration _ _ other = Left (NeedsDeclarationElaboration other)
    field layout scope slot = do
      let attribute = S.slotAttribute slot
          label = S.declarationName (S.slotDeclaration slot)
          key = Field (S.declarationName (S.slotOrigin slot)) (S.slotOriginalName slot)
      term <- typ layout scope label (fmap S.declarationName (A.attributeType attribute))
      pure (key,case A.attributePresence attribute of
        Required -> term
        Optional -> Node (Constructor OptionalValue [term]))
    entityRestriction scope label = do
      target <- either (Left . BindingFailure) Right (lookupType label scope)
      owner <- resolve scope label
      case scopedValue target of
        SourceEntity entity -> Right (EntityRestriction owner (definingScope target) entity)
        other -> Left (NeedsDeclarationElaboration other)
    typ layout scope owner body = case body of
      NamedType label -> do
        identity <- resolve scope label
        target <- either (Left . BindingFailure) Right (lookupType label scope)
        pure (case scopedValue target of
          SourceEntity _ -> Constrained (ReferenceOrigin identity)
            (Node (Constructor (EntityReference (M.findWithDefault identity label sharedTargets)) []))
          _ -> Reference identity)
      SelectType alternatives -> Union <$> traverse (\label -> Reference <$> resolve scope label) (toList alternatives)
      EnumerationType items -> retain (Node (Constructor EnumerationOf
        [Node (Constructor (EnumerationItem item) []) | item <- toList items]))
      BooleanType -> primitive Boolean
      LogicalType -> primitive Logical
      IntegerType -> primitive Integer
      NumberType -> primitive Number
      RealType precision -> sized (isJust precision) Real
      StringType width -> sized (isJust width) String
      BinaryType width -> sized (isJust width) Binary
      ListType _ _ element -> aggregate ListOf element
      SetType _ element -> aggregate SetOf element
      BagType _ element -> aggregate BagOf element
      ArrayType (Bounds lower upper) presence _ element -> do
        low <- index lower
        high <- index upper
        item <- typ layout scope owner element
        let content = case presence of
              Required -> item
              Optional -> Node (Constructor OptionalValue [item])
        retain (Node (Constructor ArrayOf [low,high,content]))
      _ -> Left (NeedsTypeElaboration owner body)
      where
        retain term = do
          identity <- resolve scope owner
          resolved <- traverse (resolve scope) body
          pure (Constrained (TypeRestriction identity scope resolved) term)
        sized False scalar = primitive scalar
        sized True scalar = primitive scalar >>= retain
        aggregate tag element = do
          evaluated <- typ layout scope owner element
          retain (Node (Constructor tag [evaluated]))
        index (BoundExpr expression) = do
          value <- either (Left . IndexNormalization owner) Right
            (V.normalize scope (IndexGlobal . Name occurrence) unqualifyIndex
              (fmap (fmap IndexField) . resolveField layout owner) (indexCall scope) expression)
          case value of
            V.Known (E.IntegerValue _) -> primitive (IndexExpression value)
            V.Neutral _ -> primitive (IndexExpression value)
            V.Known other -> Left (NonIntegerIndex owner other)
    unqualifyIndex (IndexGlobal (Name here address)) | here == occurrence = Right address
    unqualifyIndex _ = Left V.ForeignIdentity
    indexCall scope name@(TypeName text)
      | isBuiltinFunction text = Right (IndexBuiltin name)
      | otherwise = case lookupValue name scope of
          Just target | DeclarationBinding (SourceRoutine _) <- scopedValue target ->
            maybe (Left (V.Unbound name)) (Right . IndexGlobal . Name occurrence)
              (bindingAddress name scope)
          _ -> Left (V.Unbound name)
    primitive scalar = Right (Node (Constructor scalar []))

typeIdentity :: TypeName -> Meaning -> Maybe Name
typeIdentity label (Meaning occurrence scope _ _ _) = Name occurrence <$> bindingAddress label scope

normalType :: TypeName -> Meaning -> Maybe (Normal Name TypeHead Field)
normalType label (Meaning occurrence scope _ _ evaluation) = do
  address <- bindingAddress label scope
  quoteRoot (Name occurrence address) evaluation

residualType :: TypeName -> Meaning -> Maybe (Residual Name TypeHead Field Obligation)
residualType label (Meaning occurrence scope _ _ evaluation) = do
  address <- bindingAddress label scope
  residualRoot (Name occurrence address) evaluation

-- Adapter for the shared executable scalar fragment. Heap accessors supply the
-- actual scalar in the obligation's defining enumeration/name context.
prepareScalarObligation :: Obligation -> Either String (E.ScalarValue -> Heap.Decision)
prepareScalarObligation obligation = case obligation of
  ReferenceOrigin _ -> Right (const Heap.Holds) -- Provenance, not a predicate.
  Predicate _ scope rule -> do
    prepared <- either (Left . show) Right (E.prepareScalarPredicate scope rule)
    pure (\value -> case E.checkScalarPredicate prepared value of
      Left failure -> Heap.Stuck (show failure)
      Right E.TrueValue -> Heap.Holds
      Right E.FalseValue -> Heap.Fails "predicate returned FALSE"
      Right E.UnknownValue -> Heap.Stuck "predicate returned UNKNOWN")
  TypeRestriction _ scope expression -> case expression of
    ListType bounds uniqueness _ -> aggregate scope bounds False uniqueness
    BagType bounds _ -> aggregate scope bounds False Repeated
    SetType bounds _ -> aggregate scope bounds False Unique
    ArrayType bounds _ uniqueness _ -> aggregate scope (Just bounds) True uniqueness
    StringType (Just width) -> sized scope width (\value -> case value of E.TextValue text -> Just (toInteger (Text.length text)); _ -> Nothing)
    BinaryType (Just width) -> sized scope width (\value -> case value of E.BinaryValue bits _ -> Just (toInteger bits); _ -> Nothing)
    EnumerationType _ -> Right (const Heap.Holds) -- Carrier traversal checks membership.
    _ -> Left "type restriction requires further heap evaluation"
  _ -> Left "obligation requires type/entity/model heap evaluation"
  where
    sized scope (Width bound fixed) measure = do
      limit <- evaluate scope bound
      pure $ \value -> case (limit,measure value) of
        (E.IntegerValue width,Just count) -> checkWidth fixed width count
        _ -> Heap.Stuck "width or value length is not determined"
    aggregate scope bounds isArray uniqueness = do
      limits <- traverse (\(Bounds lower upper) -> (,) <$> evaluate scope lower <*> evaluate scope upper) bounds
      pure $ \value -> case value of
        E.AggregateValue values ->
          case checkAggregateBounds isArray limits (toInteger (length values)) of
            Heap.Holds | uniqueness == Repeated -> Heap.Holds
                       | otherwise -> checkUniqueValues values
            decision -> decision
        _ -> Heap.Fails "expected an aggregate"
    evaluate scope (BoundExpr expression) = do
      prepared <- either (Left . show) Right (E.prepareScalarExpression scope expression)
      either (Left . show) Right (E.executeScalarExpression prepared)


-- Actual values remain in reports. Prepared callbacks are graph payloads,
-- paired with their source obligation; they are not serialized/reparsed values.
type ScalarIssue = Heap.Issue Name TypeHead Field Obligation E.ScalarValue

prepareScalarInspection :: TypeName -> Meaning
  -> Either String (E.ScalarValue -> Heap.Report ScalarIssue)
prepareScalarInspection label meaning = do
  root <- maybe (Left "missing residual type") Right (residualType label meaning)
  identity <- maybe (Left "missing type identity") Right (typeIdentity label meaning)
  let prepare obligation = (obligation,either (const . Heap.Stuck) id (prepareScalarObligation obligation))
      prepared = runIdentity (traverseResidual (Identity . prepare) root)
      algebra = Heap.HeapAlgebra scalarLayer (\(_,check) -> check) (\_ _ -> Heap.Stuck "unresolved scalar neutral")
      forget = fmap (\(Heap.Issue path value cause) -> Heap.Issue path value (fmap fst cause))
  pure (\original -> case resolveObservedValue meaning original of
    Left reason -> Heap.Failure (Heap.Issue [] original (Heap.FailedNeutral identity reason))
    Right value -> case value of
      E.IndeterminateValue -> Heap.Deferred (Heap.Issue [] value (Heap.DeferredNeutral identity "indeterminate value"))
      _ -> forget (Heap.inspectResidual algebra prepared value))
  where
    scalarLayer layer (E.SelectedValue _ payload) = scalarLayer layer payload
    scalarLayer layer value = case (layer,value) of
      (Constructor (EntityReference _) [],E.ReferenceValue _) -> Right []
      (Record _,E.ReferenceValue _) -> Right []
      (Constructor tag [element],E.AggregateValue values) | tag `elem` [ListOf,SetOf,BagOf] ->
        Right [(Heap.IndexAt index,element,item) | (index,item) <- zip [1..] values]
      (Constructor ArrayOf [_,_,element],E.AggregateValue values) ->
        Right [(Heap.IndexAt index,element,item) | (index,item) <- zip [1..] values]
      (Constructor OptionalValue [_],E.IndeterminateValue) -> Right []
      (Constructor OptionalValue [element],item) -> Right [(Heap.PayloadAt,element,item)]
      (Constructor Binary [],E.BinaryValue _ _) -> Right []
      (Constructor String [],E.TextValue _) -> Right []
      (Constructor Integer [],E.IntegerValue _) -> Right []
      (Constructor Real [],E.IntegerValue _) -> Right []
      (Constructor Real [],E.RealValue _) -> Right []
      (Constructor Real [],E.Float64Value number) | not (isNaN number || isInfinite number) -> Right []
      (Constructor Number [],E.IntegerValue _) -> Right []
      (Constructor Number [],E.RealValue _) -> Right []
      (Constructor Number [],E.Float64Value number) | not (isNaN number || isInfinite number) -> Right []
      (Constructor Boolean [],E.LogicalValue logical) | logical /= E.UnknownValue -> Right []
      (Constructor Logical [],E.LogicalValue _) -> Right []
      (Constructor EnumerationOf choices,E.EnumerationValue _ ordinal)
        | ordinal >= 0 && ordinal < length choices ->
            Right [(Heap.PayloadAt,choices !! ordinal,value)]
      (Constructor (EnumerationItem _) [],E.EnumerationValue _ _) -> Right []
      _ -> Left "loaded scalar does not have the required carrier shape"

resolveField :: S.Schema -> TypeName -> X.Expression -> Either V.Error (Maybe Field)
resolveField layout owner expression = case X.expressionNode expression of
  X.Reference name -> lookupField owner name False
  X.Qualified (X.Expression _ (X.Constant X.Self)) (X.Attribute name) ->
    lookupField owner name True
  X.Qualified (X.Expression _ (X.Qualified (X.Expression _ (X.Constant X.Self)) (X.Group group))) (X.Attribute name) -> do
    target <- maybe (Left (V.Unbound owner)) Right (S.lookupDeclaration owner layout)
    lineage <- either (const (Left (V.Unsupported expression))) Right (S.entityLineage target)
    if group `elem` map S.declarationName (toList lineage)
      then lookupField group name True else Left (V.Unbound group)
  _ -> Right Nothing
  where
    lookupField group name required = case S.lookupDeclaration group layout of
      Just target | S.EntityType _ <- S.declarationBody target -> do
        slots <- either (const (Left (V.Unsupported expression))) Right (S.entityAttributeSlots target)
        let matches = [slot | slot <- toList slots, visible (A.attributeName (S.slotAttribute slot)) == name]
        case matches of
          [slot] -> Right (Just (Field (S.declarationName (S.slotOrigin slot)) (S.slotOriginalName slot)))
          [] | not required -> Right Nothing
             | otherwise -> Left (V.Unbound name)
          _ -> Left (V.Ambiguous name)
      _ | not required -> Right Nothing
        | otherwise -> Left (V.Unbound name)
    visible (A.DeclaredAttribute name) = name
    visible (A.RedeclaredAttribute _ original renamed) = maybe original id renamed

-- Follow only schema-typed entity references. Unsupported SELECT narrowing and
-- aggregate indexing remain explicit evaluator obligations, not guessed paths.
resolveFieldPath :: S.Schema -> TypeName -> X.Expression -> Either V.Error (Maybe FieldPath)
resolveFieldPath layout owner expression = fmap (fmap fst) (resolve expression)
  where
    unsupported :: Either V.Error a
    unsupported = Left (V.Unsupported expression)
    declaration name = maybe (Left (V.Unbound name)) Right (S.lookupDeclaration name layout)
    fieldType declaring key = do
      target <- declaration declaring
      slots <- either (const unsupported) (Right . toList) (S.entityAttributeSlots target)
      case [A.attributeType (S.slotAttribute slot) | slot <- slots,
            Field (S.declarationName (S.slotOrigin slot)) (S.slotOriginalName slot) == key] of
        [body] -> Right body
        _ -> unsupported
    entity body = case body of
      NamedType target -> do
        resolved <- either (const unsupported) Right (S.resolveAlias target)
        case S.declarationBody resolved of
          S.EntityType _ -> Right resolved
          _ -> unsupported
      _ -> unsupported
    resolve node = do
      direct <- resolveField layout owner node
      case direct of
        Just key -> Just . (,) (LocalField key) <$> fieldType owner key
        Nothing -> case X.expressionNode node of
          X.Qualified base (X.Attribute name) -> do
            parent <- resolve base
            case parent of
              Nothing -> Right Nothing
              Just (path,body) -> do
                target <- entity body
                let declaring = S.declarationName target
                    selector = X.Expression (X.expressionSpan node) (X.Qualified
                      (X.Expression (X.expressionSpan base) (X.Constant X.Self)) (X.Attribute name))
                key <- resolveField layout declaring selector >>= maybe unsupported Right
                typ <- fieldType declaring key
                pure (Just (ReferencedField path key,typ))
          X.Qualified base (X.Group group) -> do
            parent <- resolve base
            case parent of
              Nothing -> Right Nothing
              Just (path,body) -> do
                target <- entity body
                lineage <- either (const unsupported) (Right . toList) (S.entityLineage target)
                if group `elem` map S.declarationName lineage then do
                  narrowed <- declaration group
                  pure (Just (path,NamedType narrowed))
                else unsupported
          X.Parenthesized nested -> resolve nested
          _ -> Right Nothing

-- Prepare the WHERE portion of an entity obligation using exactly the same
-- qualified-field resolver as index normalization. UNIQUE/population and other
-- model checks are not silently represented by this scalar subset.
prepareEntityWhere :: Meaning -> Obligation
  -> Either String [(Obligation,Either String (E.BoundPredicate FieldPath))]
prepareEntityWhere (Meaning _ _ _ layout _) obligation = case obligation of
  EntityRestriction identity scope entity ->
    pure (map (prepare identity scope (sourceEntityName entity)) (toList (sourceWhere entity)))
  _ -> Left "expected an entity restriction"
  where
    prepare identity scope owner rule =
      let bind expression = either
            (Left . E.UnsupportedConstruct (X.expressionSpan expression) . show) Right
            (resolveFieldPath layout owner expression)
          prepared = either (Left . show) Right (E.prepareBoundPredicate scope bind rule)
      in (Predicate identity scope rule,prepared)

-- This report covers only the entity WHERE rules. It deliberately does not
-- advertise edition validity: carrier, UNIQUE, and population checks are separate
-- residual obligations. Each failed/deferred rule retains its source and every
-- requested field observation, including unsupported access and actual values.
data EntityWhereIssue = EntityWhereIssue
  { whereObligation :: !Obligation
  , whereFields :: ![(FieldPath,Either String E.ScalarValue)]
  , whereReason :: !String
  }

prepareEntityWhereInspection :: Meaning -> Obligation
  -> Either String ((FieldPath -> Either String E.ScalarValue) -> Heap.Report EntityWhereIssue)
prepareEntityWhereInspection meaning obligation = do
  rules <- prepareEntityWhere meaning obligation
  pure (\access -> Heap.Conjunction (map (inspect access) rules))
  where
    inspect access (origin,prepared) = case prepared of
      Left reason -> Heap.Deferred (EntityWhereIssue origin [] reason)
      Right predicate ->
        let observations = [(key,access key) | key <- toList (E.predicateBindings predicate)]
            issue reason = EntityWhereIssue origin observations reason
        in case traverse snd observations of
          Left reason -> Heap.Deferred (issue reason)
          Right values ->
            let bindings = M.fromList (zip (map fst observations) values)
                readField key = maybe (Left (E.InvalidArgument 0)) Right (M.lookup key bindings)
            in case E.checkBoundPredicate predicate readField of
              Left failure -> Heap.Deferred (issue (show failure))
              Right E.FalseValue -> Heap.Failure (issue "predicate returned FALSE")
              Right E.UnknownValue -> Heap.Deferred (issue "predicate returned UNKNOWN")
              Right E.TrueValue -> Heap.Satisfied

-- Direct field aliases are equations, not a same-spelling heuristic. Keep only
-- derived fields of this entity's lineage; arbitrary expressions remain outside
-- this projection and retain their ordinary residual obligations.
derivedFieldAliases :: Meaning -> TypeName -> Either String [(Field,Field)]
derivedFieldAliases (Meaning _ _ source layout _) owner = do
  target <- maybe (Left "missing entity for derived aliases") Right (S.lookupDeclaration owner layout)
  lineage <- either (Left . show) (Right . toList) (S.entityLineage target)
  let owners = map S.declarationName lineage
      entities = [entity | SourceEntity entity <- toList (sourceDeclarations source),
                           sourceEntityName entity `elem` owners]
  fmap concat (traverse aliases entities)
  where
    aliases entity = fmap catMaybes (traverse (alias (sourceEntityName entity)) (toList (sourceDerived entity)))
    alias declaring (DerivedAttribute header expression) = do
      destination <- either (Left . show) Right (resolveField layout declaring expression)
      let name = case A.derivedName header of
            A.DeclaredAttribute label -> X.Expression (X.SourceSpan 0 0) (X.Reference label)
            A.RedeclaredAttribute group label _ -> X.Expression (X.SourceSpan 0 0)
              (X.Qualified (X.Expression (X.SourceSpan 0 0)
                (X.Qualified (X.Expression (X.SourceSpan 0 0) (X.Constant X.Self)) (X.Group group)))
                (X.Attribute label))
      case destination of
        Nothing -> pure Nothing
        Just field -> do
          origin <- either (Left . show) Right (resolveField layout declaring name)
          pure ((\key -> (key,field)) <$> origin)

-- Derived values are evaluated from native field observations in their defining
-- lexical scope. Recursion is diagnosed; unsupported expressions stay deferred.
prepareDerivedAccess :: Meaning -> TypeName
  -> Either String ((E.ScalarValue -> Field -> Either String E.ScalarValue)
    -> (Field -> Either String E.ScalarValue) -> Field -> Either String E.ScalarValue)
prepareDerivedAccess meaning@(Meaning _ scope _ layout _) owner = do
  target <- maybe (Left "missing entity for derived evaluation") Right (S.lookupDeclaration owner layout)
  lineage <- either (Left . show) (Right . toList) (S.entityLineage target)
  equations <- M.fromList . concat <$> traverse prepareEntity lineage
  let access reference native seen key
        | key `elem` seen = Left "cyclic derived field evaluation"
        | otherwise = case M.lookup key equations of
            Nothing -> native key
            Just prepared -> do
              expression <- prepared
              let keys = toList (E.expressionBindings expression)
              values <- traverse (\path -> readFieldPath (access reference native (key:seen)) reference path
                >>= resolveObservedValue meaning) keys
              let bindings = M.fromList (zip keys values)
              either (Left . show) Right (E.executeBoundExpression expression
                (\field -> maybe (Left E.InvalidResult) Right (M.lookup field bindings)))
  pure (\reference native -> access reference native [])
  where
    prepareEntity declaration = do
      scoped <- either (Left . show) Right (lookupType (S.declarationName declaration) scope)
      case scopedValue scoped of
        SourceEntity entity -> traverse (prepare (definingScope scoped) (sourceEntityName entity)) (toList (sourceDerived entity))
        _ -> Left "non-entity in derived evaluation lineage"
    prepare defining declaring (DerivedAttribute header expression) = do
      let at = X.Expression (X.expressionSpan expression)
          selector = case A.derivedName header of
            A.DeclaredAttribute name -> at (X.Reference name)
            A.RedeclaredAttribute group name _ -> at (X.Qualified
              (at (X.Qualified (at (X.Constant X.Self)) (X.Group group))) (X.Attribute name))
          bind node = either (Left . E.UnsupportedConstruct (X.expressionSpan node) . show) Right
            (resolveFieldPath layout declaring node)
      key <- either (Left . show) Right (resolveField layout declaring selector)
        >>= maybe (Left "derived field absent from semantic layout") Right
      pure (key,either (Left . show) Right (E.prepareBoundExpression defining bind expression))

-- Bounds use the retained schema scope and the shared expression evaluator.
evaluateBound :: Meaning -> BoundExpr -> Either String E.ScalarValue
evaluateBound (Meaning _ scope _ _ _) (BoundExpr expression) = do
  prepared <- either (Left . show) Right (E.prepareScalarExpression scope expression)
  either (Left . show) Right (E.executeScalarExpression prepared)

checkAggregateBounds :: Bool -> Maybe (E.ScalarValue,E.ScalarValue) -> Integer -> Heap.Decision
checkAggregateBounds isArray limits count = case limits of
  Nothing -> Heap.Holds
  Just (E.IntegerValue lo,E.IntegerValue hi) ->
    decide (if isArray then count == hi - lo + 1 else count >= lo && count <= hi)
  Just (E.IntegerValue lo,E.IndeterminateValue) | not isArray -> decide (count >= lo)
  _ -> Heap.Stuck "aggregate bounds are not determined"
  where
    decide True = Heap.Holds
    decide False = Heap.Fails "aggregate cardinality violates bounds"

resolveObservedValue :: Meaning -> E.ScalarValue -> Either String E.ScalarValue
resolveObservedValue meaning@(Meaning _ scope _ _ _) value = case value of
  E.ObservedEnumeration owner member -> either (Left . show) Right
    (E.resolveEnumeration scope (TypeName owner) (TypeName member))
  E.SelectedValue name payload -> E.SelectedValue name <$> resolveObservedValue meaning payload
  E.AggregateValue values -> E.AggregateValue <$> traverse (resolveObservedValue meaning) values
  _ -> Right value

checkUniqueValues :: [E.ScalarValue] -> Heap.Decision
checkUniqueValues = walk M.empty False (1 :: Integer)
  where
    walk _ unknown _ [] = if unknown then Heap.Stuck "some aggregate members require further value-equality evaluation" else Heap.Holds
    walk seen unknown position (value:rest) = case E.valueEqualityKey value of
      Nothing -> walk seen True (position+1) rest
      Just key -> case M.lookup key seen of
        Just earlier -> Heap.Fails ("equal aggregate members at positions " ++ show earlier ++ " and " ++ show position)
        Nothing -> walk (M.insert key position seen) unknown (position+1) rest

checkWidth :: Fixedness -> Integer -> Integer -> Heap.Decision
checkWidth fixed width count
  | (case fixed of FixedWidth -> count == width; VariableWidth -> count <= width) = Heap.Holds
  | otherwise = Heap.Fails "value length violates the edition width"
