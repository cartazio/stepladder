{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE DeriveTraversable #-}
-- Author: Carter Schonwald
-- Executable rational-numeric/LOGICAL/enumeration fragment of EXPRESS. Preparation resolves variable
-- names to slots, orders acyclic local initializers, and rejects unsupported
-- constructs throughout the body. Execution owns a private STE frame. This is
-- not full type elaboration, domain-rule validation, or a CAD storage format.
-- Semantics: Part 11:2004 9.5.3-4, 12.1, 12.2, 12.4, 13.3-7, 13.9-11, checked against
-- its identical GOST R ISO 10303-11-2009 adoption (allgosts.ru).
module Stepladder.Express.Evaluate
  ( Logical(..), ScalarValue, Scalar(..), ScalarFunction, resolveEnumeration, ComparisonError(..), compareValues, valueEqualityKey
  , PreparationError(..), EvaluationError(..)
  , prepareScalarFunction, executeScalar
  , ScalarExpression, prepareScalarExpression, executeScalarExpression
  , reduceScalarLayer
  , ScalarDomain, RuleResult(..), prepareScalarDomain, checkScalarDomain
  , ScalarPredicate, prepareScalarPredicate, checkScalarPredicate
  , BoundExpression, expressionBindings, prepareBoundExpression, executeBoundExpression
  , BoundPredicate, predicateBindings, prepareBoundPredicate, checkBoundPredicate
  ) where

import Control.Monad (unless)
import Control.Monad.STE (STE, handleSTE, throwSTE)
import Control.Monad.Trans.Class (lift)
import Control.Monad.Trans.State.Strict (StateT, get, put, modify', runStateT)
import qualified Data.ByteString.Char8 as B
import Data.Text (Text)
import Data.ByteString.Short (ShortByteString)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Text
import Data.Foldable (toList)
import Data.Graph (SCC(..), stronglyConnComp)
import Numeric (readFloat)
import GHC.Float (castDoubleToWord64)
import qualified Data.IntMap.Strict as IntMap
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Data.Primitive.SmallArray (SmallArray, SmallMutableArray, smallArrayFromList, sizeofSmallArray, indexSmallArray,
  newSmallArray, readSmallArray, writeSmallArray)
import Data.Primitive.MutVar (MutVar, newMutVar, readMutVar, modifyMutVar')
import qualified Stepladder.Express.Expression as E
import Stepladder.Express.Routine
import Stepladder.Express.Scope
import Stepladder.Express.Source
import qualified Stepladder.Express.Statement as S
import Stepladder.Express.Type

-- UNKNOWN is a LOGICAL value. Indeterminate '?' is distinct, including under
-- equality: UNKNOWN = UNKNOWN is TRUE, whereas ? = ? is UNKNOWN.
data Logical = FalseValue | UnknownValue | TrueValue deriving (Eq, Ord, Show)
-- Runtime enum addresses are program-relative. Normalization instantiates the
-- same value datatype with occurrence-qualified identities before comparison.
type ScalarValue = Scalar BindingAddress
data Scalar identity = IntegerValue !Integer | RealValue !Rational | Float64Value !Double
  | BinaryValue !Int !ShortByteString | InvalidValue !String !(Scalar identity) | ObservedEnumeration !B.ByteString !B.ByteString | SelectedValue !B.ByteString !(Scalar identity) | AggregateValue ![Scalar identity] | ReferenceValue !Integer | TextValue !Text | LogicalValue !Logical | EnumerationValue !identity !Int | IndeterminateValue
  deriving (Show, Functor, Foldable, Traversable)

-- Structural equality/order for normalization keys. Float bits are retained,
-- including signed zero and NaN payloads; EXPRESS numeric comparison is below.
instance Eq identity => Eq (Scalar identity) where
  IntegerValue a == IntegerValue b = a == b
  RealValue a == RealValue b = a == b
  Float64Value a == Float64Value b = castDoubleToWord64 a == castDoubleToWord64 b
  BinaryValue a x == BinaryValue b y = a == b && x == y
  InvalidValue a x == InvalidValue b y = a == b && x == y
  ObservedEnumeration a x == ObservedEnumeration b y = a == b && x == y
  SelectedValue a x == SelectedValue b y = a == b && x == y
  AggregateValue a == AggregateValue b = a == b
  ReferenceValue a == ReferenceValue b = a == b
  TextValue a == TextValue b = a == b
  LogicalValue a == LogicalValue b = a == b
  EnumerationValue a i == EnumerationValue b j = a == b && i == j
  IndeterminateValue == IndeterminateValue = True
  _ == _ = False

instance Ord identity => Ord (Scalar identity) where
  compare (IntegerValue a) (IntegerValue b) = compare a b
  compare (RealValue a) (RealValue b) = compare a b
  compare (Float64Value a) (Float64Value b) = compare (castDoubleToWord64 a) (castDoubleToWord64 b)
  compare (BinaryValue a x) (BinaryValue b y) = compare (a,x) (b,y)
  compare (InvalidValue a x) (InvalidValue b y) = compare (a,x) (b,y)
  compare (ObservedEnumeration a x) (ObservedEnumeration b y) = compare (a,x) (b,y)
  compare (SelectedValue a x) (SelectedValue b y) = compare (a,x) (b,y)
  compare (AggregateValue a) (AggregateValue b) = compare a b
  compare (ReferenceValue a) (ReferenceValue b) = compare a b
  compare (TextValue a) (TextValue b) = compare a b
  compare (LogicalValue a) (LogicalValue b) = compare a b
  compare (EnumerationValue a i) (EnumerationValue b j) = compare (a,i) (b,j)
  compare a b = compare (scalarTag a) (scalarTag b)

scalarTag :: Scalar identity -> Int
scalarTag (IntegerValue _) = 0
scalarTag (RealValue _) = 1
scalarTag (Float64Value _) = 2
scalarTag (LogicalValue _) = 3
scalarTag (EnumerationValue _ _) = 4
scalarTag IndeterminateValue = 5
scalarTag (TextValue _) = 6
scalarTag (ReferenceValue _) = 7
scalarTag (AggregateValue _) = 8
scalarTag (SelectedValue _ _) = 9
scalarTag (ObservedEnumeration _ _) = 10
scalarTag (InvalidValue _ _) = 11
scalarTag (BinaryValue _ _) = 12
data ScalarType = TextScalar | IntegerScalar | RealScalar | NumberScalar | BooleanScalar | LogicalScalar
  | EnumerationScalar !BindingAddress !Int deriving (Eq, Show)

data ScalarFunction = ScalarFunction !FunctionId !Program
-- A closed expression uses the same preparation and execution cases as functions.
data ScalarExpression = ScalarExpression !Expression !Program
newtype FunctionId = FunctionId Int deriving (Eq, Ord)
newtype Program = Program (SmallArray FunctionBody)
data FunctionBody = FunctionBody !(Maybe FunctionId) !Int !(SmallArray ScalarType) !ScalarType
  !(SmallArray Initialization) !(SmallArray Instruction)

data Compilation = Compilation !(Map.Map BindingAddress FunctionId) !(IntMap.IntMap FunctionBody)
  !(Map.Map BindingAddress (FunctionId,Slot))
type Compile = StateT Compilation (Either PreparationError)

compile :: Compile a -> Either PreparationError (a,Program)
compile action = do
  (result,Compilation _ bodies _) <- runStateT action (Compilation Map.empty IntMap.empty Map.empty)
  ordered <- orderInitializers bodies
  pure (result,Program (smallArrayFromList (IntMap.elems ordered)))

data ScalarDomain = ScalarDomain !ScalarType !(SmallArray ScalarRule) !Program
data ScalarRule = ScalarRule !TypeName !(Maybe TypeName) !E.SourceSpan !Expression
data RuleResult = RuleResult
  { ruleOwner :: !TypeName
  , ruleLabel :: !(Maybe TypeName)
  , ruleSpan :: !E.SourceSpan
  , ruleOutcome :: !Logical
  } deriving (Eq, Show)

-- A separate check, never an implicit coercion while reading or writing CAD.
-- Keep inherited predicates and their provenance; UNKNOWN is not a pass/fail bit.
prepareScalarDomain :: Scope -> TypeName -> Either PreparationError ScalarDomain
prepareScalarDomain scope name = do
  -- Resolve the head first, rejecting alias cycles before collecting predicates.
  valueType <- scalarType scope (NamedType name)
  (rules,program) <- compile (collect scope (NamedType name))
  pure (ScalarDomain valueType (smallArrayFromList rules) program)
  where
    collect owner (NamedType label) = do
      target <- lift (either (Left . ScopeFailure) Right (lookupType label owner))
      case scopedValue target of
        SourceType declared underlying predicates -> do
          inherited <- collect (definingScope target) underlying
          own <- traverse (prepareRule (definingScope target) declared) (toList predicates)
          pure (inherited ++ own)
        _ -> lift (Left (UnsupportedType (NamedType label)))
    collect _ _ = pure []
    prepareRule ownerScope owner (DomainRule position label predicate) = do
      body <- expression ownerScope (Map.singleton (TypeName "SELF") (Slot 0)) predicate
      pure (ScalarRule owner label position body)

checkScalarDomain :: ScalarDomain -> ScalarValue -> Either EvaluationError (SmallArray RuleResult)
checkScalarDomain (ScalarDomain valueType rules program) value = handleSTE id $ do
  unless (accepts valueType value) (throwSTE (InvalidArgument 0))
  cells <- newSmallArray 1 value
  constants <- newMutVar IntMap.empty
  let frame = Frame Nothing (smallArrayFromList [valueType]) cells Nothing constants
  let check (ScalarRule owner label position predicate) = do
        result <- evaluateIn program frame predicate
        outcome <- either throwSTE pure (logicalOperand position result)
        pure (RuleResult owner label position outcome)
  traverse check rules

-- A retained rule can be prepared once and applied directly to a heap scalar.
-- SELF is a read-only root slot, not a serialized parameter or an invented value.
data ScalarPredicate = ScalarPredicate !E.SourceSpan !Expression !Program

prepareScalarPredicate :: Scope -> DomainRule -> Either PreparationError ScalarPredicate
prepareScalarPredicate scope (DomainRule position _ predicate) = do
  (body,program) <- compile (expression scope (Map.singleton (TypeName "SELF") (Slot 0)) predicate)
  pure (ScalarPredicate position body program)

checkScalarPredicate :: ScalarPredicate -> ScalarValue -> Either EvaluationError Logical
checkScalarPredicate (ScalarPredicate position body program) value = handleSTE id $ do
  cells <- newSmallArray 1 value
  constants <- newMutVar IntMap.empty
  -- There is no writable variable binding for SELF in the preparation map.
  let frame = Frame Nothing mempty cells Nothing constants
  result <- evaluateIn program frame body
  either throwSTE pure (logicalOperand position result)

-- External field keys are explicit identities supplied by elaboration. Allocate
-- their read slots once; runtime access is through the caller's loaded record.
data BoundExpression key = BoundExpression !(SmallArray key) !Expression !Program
data BoundPredicate key = BoundPredicate !E.SourceSpan !(BoundExpression key)

predicateBindings :: BoundPredicate key -> SmallArray key
predicateBindings (BoundPredicate _ expression') = expressionBindings expression'

expressionBindings :: BoundExpression key -> SmallArray key
expressionBindings (BoundExpression keys _ _) = keys

prepareBoundPredicate :: Ord key => Scope
  -> (E.Expression -> Either PreparationError (Maybe key))
  -> DomainRule -> Either PreparationError (BoundPredicate key)
prepareBoundPredicate scope bind (DomainRule position _ predicate) =
  BoundPredicate position <$> prepareBoundExpression scope bind predicate

prepareBoundExpression :: Ord key => Scope
  -> (E.Expression -> Either PreparationError (Maybe key))
  -> E.Expression -> Either PreparationError (BoundExpression key)
prepareBoundExpression scope bind predicate = do
  keys <- collect predicate
  let ordered = Set.toAscList keys
      slots = Map.fromList (zip ordered (map Slot [0..]))
      external expression' = case bind expression' of
        Right (Just key) -> Map.lookup key slots
        _ -> Nothing -- collect already checked this exact source tree.
  (body,program) <- compile (expressionWith external scope Map.empty predicate)
  pure (BoundExpression (smallArrayFromList ordered) body program)
  where
    collect expression'@(E.Expression _ layer) = do
      bound <- bind expression'
      case bound of
        Just key -> pure (Set.singleton key)
        Nothing -> Set.unions <$> traverse collect (toList layer)

checkBoundPredicate :: BoundPredicate key -> (key -> Either EvaluationError ScalarValue)
                    -> Either EvaluationError Logical
checkBoundPredicate (BoundPredicate position expression') access =
  executeBoundExpression expression' access >>= logicalOperand position

executeBoundExpression :: BoundExpression key -> (key -> Either EvaluationError ScalarValue)
                       -> Either EvaluationError ScalarValue
executeBoundExpression (BoundExpression keys body program) access = do
  values <- traverse access keys
  handleSTE id $ do
    cells <- newSmallArray (sizeofSmallArray values) IndeterminateValue
    let install index
          | index == sizeofSmallArray values = pure ()
          | otherwise = writeSmallArray cells index (indexSmallArray values index) >> install (index+1)
    install 0
    constants <- newMutVar IntMap.empty
    let frame = Frame Nothing mempty cells Nothing constants
    evaluateIn program frame body

newtype Slot = Slot Int deriving (Eq, Ord)

-- Runtime parent links are lexical. Their cells are shared by nested calls,
-- while recursive invocations still allocate distinct frames.
data Frame s = Frame !(Maybe FunctionId) !(SmallArray ScalarType)
  !(SmallMutableArray s ScalarValue) !(Maybe (Frame s)) !(MutVar s (IntMap.IntMap ConstantCell))
data ConstantCell = Initializing | Initialized !ScalarValue
data Expression = Expression !E.SourceSpan !Operation
data Operation = Literal !ScalarValue | ReadSlot !Slot
  | ReadOuter !FunctionId !Slot
  | ReadConstant !FunctionId
  | Call !FunctionId !(SmallArray Expression)
  | Builtin !ScalarBuiltin !Expression
  | Unary !E.UnaryOperator !Expression
  | Binary !BinaryOperator !Expression !Expression
  | Interval !E.IntervalOperator !E.IntervalOperator !Expression !Expression !Expression
data BinaryOperator = Arithmetic !Arithmetic | Logic !LogicalOperator | Comparison !Relation
  | IdentityComparison !Bool -- True for :=:, False for :<>:.
data Arithmetic = Add | Subtract | Multiply | Divide | IntegerDivide | Modulo
data LogicalOperator = Conjunction | Disjunction | ExclusiveOr
data ScalarBuiltin = Exists | Absolute | Odd | Length | SizeOf
data Relation = Equal | NotEqual | Less | LessEqual | Greater | GreaterEqual
data Instruction = Yield !Expression
  | Store !Slot !Expression
  | StoreOuter !FunctionId !Slot !Expression
  | Choose !Expression !(SmallArray Instruction) !(SmallArray Instruction)
  | Select !Expression !(SmallArray Alternative) !(Maybe Instruction)
  | Repeat !(Maybe Increment) !(Maybe Expression) !(Maybe Expression) !(SmallArray Instruction)
  | Skip | Escape
  | Sequence !(SmallArray Instruction)

data Increment = Increment !Slot !Expression !Expression !(Maybe Expression)
data Transfer = Continue | Returned !ScalarValue | Skipped | Escaped

data Alternative = Alternative !(SmallArray Expression) !Instruction

data Initialization = Initialization !TypeName !Slot !Expression

data PreparationError = ScopeFailure !ScopeError | ExpectedFunction !TypeName
  | UnsupportedType !(TypeExpr TypeName)
  | UnsupportedConstruct !E.SourceSpan !String
  | UnresolvedValue !E.SourceSpan !TypeName
  | UnsupportedCapture !E.SourceSpan !TypeName
  | CyclicInitialization ![TypeName]
  | CyclicConstant !TypeName
  | AmbiguousEnumeration !E.SourceSpan !TypeName
  deriving (Eq, Show)
data EvaluationError = WrongArity !Int !Int | InvalidArgument !Int
  | InvalidResult | InvalidOperands !E.SourceSpan
  | UndefinedArithmetic !E.SourceSpan | MissingReturn
  | InvalidAssignment !E.SourceSpan
  | MissingLexicalFrame
  | CyclicConstantEvaluation !E.SourceSpan
  deriving (Eq, Show)

prepareScalarFunction :: Scope -> TypeName -> Either PreparationError ScalarFunction
prepareScalarFunction scope name = do
  (entry,program) <- compile (prepareCall scope name)
  pure (ScalarFunction entry program)

-- Reserve the index before visiting the body. Recursive edges refer to that
-- reservation; a successful compilation fills every reserved index exactly once.
prepareCall :: Scope -> TypeName -> Compile FunctionId
prepareCall scope name = case (lookupValue name scope,bindingAddress name scope) of
  (Just target,Just address)
    | DeclarationBinding (SourceRoutine routine) <- scopedValue target,
      Function _ <- routineKind routine -> do
        Compilation known bodies locations <- get
        case Map.lookup address known of
          Just index -> pure index
          Nothing -> do
            let index = Map.size known
                identifier = FunctionId index
            put (Compilation (Map.insert address identifier known) bodies locations)
            body <- prepareBody identifier (Map.lookup (scopeAddress (definingScope target)) known) (definingScope target) routine
            modify' (\(Compilation names compiled cells) -> Compilation names (IntMap.insert index body compiled) cells)
            pure identifier
  _ -> lift (Left (ExpectedFunction name))

prepareBody :: FunctionId -> Maybe FunctionId -> Scope -> Routine SourceDeclaration -> Compile FunctionBody
prepareBody identifier parent owner routine = case routineKind routine of
  Function resultType -> do
    inner <- lift (either (Left . ScopeFailure) Right (routineScope owner routine))
    let body = routineAlgorithm routine
        parameters = [(label,valueType) | Parameter _ names valueType <- toList (routineParameters routine),
                                        label <- toList names]
        locals = [(label,valueType,initializer) | Local names valueType initializer <- toList (algorithmLocals body),
                                                label <- toList names]
        bindings = parameters ++ [(label,valueType) | (label,valueType,_) <- locals]
        slots = Map.fromList [(label,Slot index) | (index,(label,_)) <- zip [0..] bindings]
        locations = Map.fromList [(address,(identifier,slot)) | (label,slot) <- Map.toList slots,
                                  Just address <- [bindingAddress label inner]]
    modify' (\(Compilation names bodies cells) -> Compilation names bodies (Map.union locations cells))
    mapM_ (prepareConstant inner) (algorithmConstants body)
    types <- lift (traverse (scalarType inner . snd) bindings)
    result <- lift (scalarType inner resultType)
    initializers <- traverse (initialize inner slots) [(index,label,value) |
      (index,(label,_,Just value)) <- zip [length parameters..] locals]
    (instructions,extent) <- runStateT
      (traverse (statement inner slots Set.empty False) (algorithmStatements body)) (length bindings)
    let frameTypes = types ++ replicate (extent - length bindings) IntegerScalar
    pure (FunctionBody parent (length parameters) (smallArrayFromList frameTypes) result (smallArrayFromList initializers) instructions)
  _ -> lift (Left (ExpectedFunction (routineName routine)))
  where
    initialize inner slots (index,label,value) = do
      prepared <- expression inner slots value
      pure (Initialization label (Slot index) prepared)

-- Dependencies are prepared slot identities, not source spellings. Parameters
-- and uninitialized locals have no initializer node and are already available.
type Reads = Set.Set (FunctionId,Slot)

expressionReads :: Map.Map FunctionId Reads -> FunctionId -> Expression -> Reads
expressionReads calls owner (Expression _ operation) = case operation of
  Literal _ -> Set.empty
  ReadSlot slot -> Set.singleton (owner,slot)
  ReadOuter target slot -> Set.singleton (target,slot)
  ReadConstant target -> Map.findWithDefault Set.empty target calls
  Call target arguments -> Map.findWithDefault Set.empty target calls `Set.union` many arguments
  Builtin _ argument -> readExpr argument
  Unary _ value -> readExpr value
  Binary _ left right -> readExpr left `Set.union` readExpr right
  Interval _ _ lower item upper -> Set.unions [readExpr lower,readExpr item,readExpr upper]
  where
    readExpr = expressionReads calls owner
    many = Set.unions . map readExpr . toList

-- A callee's own cells belong to its fresh invocation, not its caller. Only
-- free reads propagate through calls. The finite-set fixed point handles mutual
-- recursion without recursively expanding bodies or tying runtime knots.
orderInitializers :: IntMap.IntMap FunctionBody -> Either PreparationError (IntMap.IntMap FunctionBody)
orderInitializers bodies = IntMap.traverseWithKey order bodies
  where
    freeReads = settle Map.empty
    settle previous =
      let next = Map.fromList [(FunctionId index, Set.filter ((/= FunctionId index) . fst)
                   (bodyReads previous (FunctionId index) body)) | (index,body) <- IntMap.toList bodies]
      in if next == previous then next else settle next
    bodyReads calls owner (FunctionBody _ _ _ _ initializers instructions) =
      Set.unions (map (\(Initialization _ _ value) -> expressionReads calls owner value) (toList initializers)
                  ++ map (instructionReads calls owner) (toList instructions))
    order index (FunctionBody parent arity types result initializers instructions) = do
      let node initial@(Initialization _ slot value) = (initial,slot,
            [dependency | (target,dependency) <- Set.toList (expressionReads freeReads (FunctionId index) value),
                          target == FunctionId index])
      ordered <- traverse acyclic (stronglyConnComp (map node (toList initializers)))
      pure (FunctionBody parent arity types result (smallArrayFromList ordered) instructions)
    acyclic (AcyclicSCC initial) = Right initial
    acyclic (CyclicSCC values) = Left (CyclicInitialization [name | Initialization name _ _ <- values])

instructionReads :: Map.Map FunctionId Reads -> FunctionId -> Instruction -> Reads
instructionReads calls owner instruction = case instruction of
  Yield value -> expr value
  Store _ value -> expr value
  StoreOuter _ _ value -> expr value
  Choose predicate yes no -> Set.unions [expr predicate,block yes,block no]
  Select selector alternatives fallback -> Set.unions
    (expr selector : maybe [] (pure . nested) fallback ++
     [Set.unions (nested body : map expr (toList labels)) | Alternative labels body <- toList alternatives])
  Repeat increment before after body -> Set.unions
    (block body : map expr (toList before ++ toList after) ++ case increment of
       Nothing -> []
       Just (Increment _ lower upper step) -> map expr (lower:upper:toList step))
  Sequence body -> block body
  Skip -> Set.empty
  Escape -> Set.empty
  where
    expr = expressionReads calls owner
    nested = instructionReads calls owner
    block = Set.unions . map nested . toList

scalarType :: Scope -> TypeExpr TypeName -> Either PreparationError ScalarType
scalarType scope input = do
  resolved <- either (Left . ScopeFailure) Right (resolveTypeHead scope input)
  case scopedValue resolved of
    IntegerType -> Right IntegerScalar
    RealType _ -> Right RealScalar
    NumberType -> Right NumberScalar
    BooleanType -> Right BooleanScalar
    LogicalType -> Right LogicalScalar
    StringType _ -> Right TextScalar
    EnumerationType items -> do
      address <- enumerationAddress scope input
      Right (EnumerationScalar address (sizeofSmallArray items))
    other -> Left (UnsupportedType other)

-- Enum identity is its declaring binding, not its member spellings or an alias.
-- resolveTypeHead above has already rejected alias cycles.
enumerationAddress :: Scope -> TypeExpr TypeName -> Either PreparationError BindingAddress
enumerationAddress scope (NamedType name) = do
  target <- either (Left . ScopeFailure) Right (lookupType name scope)
  case scopedValue target of
    SourceType label (EnumerationType _) _ -> maybe
      (Left (ScopeFailure (UnknownName label))) Right (bindingAddress label (definingScope target))
    SourceType _ body _ -> enumerationAddress (definingScope target) body
    _ -> Left (UnsupportedType (NamedType name))
enumerationAddress _ other = Left (UnsupportedType other)

resolveEnumeration :: Scope -> TypeName -> TypeName -> Either PreparationError ScalarValue
resolveEnumeration scope owner member = do
  address <- enumerationAddress scope (NamedType owner)
  target <- either (Left . ScopeFailure) Right (resolveTypeHead scope (NamedType owner))
  case scopedValue target of
    EnumerationType members -> case [ordinal | (ordinal,label) <- zip [0..] (toList members),label == member] of
      [ordinal] -> Right (EnumerationValue address ordinal)
      _ -> Left (ScopeFailure (UnknownName member))
    other -> Left (UnsupportedType other)

statement :: Scope -> Map.Map TypeName Slot -> Set.Set TypeName -> Bool -> S.Statement
          -> StateT Int Compile Instruction
statement scope slots counters inLoop (S.Statement position node) = case node of
  S.Assign (S.Place name qualifiers) value | sizeofSmallArray qualifiers == 0 ->
    if Set.member name counters then unsupported "assignment to loop counter"
    else case Map.lookup name slots of
      Nothing -> do
        (owner,slot) <- lift (outerVariable scope position name)
        StoreOuter owner slot <$> expr value
      Just slot -> Store slot <$> expr value
  S.Return (Just value) -> Yield <$> expr value
  S.If condition yes no -> Choose <$> expr condition <*> traverse nested yes <*> traverse nested no
  S.Case selector alternatives fallback -> Select <$> expr selector
    <*> traverse (\(S.CaseArm labels body) -> Alternative <$> traverse expr labels <*> nested body) alternatives
    <*> traverse nested fallback
  S.Repeat (S.RepeatControl increment before after) body -> do
    (prepared,inner,readOnly) <- case increment of
      Nothing -> pure (Nothing,slots,counters)
      Just (S.Increment name lower upper step) -> do
        index <- get
        put (index+1)
        let slot = Slot index
            inner = Map.insert name slot slots
            bound = lift . expression scope inner
        -- 10.3.10: the counter's scope includes the control expressions.
        control <- Increment slot <$> bound lower <*> bound upper <*> traverse bound step
        pure (Just control,inner,Set.insert name counters)
    Repeat prepared <$> traverse (lift . expression scope inner) before
      <*> traverse (lift . expression scope inner) after
      <*> traverse (statement scope inner readOnly True) body
  S.Skip | inLoop -> pure Skip
  S.Escape | inLoop -> pure Escape
  S.Compound body -> Sequence <$> traverse nested body
  S.Null -> pure (Sequence (smallArrayFromList []))
  _ -> unsupported "unsupported statement or loop transfer outside REPEAT"
  where
    expr = lift . expression scope slots
    nested = statement scope slots counters inLoop
    unsupported = lift . lift . Left . UnsupportedConstruct position

expression :: Scope -> Map.Map TypeName Slot -> E.Expression -> Compile Expression
expression = expressionWith (const Nothing)

expressionWith :: (E.Expression -> Maybe Slot) -> Scope -> Map.Map TypeName Slot -> E.Expression -> Compile Expression
expressionWith external scope slots source@(E.Expression position node)
  | Just slot <- external source = pure (Expression position (ReadSlot slot))
  | otherwise = Expression position <$> case node of
    E.Literal E.IntegerLiteral text -> case B.readInteger text of
      Just (value,rest) | B.null rest -> pure (Literal (IntegerValue value))
      _ -> unsupported "integer literal"
    E.Literal E.RealLiteral text -> case realLiteral text of
      Just value -> pure (Literal (RealValue value))
      Nothing -> unsupported "REAL literal"
    E.Literal E.StringLiteral text
      | B.length text >= 2 -> pure (Literal (TextValue
          (Text.replace "''" "'" (Text.decodeLatin1 (B.init (B.tail text))))))
    E.Constant E.TrueValue -> logical TrueValue
    E.Constant E.FalseValue -> logical FalseValue
    E.Constant E.UnknownValue -> logical UnknownValue
    E.Constant E.Indeterminate -> pure (Literal IndeterminateValue)
    E.Constant E.Self -> maybe (lift (Left (UnresolvedValue position (TypeName "SELF"))))
      (pure . ReadSlot) (Map.lookup (TypeName "SELF") slots)
    E.Reference name -> case Map.lookup name slots of
      Just slot -> pure (ReadSlot slot)
      Nothing -> case lookupValue name scope of
        Just target | ConstantBinding declaration <- scopedValue target ->
          ReadConstant <$> prepareConstant (definingScope target) declaration
        Just target | EnumerationBinding _ <- scopedValue target -> case toList (enumerationCandidates name scope) of
          [member] -> enumLiteral member
          [] -> uncurry ReadOuter <$> outerVariable scope position name
          _ -> lift (Left (AmbiguousEnumeration position name))
        _ -> uncurry ReadOuter <$> outerVariable scope position name
    E.Call name arguments
      | Just builtin <- scalarBuiltin name ->
          if sizeofSmallArray arguments == 1
            then Builtin builtin <$> expressionWith external scope slots (indexSmallArray arguments 0)
            else unsupported "scalar built-in requires exactly one argument"
      | Map.member name slots -> lift (Left (ExpectedFunction name))
      | otherwise -> Call <$> prepareCall scope name <*> traverse (expressionWith external scope slots) arguments
    E.Parenthesized value -> do
      Expression _ operation <- expressionWith external scope slots value
      pure operation
    E.Unary operator value -> Unary operator <$> expressionWith external scope slots value
    E.Binary operator left right -> do
      prepared <- maybe (unsupported "binary operator") pure (binaryOperator operator)
      Binary prepared <$> expressionWith external scope slots left <*> expressionWith external scope slots right
    E.Interval lower lowerOp item upperOp upper -> Interval lowerOp upperOp
      <$> expressionWith external scope slots lower <*> expressionWith external scope slots item <*> expressionWith external scope slots upper
    _ -> unsupported "expression outside the supported scalar fragment"
  where
    logical = pure . Literal . LogicalValue
    enumLiteral member = case enumerationType (scopedValue member) of
      SourceType label _ _ -> do
        address <- lift (enumerationAddress (definingScope member) (NamedType label))
        pure (Literal (EnumerationValue address (enumerationOrdinal (scopedValue member))))
      _ -> unsupported "enumeration owner"
    unsupported :: String -> Compile a
    unsupported = lift . Left . UnsupportedConstruct position

-- Initializers reuse the expression engine and lexical scope. ReadConstant
-- retains their result in the owning activation, rather than invoking on every
-- reference. Initialization is on first demand; no eager-order claim is made.
prepareConstant :: Scope -> ConstantDeclaration -> Compile FunctionId
prepareConstant owner (ConstantDeclaration name valueType source) = do
  address <- maybe (lift (Left (UnresolvedValue (E.expressionSpan source) name))) pure
    (bindingAddress name owner)
  Compilation known bodies locations <- get
  case Map.lookup address known of
    Just identifier@(FunctionId index)
      | IntMap.member index bodies -> pure identifier
      | otherwise -> lift (Left (CyclicConstant name))
    Nothing -> do
      resultType <- lift (scalarType owner valueType)
      let index = Map.size known
          identifier = FunctionId index
          parent = Map.lookup (scopeAddress owner) known
      put (Compilation (Map.insert address identifier known) bodies locations)
      body <- expression owner Map.empty source
      modify' (\(Compilation names compiled cells) -> Compilation names
        (IntMap.insert index (FunctionBody parent 0 mempty resultType mempty
          (smallArrayFromList [Yield body])) compiled) cells)
      pure identifier

-- An independently supplied nested scope may refer to an enclosing routine
-- outside the prepared program. Do not misreport that as a missing name.
missingVariable :: Scope -> E.SourceSpan -> TypeName -> PreparationError
missingVariable scope position name = case scopedValue <$> lookupBinding name scope of
  Just (ParameterBinding _ _) -> UnsupportedCapture position name
  Just (LocalBinding _) -> UnsupportedCapture position name
  _ -> UnresolvedValue position name

outerVariable :: Scope -> E.SourceSpan -> TypeName -> Compile (FunctionId,Slot)
outerVariable scope position name = do
  case scopedValue <$> lookupValue name scope of
    Just (EnumerationBinding _) -> lift (Left (UnresolvedValue position name))
    _ -> pure ()
  Compilation _ _ locations <- get
  case bindingAddress name scope >>= (`Map.lookup` locations) of
    Just location -> pure location
    Nothing -> lift (Left (missingVariable scope position name))

binaryOperator :: E.BinaryOperator -> Maybe BinaryOperator
binaryOperator operator = case operator of
  E.Add -> Just (Arithmetic Add)
  E.Subtract -> Just (Arithmetic Subtract)
  E.Multiply -> Just (Arithmetic Multiply)
  E.Divide -> Just (Arithmetic Divide)
  E.IntegerDivide -> Just (Arithmetic IntegerDivide)
  E.Modulo -> Just (Arithmetic Modulo)
  E.And -> Just (Logic Conjunction)
  E.Or -> Just (Logic Disjunction)
  E.Xor -> Just (Logic ExclusiveOr)
  E.Equal -> Just (Comparison Equal)
  E.InstanceEqual -> Just (IdentityComparison True)
  E.NotEqual -> Just (Comparison NotEqual)
  E.InstanceNotEqual -> Just (IdentityComparison False)
  E.Less -> Just (Comparison Less)
  E.LessEqual -> Just (Comparison LessEqual)
  E.Greater -> Just (Comparison Greater)
  E.GreaterEqual -> Just (Comparison GreaterEqual)
  _ -> Nothing

-- Shared reduction algebra for concrete execution and normalization around
-- neutral values. Nothing means this is not a supported scalar redex.
reduceScalarLayer :: Eq identity => E.SourceSpan -> E.ExpressionLayer TypeName (Scalar identity)
                  -> Maybe (Either EvaluationError (Scalar identity))
reduceScalarLayer position node = case node of
  E.Literal E.IntegerLiteral text -> case B.readInteger text of
    Just (value,rest) | B.null rest -> Just (Right (IntegerValue value))
    _ -> Just (Left (InvalidOperands position))
  E.Literal E.RealLiteral text -> Just (maybe (Left (InvalidOperands position)) (Right . RealValue) (realLiteral text))
  E.Constant E.TrueValue -> known (LogicalValue TrueValue)
  E.Constant E.FalseValue -> known (LogicalValue FalseValue)
  E.Constant E.UnknownValue -> known (LogicalValue UnknownValue)
  E.Constant E.Indeterminate -> known IndeterminateValue
  E.Parenthesized value -> known value
  E.Unary operator value -> Just (unary position operator value)
  E.Binary operator left right -> (\op -> binary position op left right) <$> binaryOperator operator
  E.Interval lower lowerOp item upperOp upper -> Just (interval position lowerOp upperOp lower item upper)
  E.Call name arguments | sizeofSmallArray arguments == 1 ->
    (\op -> applyBuiltin position op (indexSmallArray arguments 0)) <$> scalarBuiltin name
  _ -> Nothing
  where known = Just . Right

-- Start a standalone invocation. Supplying a declaration scope does not supply
-- a live outer activation; unresolved runtime ownership is reported explicitly.
executeScalar :: ScalarFunction -> SmallArray ScalarValue -> Either EvaluationError ScalarValue
executeScalar (ScalarFunction entry program) arguments = handleSTE id $ do
  root <- emptyFrame
  invoke program (Just root) entry arguments

prepareScalarExpression :: Scope -> E.Expression -> Either PreparationError ScalarExpression
prepareScalarExpression scope source = do
  (body,program) <- compile (expression scope Map.empty source)
  pure (ScalarExpression body program)

executeScalarExpression :: ScalarExpression -> Either EvaluationError ScalarValue
executeScalarExpression (ScalarExpression body program) = handleSTE id $ do
  frame <- emptyFrame
  evaluateIn program frame body

emptyFrame :: STE EvaluationError s (Frame s)
emptyFrame = do
  cells <- newSmallArray 0 IndeterminateValue
  constants <- newMutVar IntMap.empty
  pure (Frame Nothing mempty cells Nothing constants)

invoke :: Program -> Maybe (Frame s) -> FunctionId -> SmallArray ScalarValue -> STE EvaluationError s ScalarValue
invoke program@(Program functions) caller identifier@(FunctionId functionIndex) arguments = do
  let FunctionBody parent required slotTypes resultType initializers body = indexSmallArray functions functionIndex
  let supplied = sizeofSmallArray arguments
  unless (required == supplied) (throwSTE (WrongArity required supplied))
  -- Each invocation owns its frame. No mutable storage escapes handleSTE.
  enclosing <- case parent of
    Just target -> Just <$> findFrame target caller
    Nothing -> pure (rootFrame <$> caller)
  cells <- newSmallArray (sizeofSmallArray slotTypes) IndeterminateValue
  constants <- newMutVar IntMap.empty
  let frame = Frame (Just identifier) slotTypes cells enclosing constants
  let install i | i == required = pure ()
                | accepts (indexSmallArray slotTypes i) (indexSmallArray arguments i) = do
                    writeSmallArray cells i (indexSmallArray arguments i)
                    install (i+1)
                | otherwise = throwSTE (InvalidArgument i)
      store destination (Slot index) expression' = do
        value <- evaluate expression'
        let Frame _ types targetCells _ _ = destination
        unless (accepts (indexSmallArray types index) value)
          (throwSTE (InvalidAssignment (positionOf expression')))
        value `seq` writeSmallArray targetCells index value
      block instructions = go 0
        where
          go i | i == sizeofSmallArray instructions = pure Continue
               | otherwise = do
                   result <- instruction (indexSmallArray instructions i)
                   case result of Continue -> go (i+1); _ -> pure result
      instruction (Yield value) = Returned <$> evaluate value
      instruction (Store slot value) = store frame slot value >> pure Continue
      instruction (StoreOuter owner slot value) = do
        destination <- findFrame owner enclosing
        store destination slot value
        pure Continue
      instruction Skip = pure Skipped
      instruction Escape = pure Escaped
      instruction (Sequence instructions) = block instructions
      instruction (Choose predicate yes no) = do
        value <- evaluate predicate
        truth <- either throwSTE pure (logicalOperand (positionOf predicate) value)
        block (if truth == TrueValue then yes else no)
      instruction (Select selector alternatives fallback) = do
        value <- evaluate selector
        let otherwiseBranch = maybe (pure Continue) instruction fallback
            choose i
              | i == sizeofSmallArray alternatives = otherwiseBranch
              | otherwise = case indexSmallArray alternatives i of
                  Alternative labels body' -> do
                    matched <- matches value labels 0
                    if matched then instruction body' else choose (i+1)
        -- Part 11 13.4 sends '?' directly to OTHERWISE. LOGICAL UNKNOWN
        -- remains a value and can match an UNKNOWN label by value equality.
        if value == IndeterminateValue then otherwiseBranch else choose 0
      instruction (Repeat increment before after loopBody) = do
        let iteration next = do
              allowed <- condition True before
              if not allowed then pure Continue else do
                transfer <- block loopBody
                case transfer of
                  Returned _ -> pure transfer
                  Escaped -> pure Continue
                  _ -> do
                    finished <- condition False after
                    if finished then pure Continue else next
            unbounded () = iteration (unbounded ())
            bounded index upper step current
              | (step > 0 && current > upper) || (step < 0 && current < upper) = pure Continue
              | otherwise = do
                  writeSmallArray cells index (IntegerValue current)
                  iteration (bounded index upper step (current+step))
        case increment of
          Nothing -> unbounded ()
          Just (Increment (Slot index) lower upper step) -> do
            -- Each entry creates a fresh logical counter, even when its frame
            -- slot is reused by an enclosing loop. Bounds cannot see stale data.
            writeSmallArray cells index IndeterminateValue
            start <- numeric lower
            end <- numeric upper
            stride <- maybe (pure (Just 1)) numeric step
            case (start,end,stride) of
              (Just a,Just b,Just d) | d /= 0 -> bounded index b d a
              _ -> pure Continue
      condition fallback Nothing = pure fallback
      condition _ (Just expression') = do
        value <- evaluate expression'
        truth <- either throwSTE pure (logicalOperand (positionOf expression') value)
        pure (truth == TrueValue)
      numeric expression' = do
        value <- evaluate expression'
        either throwSTE pure (integerOperand (positionOf expression') value)
      matches selector labels i
        | i == sizeofSmallArray labels = pure False
        | otherwise = do
            let label = indexSmallArray labels i
            value <- evaluate label
            equal <- either throwSTE pure (binary (positionOf label) (Comparison Equal) selector value)
            if equal == LogicalValue TrueValue then pure True else matches selector labels (i+1)
      evaluate = evaluateIn program frame
  install 0
  mapM_ (\(Initialization _ slot value) -> store frame slot value) initializers
  returned <- block body
  case returned of
    Returned value | accepts resultType value -> pure value
                   | otherwise -> throwSTE InvalidResult
    _ -> throwSTE MissingReturn

-- Shared by function bodies and domain predicates. All slots are private and
-- prepared within the frame's extent. Calls can mutate lexical ancestors.
evaluateIn :: Program -> Frame s -> Expression -> STE EvaluationError s ScalarValue
evaluateIn program@(Program functions) frame@(Frame _ _ cells parent _) (Expression position operation) = case operation of
  Literal value -> pure value
  ReadSlot (Slot index) -> readSmallArray cells index
  ReadOuter owner (Slot index) -> do
    Frame _ _ outer _ _ <- findFrame owner parent
    readSmallArray outer index
  ReadConstant identifier@(FunctionId index) -> do
    let FunctionBody owner _ _ _ _ _ = indexSmallArray functions index
    Frame _ _ _ _ constants <- maybe (pure (rootFrame frame))
      (\target -> findFrame target (Just frame)) owner
    known <- readMutVar constants
    case IntMap.lookup index known of
      Just (Initialized value) -> pure value
      Just Initializing -> throwSTE (CyclicConstantEvaluation position)
      Nothing -> do
        modifyMutVar' constants (IntMap.insert index Initializing)
        value <- invoke program (Just frame) identifier mempty
        modifyMutVar' constants (IntMap.insert index (Initialized value))
        pure value
  Call target arguments -> traverse (evaluateIn program frame) arguments >>= invoke program (Just frame) target
  Builtin builtin argument -> do
    value <- evaluateIn program frame argument
    either throwSTE pure (applyBuiltin position builtin value)
  Unary operator value -> do
    operand <- evaluateIn program frame value
    either throwSTE pure (unary position operator operand)
  Binary operator left right -> do
    a <- evaluateIn program frame left
    b <- evaluateIn program frame right
    either throwSTE pure (binary position operator a b)
  Interval lowerOp upperOp lower item upper -> do
    a <- evaluateIn program frame lower
    b <- evaluateIn program frame item
    c <- evaluateIn program frame upper
    either throwSTE pure (interval position lowerOp upperOp a b c)

findFrame :: FunctionId -> Maybe (Frame s) -> STE EvaluationError s (Frame s)
findFrame _ Nothing = throwSTE MissingLexicalFrame
findFrame target (Just frame@(Frame owner _ _ parent _))
  | owner == Just target = pure frame
  | otherwise = findFrame target parent

rootFrame :: Frame s -> Frame s
rootFrame frame@(Frame _ _ _ parent _) = maybe frame rootFrame parent

positionOf :: Expression -> E.SourceSpan
positionOf (Expression position _) = position

scalarBuiltin :: TypeName -> Maybe ScalarBuiltin
scalarBuiltin (TypeName "EXISTS") = Just Exists
scalarBuiltin (TypeName "ABS") = Just Absolute
scalarBuiltin (TypeName "ODD") = Just Odd
scalarBuiltin (TypeName "LENGTH") = Just Length
scalarBuiltin (TypeName "SIZEOF") = Just SizeOf
scalarBuiltin _ = Nothing

-- Part 11 sections 15, 15.1, 15.7 and 15.19: EXISTS observes
-- indeterminacy; the other built-ins propagate it, including ODD.
applyBuiltin :: E.SourceSpan -> ScalarBuiltin -> Scalar identity -> Either EvaluationError (Scalar identity)
applyBuiltin _ Exists IndeterminateValue = Right (LogicalValue FalseValue)
applyBuiltin _ Exists _ = Right (LogicalValue TrueValue)
applyBuiltin _ _ IndeterminateValue = Right IndeterminateValue
applyBuiltin _ Absolute (IntegerValue value) = Right (IntegerValue (abs value))
applyBuiltin _ Absolute (RealValue value) = Right (RealValue (abs value))
applyBuiltin position Absolute (Float64Value value) = finiteResult position (abs value)
applyBuiltin _ Odd (IntegerValue value) = Right (LogicalValue
  (if odd value then TrueValue else FalseValue))
applyBuiltin _ SizeOf (AggregateValue values) = Right (IntegerValue (toInteger (length values)))
applyBuiltin _ Length (TextValue value) = Right (IntegerValue (toInteger (Text.length value)))
applyBuiltin position _ _ = Left (InvalidOperands position)

accepts :: ScalarType -> ScalarValue -> Bool
accepts _ IndeterminateValue = True
accepts TextScalar (TextValue _) = True
accepts IntegerScalar (IntegerValue _) = True
accepts RealScalar (IntegerValue _) = True
accepts RealScalar (RealValue _) = True
accepts RealScalar (Float64Value value) = finite value
accepts NumberScalar (IntegerValue _) = True
accepts NumberScalar (RealValue _) = True
accepts NumberScalar (Float64Value value) = finite value
accepts LogicalScalar (LogicalValue _) = True
accepts BooleanScalar (LogicalValue value) = value /= UnknownValue
accepts (EnumerationScalar owner count) (EnumerationValue target ordinal) =
  owner == target && ordinal >= 0 && ordinal < count
accepts _ _ = False

logicalOperand :: E.SourceSpan -> Scalar identity -> Either EvaluationError Logical
logicalOperand _ (LogicalValue value) = Right value
logicalOperand _ IndeterminateValue = Right UnknownValue
logicalOperand position _ = Left (InvalidOperands position)

integerOperand :: E.SourceSpan -> Scalar identity -> Either EvaluationError (Maybe Integer)
integerOperand _ (IntegerValue value) = Right (Just value)
integerOperand _ IndeterminateValue = Right Nothing
integerOperand position _ = Left (InvalidOperands position)

-- Decimal schema literals enter as exact rationals, never through Double.
realLiteral :: B.ByteString -> Maybe Rational
realLiteral text = case readFloat (fraction (B.unpack text)) of
  [(value,"")] -> Just value
  _ -> Nothing
  where
    -- EXPRESS permits an empty fractional part, including before an exponent.
    fraction [] = []
    fraction ('.':rest) = '.' : case rest of
      [] -> "0"
      e:_ | e == 'E' || e == 'e' -> '0':rest
      _ -> rest
    fraction (c:rest) = c : fraction rest

numericOperand :: E.SourceSpan -> Scalar identity -> Either EvaluationError (Maybe Rational)
numericOperand _ (IntegerValue value) = Right (Just (fromInteger value))
numericOperand _ (RealValue value) = Right (Just value)
numericOperand position (Float64Value value)
  | finite value = Right (Just (toRational value))
  | otherwise = Left (UndefinedArithmetic position)
numericOperand _ IndeterminateValue = Right Nothing
numericOperand position _ = Left (InvalidOperands position)

negation :: Logical -> Logical
negation FalseValue = TrueValue
negation TrueValue = FalseValue
negation UnknownValue = UnknownValue

unary :: E.SourceSpan -> E.UnaryOperator -> Scalar identity -> Either EvaluationError (Scalar identity)
unary position E.Not value = LogicalValue . negation <$> logicalOperand position value
unary position operator value = case value of
  IndeterminateValue -> Right IndeterminateValue
  IntegerValue number -> Right (IntegerValue (sign number))
  RealValue number -> Right (RealValue (sign number))
  Float64Value number -> finiteResult position (sign number)
  _ -> Left (InvalidOperands position)
  where
    sign :: Num a => a -> a
    sign = if operator == E.Negative then negate else id

interval :: Eq identity => E.SourceSpan -> E.IntervalOperator -> E.IntervalOperator
         -> Scalar identity -> Scalar identity -> Scalar identity -> Either EvaluationError (Scalar identity)
interval position lowerOp upperOp lower item upper = do
  let relation E.OpenBound = Comparison Less
      relation E.ClosedBound = Comparison LessEqual
  left <- binary position (relation lowerOp) lower item
  right <- binary position (relation upperOp) item upper
  binary position (Logic Conjunction) left right

binary :: Eq identity => E.SourceSpan -> BinaryOperator -> Scalar identity -> Scalar identity -> Either EvaluationError (Scalar identity)
binary position operation left right = case operation of
  Logic operator -> do
      a <- logicalOperand position left
      b <- logicalOperand position right
      pure (LogicalValue (case operator of
        Conjunction -> min a b
        Disjunction -> max a b
        ExclusiveOr | a == UnknownValue || b == UnknownValue -> UnknownValue
          | a == b -> FalseValue
          | otherwise -> TrueValue))
  Arithmetic IntegerDivide -> integral IntegerDivide
  Arithmetic Modulo -> integral Modulo
  Arithmetic Add | TextValue a <- left, TextValue b <- right -> Right (TextValue (a <> b))
  Arithmetic Add | TextValue _ <- left, IndeterminateValue <- right -> Right IndeterminateValue
  Arithmetic Add | IndeterminateValue <- left, TextValue _ <- right -> Right IndeterminateValue
  Arithmetic operator | isFloat64 left || isFloat64 right -> do
    a <- floatOperand position left
    b <- floatOperand position right
    case (a,b) of
      (Just x,Just y) -> realArithmetic operator x y >>= finiteResult position
      _ -> Right IndeterminateValue
  Arithmetic operator -> case (left,right) of
    (IntegerValue x,IntegerValue y) -> case operator of
      Divide -> RealValue <$> realArithmetic Divide (fromInteger x) (fromInteger y)
      _ -> IntegerValue <$> integerArithmetic operator x y
    _ -> do
      a <- numericOperand position left
      b <- numericOperand position right
      case (a,b) of
        (Just x,Just y) -> RealValue <$> realArithmetic operator x y
        _ -> Right IndeterminateValue
  IdentityComparison equal -> case (reference left,reference right) of
    (IndeterminateValue,_) -> Right (LogicalValue UnknownValue)
    (_,IndeterminateValue) -> Right (LogicalValue UnknownValue)
    (ReferenceValue a,ReferenceValue b) ->
      Right (LogicalValue (if (a == b) == equal then TrueValue else FalseValue))
    _ -> Left (InvalidOperands position)
  Comparison _ | left == IndeterminateValue || right == IndeterminateValue -> Right (LogicalValue UnknownValue)
  Comparison operator -> do
      ordering <- case compareValues left right of
        Right order -> Right order
        Left NonFiniteComparison -> Left (UndefinedArithmetic position)
        Left IncomparableValues -> Left (InvalidOperands position)
      let holds = case operator of
            Equal -> ordering == EQ
            NotEqual -> ordering /= EQ
            Less -> ordering == LT
            LessEqual -> ordering /= GT
            Greater -> ordering == GT
            GreaterEqual -> ordering /= LT
      pure (LogicalValue (if holds then TrueValue else FalseValue))
  where
    reference (SelectedValue _ value) = reference value
    reference value = value
    integral operator = do
      a <- integerOperand position left
      b <- integerOperand position right
      case (a,b) of
        (Just x,Just y) -> IntegerValue <$> integerArithmetic operator x y
        _ -> Right IndeterminateValue
    realArithmetic :: (Eq a, Fractional a) => Arithmetic -> a -> a -> Either EvaluationError a
    realArithmetic operator x y = case operator of
      Add -> Right (x+y)
      Subtract -> Right (x-y)
      Multiply -> Right (x*y)
      Divide -> nonzero y (x/y)
      _ -> Left (InvalidOperands position)
    integerArithmetic operator x y = case operator of
      Add -> Right (x+y)
      Subtract -> Right (x-y)
      Multiply -> Right (x*y)
      Modulo -> nonzero y (signum y * (x `mod` abs y))
      IntegerDivide -> nonzero y (signum y * (x `div` abs y))
      Divide -> Left (InvalidOperands position)
    -- 12.1: |MOD| < |divisor|, MOD has divisor's sign, and
    -- (x DIV y)*y + sign(y)*(x MOD y) = x.
    nonzero :: (Eq a, Num a) => a -> b -> Either EvaluationError b
    nonzero 0 _ = Left (UndefinedArithmetic position)
    nonzero _ result = Right result

-- Conversion is local to mixed floating-point arithmetic, not field access.
floatOperand :: E.SourceSpan -> Scalar identity -> Either EvaluationError (Maybe Double)
floatOperand _ IndeterminateValue = Right Nothing
floatOperand position value = case value of
  IntegerValue number -> checked (fromInteger number)
  RealValue number -> checked (fromRational number)
  Float64Value number -> checked number
  _ -> Left (InvalidOperands position)
  where
    checked number | finite number = Right (Just number)
                   | otherwise = Left (UndefinedArithmetic position)

isFloat64 :: Scalar identity -> Bool
isFloat64 (Float64Value _) = True
isFloat64 _ = False

finite :: Double -> Bool
finite value = not (isNaN value || isInfinite value)

finiteResult :: E.SourceSpan -> Double -> Either EvaluationError (Scalar identity)
finiteResult position value
  | finite value = Right (Float64Value value)
  | otherwise = Left (UndefinedArithmetic position)

data ComparisonError = IncomparableValues | NonFiniteComparison deriving (Eq,Show)

-- Shared EXPRESS comparison, distinct from structural Eq/Ord used by NbE keys.
compareValues :: Eq identity => Scalar identity -> Scalar identity -> Either ComparisonError Ordering
compareValues left right
  | nonfinite left || nonfinite right = Left NonFiniteComparison
  | Just a <- numericRational left, Just b <- numericRational right = Right (compare a b)
  | otherwise = case (left,right) of
      (TextValue a,TextValue b) -> Right (compare a b)
      (LogicalValue a,LogicalValue b) -> Right (compare a b)
      (EnumerationValue owner a,EnumerationValue target b) | owner == target -> Right (compare a b)
      _ -> Left IncomparableValues
  where
    nonfinite (Float64Value value) = not (finite value)
    nonfinite _ = False
numericRational :: Scalar identity -> Maybe Rational
numericRational (IntegerValue value) = Just (fromInteger value)
numericRational (RealValue value) = Just value
numericRational (Float64Value value) | finite value = Just (toRational value)
numericRational _ = Nothing

-- Keys only for the supported primitive value-equality fragment. In particular,
-- reference IDs are not silently substituted for entity value equality.
valueEqualityKey :: Scalar identity -> Maybe (Scalar identity)
valueEqualityKey value
  | Just number <- numericRational value = Just (RealValue number)
  | otherwise = case value of
      TextValue _ -> Just value
      LogicalValue _ -> Just value
      EnumerationValue _ _ -> Just value
      _ -> Nothing
