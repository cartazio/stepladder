{-# LANGUAGE OverloadedStrings #-}
module EvaluationExamples (checkEvaluation) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString.Char8 as B
import Data.Foldable (toList)
import Data.Primitive.SmallArray (smallArrayFromList)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Source
import Stepladder.Express.Scope
import Stepladder.Express.Type
import Stepladder.Express.Evaluate
import qualified Stepladder.Express.Expression as E

checkEvaluation :: L.Tokens -> IO ()
checkEvaluation tape = do
  source <- either (fail . show) pure (parseSchemaSource tape)
  scope <- either (fail . show) pure (schemaScope source)
  forM_ [("YPR_INDEX(YAW)",1),("YPR_INDEX(PITCH)",2),("YPR_INDEX(ROLL)",3)] $ \(input,expected) -> do
    tokens' <- either (fail . show) pure (L.lexExpress input)
    (syntax,_) <- either (fail . show) pure (E.parseExpressionAt tokens' 0)
    body <- either (fail . show) pure (prepareScalarExpression scope syntax)
    unless (executeScalarExpression body == Right (IntegerValue expected))
      (fail "actual AP242 enum-valued ARRAY index function differs")
  forM_ [("0.",0),("1.",1),("1.E2",100),("1.e-2",1/100),("0.125",1/8)] $ \(input,value) ->
    expression input (RealValue value)
  expression "EXISTS(?)" (LogicalValue FalseValue)
  expression "EXISTS(UNKNOWN)" (LogicalValue TrueValue)
  expression "EXISTS(FALSE)" (LogicalValue TrueValue)
  expression "EXISTS(0)" (LogicalValue TrueValue)
  expression "ABS(-9223372036854775808)" (IntegerValue 9223372036854775808)
  expression "ABS(?)" IndeterminateValue
  expression "ODD(?)" IndeterminateValue
  enumShadow <- prepared "CONSTANT a:INTEGER:=7; END_CONSTANT; FUNCTION f:INTEGER; TYPE e=ENUMERATION OF(a,b); END_TYPE; FUNCTION pick(x:e):INTEGER; IF x=a THEN RETURN(1); END_IF; RETURN(2); END_FUNCTION; RETURN(pick(a)); END_FUNCTION;"
  unless (executeScalar enumShadow (smallArrayFromList []) == Right (IntegerValue 1))
    (fail "outer ordinary binding bypassed inner enumeration member")
  constantScope <- prepared "CONSTANT x : INTEGER := 3; y : INTEGER := x+1; END_CONSTANT; FUNCTION f(x : INTEGER) : INTEGER; RETURN(y); END_FUNCTION;"
  unless (executeScalar constantScope (smallArrayFromList [IntegerValue 99]) == Right (IntegerValue 4))
    (fail "constant initializer used caller scope")
  localConstant <- prepared "FUNCTION f : INTEGER; CONSTANT x : INTEGER := 7; END_CONSTANT; RETURN(x); END_FUNCTION;"
  unless (executeScalar localConstant (smallArrayFromList []) == Right (IntegerValue 7))
    (fail "local constant did not evaluate")
  forM_ [
    ("FUNCTION f(x : INTEGER) : INTEGER; CONSTANT c : INTEGER := x; END_CONSTANT; LOCAL y : INTEGER; END_LOCAL; y := c; x := x+1; RETURN(c-y); END_FUNCTION;",0),
    ("FUNCTION f(x : INTEGER) : INTEGER; FUNCTION bump : INTEGER; x := x+1; RETURN(x); END_FUNCTION; CONSTANT c : INTEGER := bump(); END_CONSTANT; RETURN(c-c); END_FUNCTION;",0),
    ("FUNCTION f(x : INTEGER) : INTEGER; FUNCTION g : INTEGER; RETURN(c); END_FUNCTION; FUNCTION h(c : INTEGER) : INTEGER; RETURN(g()); END_FUNCTION; CONSTANT c : INTEGER := x; END_CONSTANT; RETURN(h(99)); END_FUNCTION;",3),
    ("FUNCTION f(x : INTEGER) : INTEGER; CONSTANT c : INTEGER := x; END_CONSTANT; LOCAL d : INTEGER := 0; END_LOCAL; IF x > 0 THEN d := c + f(x-1); END_IF; RETURN(c+d); END_FUNCTION;",12),
    ("FUNCTION f(x : INTEGER) : INTEGER; FUNCTION bump : INTEGER; x := x+1; RETURN(?); END_FUNCTION; CONSTANT c : INTEGER := bump(); END_CONSTANT; IF EXISTS(c) THEN RETURN(99); END_IF; IF EXISTS(c) THEN RETURN(99); END_IF; RETURN(x); END_FUNCTION;",4)] $ \(body,expected) -> do
      function <- prepared body
      forM_ [1..2 :: Int] $ \_ -> unless
        (executeScalar function (smallArrayFromList [IntegerValue 3]) == Right (IntegerValue expected))
        (fail "constant value was reevaluated, shared across activations, or dynamically scoped")
  cyclicSource <- parsed "SCHEMA s; CONSTANT x : INTEGER := y; y : INTEGER := x; END_CONSTANT; FUNCTION f : INTEGER; RETURN(x); END_FUNCTION; END_SCHEMA;"
  cyclicScope <- either (fail . show) pure (schemaScope cyclicSource)
  case prepareScalarFunction cyclicScope (TypeName "F") of
    Left (CyclicConstant _) -> pure ()
    _ -> fail "constant cycle was not diagnosed"
  indirectConstant <- prepared "CONSTANT c : INTEGER := f(); END_CONSTANT; FUNCTION f : INTEGER; RETURN(c); END_FUNCTION;"
  case executeScalar indirectConstant (smallArrayFromList []) of
    Left (CyclicConstantEvaluation _) -> pure ()
    _ -> fail "constant cycle through a reserved routine was not diagnosed"
  forM_ [-20..20] $ \number -> do
    expression ("ABS(" <> B.pack (show number) <> ")") (IntegerValue (abs number))
    expression ("ODD(" <> B.pack (show number) <> ")")
      (LogicalValue (if odd number then TrueValue else FalseValue))
  shadowedBound <- prepared "FUNCTION f : INTEGER; LOCAL i : INTEGER := 2; total : INTEGER := 0; END_LOCAL; REPEAT i := i TO 3; total := total + 1; END_REPEAT; RETURN(total); END_FUNCTION;"
  unless (executeScalar shadowedBound (smallArrayFromList []) == Right (IntegerValue 0))
    (fail "REPEAT bound resolved its counter to an outer variable")
  reentered <- prepared "FUNCTION f : INTEGER; LOCAL total : INTEGER := 0; END_LOCAL; REPEAT j := 1 TO 2; REPEAT i := g(j,i) TO 1; total := total + 1; END_REPEAT; END_REPEAT; RETURN(total); END_FUNCTION; FUNCTION g(j,i : INTEGER) : INTEGER; IF j = 1 THEN RETURN(1); END_IF; RETURN(i); END_FUNCTION;"
  unless (executeScalar reentered (smallArrayFromList []) == Right (IntegerValue 1))
    (fail "REPEAT bound observed a counter value from a previous entry")
  recursive <- prepared "FUNCTION f(n : INTEGER) : INTEGER; IF n = 0 THEN RETURN(1); END_IF; RETURN(n * f(n-1)); END_FUNCTION;"
  unless (executeScalar recursive (smallArrayFromList [IntegerValue 8]) == Right (IntegerValue 40320))
    (fail "recursive calls did not preserve invocation frames")
  mutual <- prepared "FUNCTION f(n : INTEGER) : BOOLEAN; IF n = 0 THEN RETURN(TRUE); END_IF; RETURN(g(n-1)); END_FUNCTION; FUNCTION g(n : INTEGER) : BOOLEAN; IF n = 0 THEN RETURN(FALSE); END_IF; RETURN(f(n-1)); END_FUNCTION;"
  forM_ [0..12] $ \n -> unless
    (executeScalar mutual (smallArrayFromList [IntegerValue n]) == Right (LogicalValue (if even n then TrueValue else FalseValue)))
    (fail "mutually recursive function dispatch differs")
  nestedCalls <- prepared "FUNCTION f : INTEGER; FUNCTION a : INTEGER; FUNCTION h : INTEGER; RETURN(3); END_FUNCTION; RETURN(h()); END_FUNCTION; FUNCTION b : INTEGER; FUNCTION h : INTEGER; RETURN(7); END_FUNCTION; RETURN(h()); END_FUNCTION; RETURN(a()*10+b()); END_FUNCTION;"
  unless (executeScalar nestedCalls (smallArrayFromList []) == Right (IntegerValue 37))
    (fail "nested same-spelled callees were conflated")
  wrongCall <- prepared "FUNCTION f : INTEGER; RETURN(g()); END_FUNCTION; FUNCTION g(x : INTEGER) : INTEGER; RETURN(x); END_FUNCTION;"
  unless (executeScalar wrongCall (smallArrayFromList []) == Left (WrongArity 1 0))
    (fail "callee arity was not checked")
  forM_ [("FUNCTION f(x : INTEGER) : INTEGER; FUNCTION g : INTEGER; RETURN(x); END_FUNCTION; RETURN(g()); END_FUNCTION;",7),
         ("FUNCTION f(x : INTEGER) : INTEGER; FUNCTION g : INTEGER; x := x + 1; RETURN(0); END_FUNCTION; LOCAL discard : INTEGER; END_LOCAL; discard := g(); RETURN(x); END_FUNCTION;",8),
         ("FUNCTION f(x : INTEGER) : INTEGER; FUNCTION g : INTEGER; RETURN(x); END_FUNCTION; FUNCTION h(x : INTEGER) : INTEGER; RETURN(g()); END_FUNCTION; RETURN(h(99)); END_FUNCTION;",7),
         ("FUNCTION f(x : INTEGER) : INTEGER; FUNCTION g(n : INTEGER) : INTEGER; IF n = 0 THEN RETURN(x); END_IF; x := x + 1; RETURN(g(n-1)); END_FUNCTION; RETURN(g(3)); END_FUNCTION;",10)] $ \(body,expected) -> do
    capture <- prepared body
    forM_ [1..2 :: Int] $ \_ -> unless
      (executeScalar capture (smallArrayFromList [IntegerValue 7]) == Right (IntegerValue expected))
      (fail "captured cells were copied, dynamically scoped, or leaked between invocations")
  forM_ [
    ("FUNCTION f : INTEGER; FUNCTION g : INTEGER; RETURN(y); END_FUNCTION; LOCAL x : INTEGER := g()+1; y : INTEGER := 4; END_LOCAL; RETURN(x); END_FUNCTION;",[],5),
    ("FUNCTION f : INTEGER; FUNCTION g(n : INTEGER) : INTEGER; IF n = 0 THEN RETURN(y); END_IF; RETURN(h(n-1)); END_FUNCTION; FUNCTION h(n : INTEGER) : INTEGER; RETURN(g(n)); END_FUNCTION; LOCAL x : INTEGER := h(2)+1; y : INTEGER := 4; END_LOCAL; RETURN(x); END_FUNCTION;",[],5),
    ("FUNCTION f : INTEGER; FUNCTION g : INTEGER; FUNCTION h : INTEGER; x := x+1; RETURN(x); END_FUNCTION; RETURN(h()); END_FUNCTION; LOCAL x : INTEGER := 4; END_LOCAL; RETURN(g()+x); END_FUNCTION;",[],10),
    ("FUNCTION f(n : INTEGER) : INTEGER; FUNCTION g : INTEGER; RETURN(n); END_FUNCTION; LOCAL discard : INTEGER; END_LOCAL; IF n > 0 THEN discard := f(n-1); END_IF; RETURN(g()); END_FUNCTION;",[IntegerValue 3],3)] $ \(body,arguments,expected) -> do
      function <- prepared body
      unless (executeScalar function (smallArrayFromList arguments) == Right (IntegerValue expected))
        (fail "lexical ancestor selection or transitive initializer dependency differs")
  forM_ [
    "FUNCTION f : INTEGER; FUNCTION g : INTEGER; RETURN(x); END_FUNCTION; LOCAL x : INTEGER := g(); END_LOCAL; RETURN(x); END_FUNCTION;",
    "FUNCTION f : INTEGER; FUNCTION g : INTEGER; RETURN(y); END_FUNCTION; FUNCTION h : INTEGER; RETURN(x); END_FUNCTION; LOCAL x : INTEGER := g(); y : INTEGER := h(); END_LOCAL; RETURN(x); END_FUNCTION;"] $ \body -> do
      candidate <- parsed ("SCHEMA s; " <> body <> " END_SCHEMA;")
      environment <- either (fail . show) pure (schemaScope candidate)
      case prepareScalarFunction environment (TypeName "F") of
        Left (CyclicInitialization _) -> pure ()
        _ -> fail "initializer cycle through captured reads was accepted"
  invalidCapture <- prepared "FUNCTION f : INTEGER; FUNCTION g : INTEGER; x := TRUE; RETURN(0); END_FUNCTION; LOCAL x : INTEGER; END_LOCAL; RETURN(g()); END_FUNCTION;"
  case executeScalar invalidCapture (smallArrayFromList []) of
    Left (InvalidAssignment _) -> pure ()
    _ -> fail "captured assignment bypassed the owning slot's type"
  forM_ ["FUNCTION f : INTEGER; REPEAT g := 1 TO 2; RETURN(g()); END_REPEAT; RETURN(0); END_FUNCTION; FUNCTION g : INTEGER; RETURN(1); END_FUNCTION;"] $ \body -> do
    candidate <- parsed ("SCHEMA s; " <> body <> " END_SCHEMA;")
    environment <- either (fail . show) pure (schemaScope candidate)
    case prepareScalarFunction environment (TypeName "F") of
      Left (ExpectedFunction (TypeName "G")) -> pure ()
      _ -> fail "capture or function shadowing did not report the specific unsupported/invalid operation"
  callingDomain <- parsed "SCHEMA s; TYPE t = INTEGER; WHERE even_value: f(SELF); END_TYPE; FUNCTION f(n : INTEGER) : BOOLEAN; RETURN(n MOD 2 = 0); END_FUNCTION; END_SCHEMA;"
  callingScope <- either (fail . show) pure (schemaScope callingDomain)
  domainWithCall <- either (fail . show) pure (prepareScalarDomain callingScope (TypeName "T"))
  forM_ [(2,TrueValue),(3,FalseValue)] $ \(n,expected) -> do
    results <- either (fail . show) pure (checkScalarDomain domainWithCall (IntegerValue n))
    unless (map ruleOutcome (toList results) == [expected]) (fail "WHERE function call failed")
  positive <- either (fail . show) pure (prepareScalarDomain scope (TypeName "POSITIVE_INTEGER"))
  forM_ [(IntegerValue (-1),[FalseValue,FalseValue]),
         (IntegerValue 0,[TrueValue,FalseValue]),
         (IntegerValue 1,[TrueValue,TrueValue]),
         (IndeterminateValue,[UnknownValue,UnknownValue])] $ \(value,expected) -> do
    results <- either (fail . show) pure (checkScalarDomain positive value)
    unless (map ruleOutcome (toList results) == expected &&
            map ruleOwner (toList results) == [TypeName "NONNEGATIVE_INTEGER",TypeName "POSITIVE_INTEGER"] &&
            map ruleLabel (toList results) == [Just (TypeName "NONNEGATIVITY"),Just (TypeName "POSITIVITY")])
      (fail "AP242 scalar domain lost inherited rules, labels or indeterminate results")
  yearDomain <- either (fail . show) pure (prepareScalarDomain scope (TypeName "YEAR_NUMBER"))
  forM_ [("DAY_IN_MONTH_NUMBER",31),("DAY_IN_WEEK_NUMBER",7),
         ("DAY_IN_YEAR_NUMBER",366),("MONTH_IN_YEAR_NUMBER",12)] $ \(name,upper) -> do
    domain <- either (fail . show) pure (prepareScalarDomain scope (TypeName name))
    forM_ [(IntegerValue 0,FalseValue),(IntegerValue 1,TrueValue),
           (IntegerValue upper,TrueValue),(IntegerValue (upper+1),FalseValue),
           (IndeterminateValue,UnknownValue)] $ \(value,expected) -> do
      results <- either (fail . show) pure (checkScalarDomain domain value)
      unless (map ruleOutcome (toList results) == [expected])
        (fail ("actual AP242 interval domain differs: " ++ show name))
  forM_ [(1581,FalseValue),(1582,TrueValue)] $ \(value,expected) -> do
    results <- either (fail . show) pure (checkScalarDomain yearDomain (IntegerValue value))
    unless (map ruleOutcome (toList results) == [expected])
      (fail "actual AP242 year_number domain differs")
  leap <- either (fail . show) pure (prepareScalarFunction scope (TypeName "LEAP_YEAR"))
  forM_ [(1600,True),(1700,False),(1800,False),(1900,False),(1996,True),
         (1999,False),(2000,True),(2001,False),(2004,True),(2100,False),(2400,True)] $ \(year,expected) ->
    unless (executeScalar leap (smallArrayFromList [IntegerValue year]) ==
        Right (LogicalValue (if expected then TrueValue else FalseValue)))
      (fail ("parsed AP242 leap_year returned wrong value for " ++ show year))
  expression "UNKNOWN = UNKNOWN" (LogicalValue TrueValue)
  expression "? = ?" (LogicalValue UnknownValue)
  expression "FALSE AND UNKNOWN" (LogicalValue FalseValue)
  expression "TRUE OR UNKNOWN" (LogicalValue TrueValue)
  expression "UNKNOWN XOR TRUE" (LogicalValue UnknownValue)
  expression "? + 1" IndeterminateValue
  expression "{0 < 0 <= 1}" (LogicalValue FalseValue)
  expression "{0 <= 1 < 1}" (LogicalValue FalseValue)
  expression "{0 < 1 < 2}" (LogicalValue TrueValue)
  expression "{? < 3 < 2}" (LogicalValue FalseValue)
  expression "-5 MOD 2" (IntegerValue 1)
  expression "5 MOD -2" (IntegerValue (-1))
  forM_ [("AND",[FalseValue,FalseValue,FalseValue,FalseValue,UnknownValue,UnknownValue,FalseValue,UnknownValue,TrueValue]),
         ("OR",[FalseValue,UnknownValue,TrueValue,UnknownValue,UnknownValue,TrueValue,TrueValue,TrueValue,TrueValue]),
         ("XOR",[FalseValue,UnknownValue,TrueValue,UnknownValue,UnknownValue,UnknownValue,TrueValue,UnknownValue,FalseValue])]
    $ \(operator,table) -> do
      function <- prepared ("FUNCTION f(a,b : LOGICAL) : LOGICAL; RETURN(a " <> operator <> " b); END_FUNCTION;")
      forM_ (zip [(a,b) | a <- [FalseValue,UnknownValue,TrueValue], b <- [FalseValue,UnknownValue,TrueValue]] table)
        $ \((a,b),expected) -> unless
          (executeScalar function (smallArrayFromList [LogicalValue a,LogicalValue b]) == Right (LogicalValue expected))
          (fail ("LOGICAL truth table differs for " ++ show operator))
  quotient <- prepared "FUNCTION f(a,b : INTEGER) : INTEGER; RETURN(a DIV b); END_FUNCTION;"
  remainder <- prepared "FUNCTION f(a,b : INTEGER) : INTEGER; RETURN(a MOD b); END_FUNCTION;"
  forM_ [(a,b) | a <- [-20..20], b <- [-7..7], b /= 0] $ \(a,b) -> do
    let arguments = smallArrayFromList [IntegerValue a,IntegerValue b]
    case (executeScalar quotient arguments,executeScalar remainder arguments) of
      (Right (IntegerValue q),Right (IntegerValue r)) ->
        unless (q*b + signum b*r == a && abs r < abs b && (r == 0 || signum r == signum b))
          (fail "DIV/MOD violated Part 11:2004 12.1")
      result -> fail ("integer quotient/remainder execution failed: " ++ show result)
  forM_ ["UNKNOWN", "?"] $ \condition -> do
    function <- prepared ("FUNCTION f : INTEGER; IF " <> condition <>
      " THEN RETURN(1); ELSE RETURN(2); END_IF; RETURN(3); END_FUNCTION;")
    unless (executeScalar function (smallArrayFromList []) == Right (IntegerValue 2))
      (fail "IF/RETURN control flow differs")
  rejected <- parsed "SCHEMA s; FUNCTION f : INTEGER; IF TRUE THEN RETURN(1); ELSE RETURN(unimplemented()); END_IF; END_FUNCTION; END_SCHEMA;"
  environment <- either (fail . show) pure (schemaScope rejected)
  case prepareScalarFunction environment (TypeName "F") of
    Left _ -> pure ()
    Right _ -> fail "unsupported dead branch escaped preparation"
  case executeScalar leap (smallArrayFromList []) of
    Left (WrongArity 1 0) -> pure ()
    _ -> fail "wrong arity did not report required and supplied counts"
  case executeScalar leap (smallArrayFromList [LogicalValue TrueValue]) of
    Left (InvalidArgument 0) -> pure ()
    _ -> fail "wrong parameter type was accepted"
  forM_ [quotient,remainder] $ \function ->
    case executeScalar function (smallArrayFromList [IntegerValue 1,IntegerValue 0]) of
      Left (UndefinedArithmetic _) -> pure ()
      _ -> fail "zero divisor did not return an arithmetic diagnostic"
  forM_ [("FUNCTION f : BOOLEAN; RETURN(UNKNOWN); END_FUNCTION;", InvalidResult),
         ("FUNCTION f : INTEGER; IF FALSE THEN RETURN(1); END_IF; END_FUNCTION;", MissingReturn)] $ \(body,expected) -> do
    function <- prepared body
    unless (executeScalar function (smallArrayFromList []) == Left expected)
      (fail ("execution boundary diagnostic differs: " ++ show expected))
  invalid <- prepared "FUNCTION f : INTEGER; RETURN(TRUE + 1); END_FUNCTION;"
  case executeScalar invalid (smallArrayFromList []) of
    Left (InvalidOperands _) -> pure ()
    _ -> fail "invalid arithmetic operands did not produce a diagnostic"
  expression "9223372036854775807 + 1" (IntegerValue 9223372036854775808)
  local <- prepared "FUNCTION f(a : INTEGER) : INTEGER; LOCAL x : INTEGER := y + 1; y : INTEGER := a; END_LOCAL; a := 100; x := x + y; RETURN(x); END_FUNCTION;"
  forM_ [1,7,1] $ \input ->
    unless (executeScalar local (smallArrayFromList [IntegerValue input]) == Right (IntegerValue (2*input+1)))
      (fail "local initialization, assignment, or activation isolation differs")
  uninitialized <- prepared "FUNCTION f : INTEGER; LOCAL x : INTEGER; END_LOCAL; RETURN(x); END_FUNCTION;"
  unless (executeScalar uninitialized (smallArrayFromList []) == Right IndeterminateValue)
    (fail "uninitialized scalar local did not contain ?")
  forM_ ["LOCAL x : INTEGER := TRUE; END_LOCAL; RETURN(x);",
         "LOCAL x : INTEGER; END_LOCAL; x := TRUE; RETURN(x);"] $ \body -> do
    function <- prepared ("FUNCTION f : INTEGER; " <> body <> " END_FUNCTION;")
    case executeScalar function (smallArrayFromList []) of
      Left (InvalidAssignment _) -> pure ()
      _ -> fail "incompatible local initialization or assignment was accepted"
  forM_ ["x : INTEGER := x;", "x : INTEGER := y; y : INTEGER := x;"] $ \locals -> do
    source' <- parsed ("SCHEMA s; FUNCTION f : INTEGER; LOCAL " <> locals <> " END_LOCAL; RETURN(x); END_FUNCTION; END_SCHEMA;")
    scope' <- either (fail . show) pure (schemaScope source')
    case prepareScalarFunction scope' (TypeName "F") of
      Left (CyclicInitialization _) -> pure ()
      _ -> fail "cyclic local initialization was accepted"
  forM_ [("FALSE",TrueValue),("UNKNOWN",UnknownValue),("TRUE",FalseValue)] $ \(input,expected) ->
    expression ("NOT " <> input) (LogicalValue expected)
  cases <- prepared "FUNCTION f(a : INTEGER) : INTEGER; LOCAL x : INTEGER := 0; END_LOCAL; CASE a OF 1,2 : x := 10; 2 : x := 20; ? : x := 99; OTHERWISE : x := 30; END_CASE; RETURN(x); END_FUNCTION;"
  forM_ [(IntegerValue 1,10),(IntegerValue 2,10),(IntegerValue 3,30),(IndeterminateValue,30)] $ \(input,expected) ->
    unless (executeScalar cases (smallArrayFromList [input]) == Right (IntegerValue expected))
      (fail "CASE first-match, multiple-label, or indeterminate semantics differ")
  forM_ [("CASE 0 OF 1 : RETURN(1); END_CASE; RETURN(2);",2),
         ("CASE UNKNOWN OF UNKNOWN : RETURN(1); OTHERWISE : RETURN(2); END_CASE;",1),
         ("CASE 1 OF 1 : RETURN(1); 1 DIV 0 : RETURN(2); END_CASE;",1),
         ("CASE ? OF 1 DIV 0 : RETURN(1); OTHERWISE : RETURN(2); END_CASE;",2)] $ \(body,expected) -> do
    function <- prepared ("FUNCTION f : INTEGER; " <> body <> " END_FUNCTION;")
    unless (executeScalar function (smallArrayFromList []) == Right (IntegerValue expected))
      (fail "CASE continuation, return, or label evaluation differs")
  forM_ [("REPEAT i := 1 TO 5; x := x + i; END_REPEAT;",15),
         ("REPEAT i := 5 TO 1 BY -2; x := x + i; END_REPEAT;",9),
         ("REPEAT i := 1 TO 5 BY 0; x := 99; END_REPEAT;",0),
         ("REPEAT i := ? TO 5; x := 99; END_REPEAT;",0),
         ("REPEAT i := 5 TO 1; x := 99; END_REPEAT;",0),
         ("REPEAT i := 1 TO 5 BY -1; x := 99; END_REPEAT;",0),
         ("REPEAT i := 1 TO 3 WHILE i < 3 UNTIL x = 1; x := x + 1; END_REPEAT;",1),
         ("REPEAT i := 1 TO 3; REPEAT i := 1 TO 2; x := x + i; END_REPEAT; x := x + i; END_REPEAT;",15),
         ("x := 3; REPEAT i := 1 TO x; x := x + 1; END_REPEAT;",6),
         ("REPEAT WHILE UNKNOWN; x := 99; END_REPEAT;",0),
         ("REPEAT WHILE ?; x := 99; END_REPEAT;",0),
         ("REPEAT WHILE x < 3; x := x + 1; END_REPEAT;",3),
         ("REPEAT UNTIL x = 3; x := x + 1; END_REPEAT;",3),
         ("REPEAT i := 1 TO 5; IF i = 2 THEN SKIP; END_IF; IF i = 4 THEN ESCAPE; END_IF; x := x + i; END_REPEAT;",4),
         ("REPEAT UNTIL x = 2; x := x + 1; SKIP; x := 99; END_REPEAT;",2),
         ("REPEAT i := 1 TO 3; REPEAT; x := x + 1; ESCAPE; END_REPEAT; END_REPEAT;",3),
         ("REPEAT; REPEAT; RETURN(17); END_REPEAT; END_REPEAT;",17)] $ \(body,expected) -> do
    function <- prepared ("FUNCTION f : INTEGER; LOCAL x : INTEGER := 0; END_LOCAL; " <> body <> " RETURN(x); END_FUNCTION;")
    unless (executeScalar function (smallArrayFromList []) == Right (IntegerValue expected))
      (fail ("REPEAT control flow differs: " ++ show body))
  forM_ ["SKIP;", "ESCAPE;", "REPEAT i := 1 TO 2; i := 3; END_REPEAT;",
         "REPEAT i := 1 TO 2; ; END_REPEAT; RETURN(i);"] $ \body -> do
    source' <- parsed ("SCHEMA s; FUNCTION f : INTEGER; " <> body <> " RETURN(0); END_FUNCTION; END_SCHEMA;")
    scope' <- either (fail . show) pure (schemaScope source')
    case prepareScalarFunction scope' (TypeName "F") of
      Left _ -> pure ()
      Right _ -> fail "invalid loop transfer or counter assignment was accepted"
  putStrLn "EXPRESS execution: actual AP242 leap_year, scalar values, local frames, CASE and REPEAT passed"
  where
    expression input expected = do
      let resultType = case expected of
            LogicalValue _ -> "LOGICAL"
            RealValue _ -> "REAL"
            Float64Value _ -> "REAL"
            _ -> "INTEGER"
      function <- prepared ("FUNCTION f : " <> resultType <> "; RETURN(" <> input <> "); END_FUNCTION;")
      unless (executeScalar function (smallArrayFromList []) == Right expected)
        (fail ("scalar expression differs: " ++ show input))
      emptySource <- parsed "SCHEMA standalone_expression; END_SCHEMA;"
      environment <- either (fail . show) pure (schemaScope emptySource)
      tokens <- either (fail . show) pure (L.lexExpress input)
      (body,end) <- either (fail . show) pure (E.parseExpressionAt tokens 0)
      unless (end == L.tokenCount tokens) (fail "standalone expression left tokens")
      scalarExpression <- either (fail . show) pure (prepareScalarExpression environment body)
      unless (executeScalarExpression scalarExpression == Right expected)
        (fail ("standalone expression and function evaluator differ: " ++ show input))

prepared :: B.ByteString -> IO ScalarFunction
prepared body = do
  source <- parsed ("SCHEMA s; " <> body <> " END_SCHEMA;")
  scope <- either (fail . show) pure (schemaScope source)
  either (fail . show) pure (prepareScalarFunction scope (TypeName "F"))

parsed :: B.ByteString -> IO SchemaSource
parsed source = do
  tape <- either (fail . show) pure (L.lexExpress source)
  either (fail . show) pure (parseSchemaSource tape)
