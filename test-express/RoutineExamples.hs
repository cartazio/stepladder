{-# LANGUAGE OverloadedStrings #-}
module RoutineExamples (checkRoutines) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString.Char8 as B
import Data.Foldable (toList)
import Data.Primitive.SmallArray (sizeofSmallArray, indexSmallArray)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Routine
import Stepladder.Express.Source (SourceDeclaration(..), parseRoutineAt, parseRuleAt)

checkRoutines :: L.Tokens -> IO ()
checkRoutines schema = do
  corpus "AP242" schema (348,7)
  ruleCount <- rules 0 0
  unless (ruleCount == 58) (fail "AP242 global rule count differs")
  forM_ [("ap203.exp",70), ("ap214e3.exp",114), ("ap238.exp",113)] $ \(file,count) -> do
    tape <- lexed =<< B.readFile ("test/upstream/express/" ++ file)
    corpus file tape (count,0)
  routine <- complete "PROCEDURE p(a,b : REAL; VAR x : REAL); CONSTANT c : REAL := 1.; END_CONSTANT; LOCAL y,z : REAL := c; END_LOCAL; x := a+b; END_PROCEDURE;"
  unless (sizeofSmallArray (routineParameters routine) == 2 &&
          parameterMode (indexSmallArray (routineParameters routine) 1) == ByVariable &&
          sizeofSmallArray (algorithmConstants (routineAlgorithm routine)) == 1 &&
          sizeofSmallArray (algorithmLocals (routineAlgorithm routine)) == 1)
    (fail "routine lost parameter mode or declaration groups")
  nested <- complete "FUNCTION f : INTEGER; FUNCTION g : INTEGER; RETURN(1); END_FUNCTION; RETURN(g()); END_FUNCTION;"
  unless (sizeofSmallArray (algorithmNested (routineAlgorithm nested)) == 1) (fail "nested function was not retained")
  scoped <- complete "FUNCTION f : REAL; TYPE measure = REAL; WHERE positive: SELF > 0; END_TYPE; ENTITY local_entity; x : measure; END_ENTITY; SUBTYPE_CONSTRAINT c FOR local_entity; ABSTRACT SUPERTYPE; END_SUBTYPE_CONSTRAINT; RETURN(1.); END_FUNCTION;"
  unless (sizeofSmallArray (algorithmNested (routineAlgorithm scoped)) == 3)
    (fail "nested type, entity or subtype declaration was discarded")
  ruleTape <- lexed "RULE r FOR (thing); LOCAL n : INTEGER := 1; END_LOCAL; n := n+1; WHERE positive: n > 0; n < 3; END_RULE;"
  (rule,ruleEnd) <- either (fail . show) pure (parseRuleAt ruleTape 0)
  unless (ruleEnd == L.tokenCount ruleTape && sizeofSmallArray (rulePredicates rule) == 2 &&
          domainRuleLabel (indexSmallArray (rulePredicates rule) 1) == Nothing &&
          sizeofSmallArray (algorithmStatements (ruleAlgorithm rule)) == 1)
    (fail "global rule lost scope, statements or unlabeled predicate")
  forM_ ["RULE r FOR (); WHERE TRUE; END_RULE;", "RULE r FOR (x); WHERE END_RULE;",
         "RULE r FOR (x); TRUE; END_RULE;"] $ \source -> do
    tape <- lexed source
    case parseRuleAt tape 0 of
      Left _ -> pure ()
      Right _ -> fail "accepted malformed global rule"
  forM_ [ "FUNCTION f : REAL; END_FUNCTION;"
        , "FUNCTION f(VAR x : REAL) : REAL; RETURN(x); END_FUNCTION;"
        , "FUNCTION f() : REAL; RETURN(1.); END_FUNCTION;"
        , "PROCEDURE p; LOCAL END_LOCAL; END_PROCEDURE;"
        , "FUNCTION f : REAL; CONSTANT x : REAL; END_CONSTANT; RETURN(x); END_FUNCTION;"
        , "FUNCTION ABS : INTEGER; RETURN(1); END_FUNCTION;"
        , "FUNCTION f(PI : INTEGER) : INTEGER; RETURN(1); END_FUNCTION;"
        , "FUNCTION f : INTEGER; LOCAL EXISTS : INTEGER; END_LOCAL; RETURN(1); END_FUNCTION;"
        ] $ \source -> do
    tape <- lexed source
    case parseRoutineAt tape 0 of
      Left _ -> pure ()
      Right _ -> fail ("accepted malformed or unsupported routine: " ++ show source)
  putStrLn "EXPRESS routines: parameter modes, declaration groups and malformed syntax passed"
  putStrLn "AP242: all 58 global rules retained with their algorithm scope and predicates"
  where
    rules :: Int -> Int -> IO Int
    rules i count
      | i >= L.tokenCount schema = pure count
      | Just (L.Name,_,"RULE") <- L.tokenAt schema i = do
          (_,end) <- either (fail . show) pure (parseRuleAt schema i)
          rules end (count+1)
      | otherwise = rules (i+1) count

corpus :: String -> L.Tokens -> (Int,Int) -> IO ()
corpus label schema expected = do
  counts <- collect 0 (0,0)
  unless (counts == expected) (fail (label ++ " complete routine counts differ: " ++ show counts))
  putStrLn (label ++ ": " ++ show (fst counts) ++ " functions and " ++ show (snd counts) ++ " procedures parsed completely")
  where
    collect i counts
      | i >= L.tokenCount schema = pure counts
      | token i `elem` ["FUNCTION", "PROCEDURE"] = do
          (routine,end) <- either (fail . ((label ++ ": ") ++) . show) pure (parseRoutineAt schema i)
          collect end (add counts (census routine))
      | otherwise = collect (i+1) counts
    token i = case L.tokenAt schema i of Just (_,_,text) -> B.map upper text; Nothing -> ""
    upper c | c >= 'a' && c <= 'z' = toEnum (fromEnum c-32)
            | otherwise = c
    add (a,b) (c,d) = (a+c,b+d)
    census routine = foldl add own
      [census child | SourceRoutine child <- toList (algorithmNested (routineAlgorithm routine))]
      where own = case routineKind routine of Function _ -> (1,0); Procedure -> (0,1)

complete :: B.ByteString -> IO (Routine SourceDeclaration)
complete source = do
  tape <- lexed source
  (routine,end) <- either (fail . show) pure (parseRoutineAt tape 0)
  unless (end == L.tokenCount tape) (fail "routine parser left trailing input")
  pure routine

lexed :: B.ByteString -> IO L.Tokens
lexed = either (fail . show) pure . L.lexExpress
