{-# LANGUAGE OverloadedStrings #-}
module ExpressionExamples (checkExpressions) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString.Char8 as B
import Stepladder.Express.Expression
import Stepladder.Express.Entity (parseDerivedHeaderAt)
import qualified Stepladder.Express.Lexer as L

checkExpressions :: L.Tokens -> IO ()
checkExpressions schema = do
  forM_ [ "{0.0 <= transparency <= 1.0}"
        , "dummy_gri || direction([0.0,0.0,1.0])"
        , "normalise(cross_product(d1,d2))\\vector.orientation"
        , "SELF\\path.edge_list[1].edge_start :=: SELF\\path.edge_list[ne].edge_end"
        , "SIZEOF(QUERY(i <* SELF.items | SIZEOF(['X','Y'] * TYPEOF(i)) <> 1)) = 0"
        , "[x : SIZEOF(xs), y]", "s[1:3]", "?", "UNKNOWN"
        , "2 ** (3 ** 2)", "(2 ** 3) ** 2", "NOT (a = b)"
        ] $ \source -> do
    original <- complete source
    shifted <- complete ("  (* shifted *) " <> source)
    unless (original /= shifted && sameExpression original shifted && sameExpression shifted original)
      (fail "structural comparison confused source location with expression shape")
  forM_ [("a+b","a-b"), ("f(a,b)","f(a)"), ("f(a,b)","f(b,a)"),
         ("x[1:3]","x[1:4]"), ("x.a","x.b"), ("x\\a","x.a"),
         ("[x:2]","[x:3]"), ("[x:2]","[x]"),
         ("QUERY(x <* xs | x > 0)","QUERY(y <* xs | y > 0)"),
         ("{0 < x < 1}","{0 <= x < 1}"), ("1","01"), ("x","(x)")]
    $ \(left,right) -> do
      x <- complete left
      y <- complete right
      unless (not (sameExpression x y)) (fail "structural comparison erased expression content")
  forM_ [ "", "a < b < c", "2 ** 3 ** 2", "f(,x)", "[x,]"
        , "QUERY(x <* xs |)", "{0 <= x}", "{0 > x > 1}"
        , "x[]", "x[1:]", "SELF\\.x", "END_ENTITY", "NOT NOT a"
        , "ABS", "EXISTS", "x.ABS", "INSERT(xs,x,1)", "REMOVE(xs,1)"
        ] $ \source -> do
    tape <- lexed source
    case parseExpressionAt tape 0 of
      Left _ -> pure ()
      Right (_,end) | end /= L.tokenCount tape -> pure ()
      _ -> fail ("accepted malformed EXPRESS expression: " ++ show source)
  grouped <- complete "a + b * c"
  case expressionNode grouped of
    Binary Add _ right | Binary Multiply _ _ <- expressionNode right -> pure ()
    _ -> fail "multiplication precedence lost"
  groupedLogical <- complete "a OR b AND c"
  case expressionNode groupedLogical of
    Binary Or _ right | Binary And _ _ <- expressionNode right -> pure ()
    _ -> fail "EXPRESS logical precedence lost"
  located <- complete "  (* leading *) a + b -- trailing"
  unless (expressionSpan located == SourceSpan 16 21) (fail "expression span includes trivia")
  -- Parse the actual WHERE expressions of every entity/type/global rule in AP242.
  -- End markers delimit these clauses; the enclosing schema parser remains separate.
  count <- clauses 0 0
  unless (count == 3088) (fail "AP242 WHERE expression count changed")
  derivedCount <- derivedClauses 0 0
  unless (derivedCount == 555) (fail "AP242 derived expression count changed")
  putStrLn ("EXPRESS expressions: grouping, malformed input, spans, " ++ show count
    ++ " AP242 WHERE rules and " ++ show derivedCount ++ " derived expressions passed")
  where
    token i = case L.tokenAt schema i of
      Just (_,_,text) -> B.map toUpperAscii text
      Nothing -> ""
    clauses :: Int -> Int -> IO Int
    clauses i count
      | i >= L.tokenCount schema = pure count
      | token i == "WHERE" = rules (i+1) count
      | otherwise = clauses (i+1) count
    rules i count
      | token i `elem` ["END_ENTITY","END_TYPE","END_RULE"] = clauses (i+1) count
      | otherwise = do
          let start = if token (i+1) == ":" then i+2 else i
          (_,end) <- either (fail . ("AP242 WHERE: " ++) . show) pure (parseExpressionAt schema start)
          unless (token end == ";") (fail ("AP242 WHERE trailing token at " ++ show end ++ ": " ++ show (token end)))
          rules (end+1) (count+1)
    derivedClauses :: Int -> Int -> IO Int
    derivedClauses i count
      | i >= L.tokenCount schema = pure count
      | token i == "DERIVE" = derivedFields (i+1) count
      | otherwise = derivedClauses (i+1) count
    derivedFields i count
      | token i `elem` ["INVERSE","UNIQUE","WHERE","END_ENTITY"] = derivedClauses (i+1) count
      | otherwise = do
          (_,start) <- either (fail . show) pure (parseDerivedHeaderAt schema i)
          (_,end) <- either (fail . ("AP242 DERIVE: " ++) . show) pure (parseExpressionAt schema start)
          unless (token end == ";") (fail ("AP242 DERIVE trailing token at " ++ show end))
          derivedFields (end+1) (count+1)

complete :: B.ByteString -> IO Expression
complete source = do
  tape <- lexed source
  (value,end) <- either (fail . show) pure (parseExpressionAt tape 0)
  unless (end == L.tokenCount tape) (fail ("unconsumed expression: " ++ show source))
  pure value

lexed :: B.ByteString -> IO L.Tokens
lexed = either (fail . show) pure . L.lexExpress

toUpperAscii :: Char -> Char
toUpperAscii c | c >= 'a' && c <= 'z' = toEnum (fromEnum c - 32)
               | otherwise = c
