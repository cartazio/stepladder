{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Executable integer/LOGICAL fragment of EXPRESS. Preparation resolves variable
-- names to slots, orders acyclic local initializers, and rejects unsupported
-- constructs throughout the body. Execution owns a private STE frame. This is
-- not full type elaboration, domain-rule validation, or a CAD storage format.
-- Semantics: Part 11:2004 9.5.3-4, 12.1, 12.2, 12.4, 13.3-7, 13.9-11, checked against
-- its identical GOST R ISO 10303-11-2009 adoption (allgosts.ru).
module Stepladder.Express.Evaluate
  ( Logical(..), ScalarValue(..), ScalarFunction
  , PreparationError(..), EvaluationError(..)
  , prepareScalarFunction, executeScalar
  , ScalarDomain, RuleResult(..), prepareScalarDomain, checkScalarDomain
  ) where

import Control.Monad (unless)
import Control.Monad.STE (STE, handleSTE, throwSTE)
import Control.Monad.Trans.Class (lift)
import Control.Monad.Trans.State.Strict (StateT, get, put, modify', runStateT)
import qualified Data.ByteString.Char8 as B
import Data.Foldable (toList)
import Data.Graph (SCC(..), stronglyConnComp)
import qualified Data.IntMap.Strict as IntMap
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Data.Primitive.SmallArray (SmallArray, SmallMutableArray, smallArrayFromList, sizeofSmallArray, indexSmallArray,
  newSmallArray, readSmallArray, writeSmallArray)
import qualified Stepladder.Express.Expression as E
import Stepladder.Express.Routine
import Stepladder.Express.Scope
import Stepladder.Express.Source
import qualified Stepladder.Express.Statement as S
import Stepladder.Express.Type

-- UNKNOWN is a LOGICAL value. Indeterminate '?' is distinct, including under
-- equality: UNKNOWN = UNKNOWN is TRUE, whereas ? = ? is UNKNOWN.
data Logical = FalseValue | UnknownValue | TrueValue deriving (Eq, Ord, Show)
data ScalarValue = IntegerValue !Integer | LogicalValue !Logical | IndeterminateValue
  deriving (Eq, Show)
data ScalarType = IntegerScalar | BooleanScalar | LogicalScalar deriving (Eq, Show)

data ScalarFunction = ScalarFunction !FunctionId !Program
newtype FunctionId = FunctionId Int
newtype Program = Program (SmallArray FunctionBody)
data FunctionBody = FunctionBody !Int !(SmallArray ScalarType) !ScalarType
  !(SmallArray Initialization) !(SmallArray Instruction)

data Compilation = Compilation !(Map.Map BindingAddress FunctionId) !(IntMap.IntMap FunctionBody)
type Compile = StateT Compilation (Either PreparationError)

compile :: Compile a -> Either PreparationError (a,Program)
compile action = do
  (result,Compilation _ bodies) <- runStateT action (Compilation Map.empty IntMap.empty)
  pure (result,Program (smallArrayFromList (IntMap.elems bodies)))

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
  frame <- newSmallArray 1 value
  let check (ScalarRule owner label position predicate) = do
        result <- evaluateIn program frame predicate
        outcome <- either throwSTE pure (logicalOperand position result)
        pure (RuleResult owner label position outcome)
  traverse check rules

newtype Slot = Slot Int
data Expression = Expression !E.SourceSpan !Operation
data Operation = Literal !ScalarValue | ReadSlot !Slot
  | Call !FunctionId !(SmallArray Expression)
  | Unary !E.UnaryOperator !Expression
  | Binary !BinaryOperator !Expression !Expression
  | Interval !E.IntervalOperator !E.IntervalOperator !Expression !Expression !Expression
data BinaryOperator = Arithmetic !Arithmetic | Logic !LogicalOperator | Comparison !Relation
data Arithmetic = Add | Subtract | Multiply | IntegerDivide | Modulo
data LogicalOperator = Conjunction | Disjunction | ExclusiveOr
data Relation = Equal | NotEqual | Less | LessEqual | Greater | GreaterEqual
data Instruction = Yield !Expression
  | Store !Slot !Expression
  | Choose !Expression !(SmallArray Instruction) !(SmallArray Instruction)
  | Select !Expression !(SmallArray Alternative) !(Maybe Instruction)
  | Repeat !(Maybe Increment) !(Maybe Expression) !(Maybe Expression) !(SmallArray Instruction)
  | Skip | Escape
  | Sequence !(SmallArray Instruction)

data Increment = Increment !Slot !Expression !Expression !(Maybe Expression)
data Transfer = Continue | Returned !ScalarValue | Skipped | Escaped

data Alternative = Alternative !(SmallArray Expression) !Instruction

data Initialization = Initialization !Slot !Expression

data PreparationError = ScopeFailure !ScopeError | ExpectedFunction !TypeName
  | UnsupportedType !(TypeExpr TypeName)
  | UnsupportedConstruct !E.SourceSpan !String
  | UnresolvedValue !E.SourceSpan !TypeName
  | UnsupportedCapture !E.SourceSpan !TypeName
  | CyclicInitialization ![TypeName]
  deriving (Eq, Show)
data EvaluationError = WrongArity !Int !Int | InvalidArgument !Int
  | InvalidResult | InvalidOperands !E.SourceSpan
  | UndefinedArithmetic !E.SourceSpan | MissingReturn
  | InvalidAssignment !E.SourceSpan
  deriving (Eq, Show)

prepareScalarFunction :: Scope -> TypeName -> Either PreparationError ScalarFunction
prepareScalarFunction scope name = do
  (entry,program) <- compile (prepareCall scope name)
  pure (ScalarFunction entry program)

-- Reserve the index before visiting the body. Recursive edges refer to that
-- reservation; a successful compilation fills every reserved index exactly once.
prepareCall :: Scope -> TypeName -> Compile FunctionId
prepareCall scope name = case (lookupBinding name scope,bindingAddress name scope) of
  (Just target,Just address)
    | DeclarationBinding (SourceRoutine routine) <- scopedValue target,
      Function _ <- routineKind routine -> do
        Compilation known bodies <- get
        case Map.lookup address known of
          Just index -> pure index
          Nothing -> do
            let index = Map.size known
                identifier = FunctionId index
            put (Compilation (Map.insert address identifier known) bodies)
            body <- prepareBody (definingScope target) routine
            modify' (\(Compilation names compiled) -> Compilation names (IntMap.insert index body compiled))
            pure identifier
  _ -> lift (Left (ExpectedFunction name))

prepareBody :: Scope -> Routine SourceDeclaration -> Compile FunctionBody
prepareBody owner routine = case routineKind routine of
  Function resultType -> do
    inner <- lift (either (Left . ScopeFailure) Right (routineScope owner routine))
    let body = routineAlgorithm routine
        parameters = [(label,valueType) | Parameter _ names valueType <- toList (routineParameters routine),
                                        label <- toList names]
        locals = [(label,valueType,initializer) | Local names valueType initializer <- toList (algorithmLocals body),
                                                label <- toList names]
        bindings = parameters ++ [(label,valueType) | (label,valueType,_) <- locals]
        slots = Map.fromList [(label,Slot index) | (index,(label,_)) <- zip [0..] bindings]
    unless (sizeofSmallArray (algorithmConstants body) == 0)
      (lift (Left (UnsupportedConstruct (routineSpan routine) "constants")))
    types <- lift (traverse (scalarType inner . snd) bindings)
    result <- lift (scalarType inner resultType)
    initializers <- traverse (initialize inner slots) [(index,label,value) |
      (index,(label,_,Just value)) <- zip [length parameters..] locals]
    ordered <- lift (traverse acyclic (stronglyConnComp initializers))
    (instructions,extent) <- runStateT
      (traverse (statement inner slots Set.empty False) (algorithmStatements body)) (length bindings)
    let frameTypes = types ++ replicate (extent - length bindings) IntegerScalar
    pure (FunctionBody (length parameters) (smallArrayFromList frameTypes) result (smallArrayFromList ordered) instructions)
  _ -> lift (Left (ExpectedFunction (routineName routine)))
  where
    initialize inner slots (index,label,value) = do
      prepared <- expression inner slots value
      pure ((label,Initialization (Slot index) prepared),index,slotReads prepared)
    acyclic (AcyclicSCC (_,value)) = Right value
    acyclic (CyclicSCC values) = Left (CyclicInitialization (map fst values))

-- Dependencies are prepared slot identities, not source spellings. Parameters
-- and uninitialized locals have no initializer node and are already available.
slotReads :: Expression -> [Int]
slotReads (Expression _ operation) = case operation of
  Literal _ -> []
  ReadSlot (Slot index) -> [index]
  Call _ arguments -> concatMap slotReads (toList arguments)
  Unary _ value -> slotReads value
  Binary _ left right -> slotReads left ++ slotReads right
  Interval _ _ lower item upper -> slotReads lower ++ slotReads item ++ slotReads upper

scalarType :: Scope -> TypeExpr TypeName -> Either PreparationError ScalarType
scalarType scope input = do
  resolved <- either (Left . ScopeFailure) Right (resolveTypeHead scope input)
  case scopedValue resolved of
    IntegerType -> Right IntegerScalar
    BooleanType -> Right BooleanScalar
    LogicalType -> Right LogicalScalar
    other -> Left (UnsupportedType other)

statement :: Scope -> Map.Map TypeName Slot -> Set.Set TypeName -> Bool -> S.Statement
          -> StateT Int Compile Instruction
statement scope slots counters inLoop (S.Statement position node) = case node of
  S.Assign (S.Place name qualifiers) value | sizeofSmallArray qualifiers == 0 ->
    if Set.member name counters then unsupported "assignment to loop counter"
    else case Map.lookup name slots of
      Nothing -> lift (lift (Left (missingVariable scope position name)))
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
expression scope slots (E.Expression position node) = Expression position <$> case node of
  E.Literal E.IntegerLiteral text -> case B.readInteger text of
    Just (value,rest) | B.null rest -> pure (Literal (IntegerValue value))
    _ -> unsupported "integer literal"
  E.Constant E.TrueValue -> logical TrueValue
  E.Constant E.FalseValue -> logical FalseValue
  E.Constant E.UnknownValue -> logical UnknownValue
  E.Constant E.Indeterminate -> pure (Literal IndeterminateValue)
  E.Constant E.Self -> maybe (lift (Left (UnresolvedValue position (TypeName "SELF"))))
    (pure . ReadSlot) (Map.lookup (TypeName "SELF") slots)
  E.Reference name -> maybe (lift (Left (missingVariable scope position name))) (pure . ReadSlot) (Map.lookup name slots)
  E.Call name arguments
    | Map.member name slots -> lift (Left (ExpectedFunction name))
    | otherwise -> Call <$> prepareCall scope name <*> traverse (expression scope slots) arguments
  E.Parenthesized value -> do
    Expression _ operation <- expression scope slots value
    pure operation
  E.Unary operator value -> Unary operator <$> expression scope slots value
  E.Binary operator left right -> do
    prepared <- maybe (unsupported "binary operator") pure (binaryOperator operator)
    Binary prepared <$> expression scope slots left <*> expression scope slots right
  E.Interval lower lowerOp item upperOp upper -> Interval lowerOp upperOp
    <$> expression scope slots lower <*> expression scope slots item <*> expression scope slots upper
  _ -> unsupported "expression outside the integer/LOGICAL fragment"
  where
    logical = pure . Literal . LogicalValue
    unsupported :: String -> Compile a
    unsupported = lift . Left . UnsupportedConstruct position

-- A lexical binding may exist even though this interpreter increment cannot
-- yet address its enclosing activation. Do not misreport that as a missing name.
missingVariable :: Scope -> E.SourceSpan -> TypeName -> PreparationError
missingVariable scope position name = case scopedValue <$> lookupBinding name scope of
  Just (ParameterBinding _ _) -> UnsupportedCapture position name
  Just (LocalBinding _) -> UnsupportedCapture position name
  _ -> UnresolvedValue position name

binaryOperator :: E.BinaryOperator -> Maybe BinaryOperator
binaryOperator operator = case operator of
  E.Add -> Just (Arithmetic Add)
  E.Subtract -> Just (Arithmetic Subtract)
  E.Multiply -> Just (Arithmetic Multiply)
  E.IntegerDivide -> Just (Arithmetic IntegerDivide)
  E.Modulo -> Just (Arithmetic Modulo)
  E.And -> Just (Logic Conjunction)
  E.Or -> Just (Logic Disjunction)
  E.Xor -> Just (Logic ExclusiveOr)
  E.Equal -> Just (Comparison Equal)
  E.InstanceEqual -> Just (Comparison Equal)
  E.NotEqual -> Just (Comparison NotEqual)
  E.InstanceNotEqual -> Just (Comparison NotEqual)
  E.Less -> Just (Comparison Less)
  E.LessEqual -> Just (Comparison LessEqual)
  E.Greater -> Just (Comparison Greater)
  E.GreaterEqual -> Just (Comparison GreaterEqual)
  _ -> Nothing

executeScalar :: ScalarFunction -> SmallArray ScalarValue -> Either EvaluationError ScalarValue
executeScalar (ScalarFunction entry program) arguments = handleSTE id (invoke program entry arguments)

invoke :: Program -> FunctionId -> SmallArray ScalarValue -> STE EvaluationError s ScalarValue
invoke program@(Program functions) (FunctionId functionIndex) arguments = do
  let FunctionBody required slotTypes resultType initializers body = indexSmallArray functions functionIndex
  let supplied = sizeofSmallArray arguments
  unless (required == supplied) (throwSTE (WrongArity required supplied))
  -- Each invocation owns its frame. No mutable storage escapes handleSTE.
  frame <- newSmallArray (sizeofSmallArray slotTypes) IndeterminateValue
  let install i | i == required = pure ()
                | accepts (indexSmallArray slotTypes i) (indexSmallArray arguments i) = do
                    writeSmallArray frame i (indexSmallArray arguments i)
                    install (i+1)
                | otherwise = throwSTE (InvalidArgument i)
      store (Slot index) expression' = do
        value <- evaluate expression'
        unless (accepts (indexSmallArray slotTypes index) value)
          (throwSTE (InvalidAssignment (positionOf expression')))
        value `seq` writeSmallArray frame index value
      block instructions = go 0
        where
          go i | i == sizeofSmallArray instructions = pure Continue
               | otherwise = do
                   result <- instruction (indexSmallArray instructions i)
                   case result of Continue -> go (i+1); _ -> pure result
      instruction (Yield value) = Returned <$> evaluate value
      instruction (Store slot value) = store slot value >> pure Continue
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
                  writeSmallArray frame index (IntegerValue current)
                  iteration (bounded index upper step (current+step))
        case increment of
          Nothing -> unbounded ()
          Just (Increment (Slot index) lower upper step) -> do
            -- Each entry creates a fresh logical counter, even when its frame
            -- slot is reused by an enclosing loop. Bounds cannot see stale data.
            writeSmallArray frame index IndeterminateValue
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
  mapM_ (\(Initialization slot value) -> store slot value) initializers
  returned <- block body
  case returned of
    Returned value | accepts resultType value -> pure value
                   | otherwise -> throwSTE InvalidResult
    _ -> throwSTE MissingReturn

-- Shared by function bodies and domain predicates. All slots are private and
-- prepared within the frame's extent; this evaluator never writes the frame.
evaluateIn :: Program -> SmallMutableArray s ScalarValue -> Expression -> STE EvaluationError s ScalarValue
evaluateIn program frame (Expression position operation) = case operation of
  Literal value -> pure value
  ReadSlot (Slot index) -> readSmallArray frame index
  Call target arguments -> traverse (evaluateIn program frame) arguments >>= invoke program target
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
    let relation E.OpenBound = Comparison Less
        relation E.ClosedBound = Comparison LessEqual
    left <- either throwSTE pure (binary position (relation lowerOp) a b)
    right <- either throwSTE pure (binary position (relation upperOp) b c)
    either throwSTE pure (binary position (Logic Conjunction) left right)

positionOf :: Expression -> E.SourceSpan
positionOf (Expression position _) = position

accepts :: ScalarType -> ScalarValue -> Bool
accepts _ IndeterminateValue = True
accepts IntegerScalar (IntegerValue _) = True
accepts LogicalScalar (LogicalValue _) = True
accepts BooleanScalar (LogicalValue value) = value /= UnknownValue
accepts _ _ = False

logicalOperand :: E.SourceSpan -> ScalarValue -> Either EvaluationError Logical
logicalOperand _ (LogicalValue value) = Right value
logicalOperand _ IndeterminateValue = Right UnknownValue
logicalOperand position _ = Left (InvalidOperands position)

integerOperand :: E.SourceSpan -> ScalarValue -> Either EvaluationError (Maybe Integer)
integerOperand _ (IntegerValue value) = Right (Just value)
integerOperand _ IndeterminateValue = Right Nothing
integerOperand position _ = Left (InvalidOperands position)

negation :: Logical -> Logical
negation FalseValue = TrueValue
negation TrueValue = FalseValue
negation UnknownValue = UnknownValue

unary :: E.SourceSpan -> E.UnaryOperator -> ScalarValue -> Either EvaluationError ScalarValue
unary position E.Not value = LogicalValue . negation <$> logicalOperand position value
unary position operator value = do
  number <- integerOperand position value
  pure (maybe IndeterminateValue (IntegerValue . if operator == E.Negative then negate else id) number)

binary :: E.SourceSpan -> BinaryOperator -> ScalarValue -> ScalarValue -> Either EvaluationError ScalarValue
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
  Arithmetic operator -> do
      a <- integerOperand position left
      b <- integerOperand position right
      case (a,b) of
        (Just x,Just y) -> IntegerValue <$> arithmetic operator x y
        _ -> Right IndeterminateValue
  Comparison _ | left == IndeterminateValue || right == IndeterminateValue -> Right (LogicalValue UnknownValue)
  Comparison operator -> do
      ordering <- case (left,right) of
        (IntegerValue a,IntegerValue b) -> Right (compare a b)
        (LogicalValue a,LogicalValue b) -> Right (compare a b)
        _ -> Left (InvalidOperands position)
      let holds = case operator of
            Equal -> ordering == EQ
            NotEqual -> ordering /= EQ
            Less -> ordering == LT
            LessEqual -> ordering /= GT
            Greater -> ordering == GT
            GreaterEqual -> ordering /= LT
      pure (LogicalValue (if holds then TrueValue else FalseValue))
  where
    arithmetic operator x y = case operator of
      Add -> Right (x+y)
      Subtract -> Right (x-y)
      Multiply -> Right (x*y)
      Modulo -> nonzero y (signum y * (x `mod` abs y))
      IntegerDivide -> nonzero y (signum y * (x `div` abs y))
    -- 12.1: |MOD| < |divisor|, MOD has divisor's sign, and
    -- (x DIV y)*y + sign(y)*(x MOD y) = x.
    nonzero 0 _ = Left (UndefinedArithmetic position)
    nonzero _ result = Right result
