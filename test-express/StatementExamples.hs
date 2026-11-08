{-# LANGUAGE OverloadedStrings #-}
module StatementExamples (checkStatements) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString.Char8 as B
import Data.Primitive.SmallArray (sizeofSmallArray)
import Stepladder.Express.Statement
import qualified Stepladder.Express.Lexer as L

checkStatements :: L.Tokens -> IO ()
checkStatements schema = do
  forM_ [ "p\\point.x := 7.0;", "s[1:3] := 'abc';"
        , "IF a THEN RETURN(a); ELSE ; END_IF;"
        , "CASE x OF 1,2: RETURN(TRUE); OTHERWISE: RETURN(FALSE); END_CASE;"
        , "REPEAT i := 1 TO SIZEOF(xs) BY 2 WHILE ok UNTIL done; SKIP; END_REPEAT;"
        , "REPEAT; ESCAPE; END_REPEAT;", "REPEAT; ; END_REPEAT;", "BEGIN ; END;"
        , "ALIAS x FOR p\\point.x; x := 2.; END_ALIAS;"
        , "INSERT(xs, x, 1);", "REMOVE(xs,1);", "RETURN;"
        ] $ \source -> complete source >>= \_ -> pure ()
  forM_ [ "1 := x;", "f(x) := y;", "a+b := x;", "IF x THEN END_IF;"
        , "REPEAT i := 1; END_REPEAT;", "BEGIN END;", "RETURN x;"
        , "ALIAS x FOR f(); x := 1; END_ALIAS;", "CASE x OF 1: END_CASE;"
        , "REPEAT UNTIL done WHILE ok; ; END_REPEAT;"
        , "REPEAT i := a < b TO c; END_REPEAT;"
        , "REPEAT; END_REPEAT;", "REPEAT i := 1 TO 2; END_REPEAT;"
        , "IF a THEN ; ELSE END_IF;"
        ] $ \source -> do
    tape <- lexed source
    case parseStatementAt tape 0 of
      Left _ -> pure ()
      Right (_,end) | end /= L.tokenCount tape -> pure ()
      _ -> fail ("accepted malformed statement: " ++ show source)
  let findFrom spelling i
        | i >= L.tokenCount schema = fail ("missing fixture token " ++ show spelling)
        | token i == spelling = pure i
        | otherwise = findFrom spelling (i+1)
      token i = case L.tokenAt schema i of Just (_,_,text) -> text; Nothing -> ""
      findFunction label i
        | i >= L.tokenCount schema = fail ("missing fixture function " ++ show label)
        | token i == "FUNCTION" && token (i+1) == label = pure i
        | otherwise = findFunction label (i+1)
  forM_ ["constraints_param_b_spline", "build_axes", "normalise", "categories_of_product"] $ \label -> do
    function <- findFunction label 0
    localEnd <- findFrom "END_LOCAL" function
    functionEnd <- findFrom "END_FUNCTION" function
    unless (localEnd < functionEnd) (fail "fixture has no local declarations")
    (body,end) <- either (fail . show) pure (parseStatementsUntil "END_FUNCTION" schema (localEnd+2))
    unless (end == functionEnd && sizeofSmallArray body > 0)
      (fail ("fixture function body was not parsed completely: " ++ show label))
    unless (label /= "constraints_param_b_spline" || sizeofSmallArray body == 7)
      (fail "B-spline constraint statement count changed")
  putStrLn "EXPRESS statements: malformed targets/control flow and four complete AP242 function bodies passed"

complete :: B.ByteString -> IO Statement
complete source = do
  tape <- lexed source
  (value,end) <- either (fail . show) pure (parseStatementAt tape 0)
  unless (end == L.tokenCount tape) (fail ("unconsumed statement: " ++ show source))
  pure value

lexed :: B.ByteString -> IO L.Tokens
lexed = either (fail . show) pure . L.lexExpress
