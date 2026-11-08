{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE BangPatterns #-}
module Main (main) where

import Control.Monad (unless, forM_)
import qualified Data.ByteString.Char8 as B
import Stepladder.Express.Lexer
import TypeLaws (checkTypes)
import EntityLaws (checkEntities)
import SchemaLaws (checkSchema)
import ExpressionExamples (checkExpressions)
import StatementExamples (checkStatements)
import RoutineExamples (checkRoutines)
import SourceExamples (checkSource)
import ScopeExamples (checkScopes)
import EvaluationExamples (checkEvaluation)

main :: IO ()
main = do
  tokens "a(* outer -- not a tail comment (* inner *) *)b-- tail" [(Name,"a"),(Name,"b")]
  tokens "'it''s (* not a comment *)' \"00000041000003bb\" %0101"
    [(StringLiteral,"'it''s (* not a comment *)'"),
     (EncodedStringLiteral,"\"00000041000003bb\""),(BinaryLiteral,"%0101")]
  tokens "-1 +2. 3.25e-7 4.E+9 Schema a_b"
    [(Symbol,"-"),(IntegerLiteral,"1"),(Symbol,"+"),(RealLiteral,"2."),
     (RealLiteral,"3.25e-7"),(RealLiteral,"4.E+9"),(Name,"Schema"),(Name,"a_b")]
  let symbols = [":<>:",":=:",":=","||","**","<*",">=","<=","<>",
                 ";",":",",","|",".","=","<",">","?","[","]","{","}","(",")","+","-","/","*","\\"]
  tokens (B.intercalate " " symbols) (map (Symbol,) symbols)
  tokens (B.concat (replicate 1000 "(*") <> B.concat (replicate 1000 "*)")) []
  forM_ [("(*", UnclosedComment 0), ("*)", UnmatchedCommentClose 0),
         ("'x", UnclosedString 0), ("'x\n'", UnclosedString 0),
         ("\"000G0000\"", BadEncodedString 4), ("\"0000\"", BadEncodedString 5),
         ("1.E+", BadExponent 4), ("%", BadBinary 1), ("%012", BadBinary 3),
         ("_name", UnexpectedByte 0 95), ("@", UnexpectedByte 0 64)] $ \(source, expected) ->
    case lexExpress source of
      Left actual | actual == expected -> pure ()
      _ -> fail ("incorrect EXPRESS lexical failure for " ++ show source)
  tape <- either (fail . show) pure (lexExpress "\r\n(* hi *)\tX")
  unless (tokenAt tape 0 == Just (Name,11,"X") && tokenAt tape (-1) == Nothing
       && tokenAt tape 1 == Nothing) (fail "physical byte offsets or bounds differ")
  source <- B.readFile "test/upstream/express/ap242.exp"
  schema <- either (fail . show) pure (lexExpress source)
  let count keyword = go 0 0
        where
          go !i !n = case tokenAt schema i of
            Nothing -> n
            Just (kind,_,spelling) -> go (i+1) (n + fromEnum (kind == Name && spelling == keyword))
  -- The fixture's generated header is stale (2404 entities / 334 functions).
  -- Counts below are checked against the actual declaration and terminator lines.
  forM_ [("TYPE",528),("END_TYPE",528),("ENTITY",2407),("END_ENTITY",2407),
         ("FUNCTION",348),("END_FUNCTION",348),("RULE",58),("END_RULE",58)] $ \(keyword, expected) ->
    unless (count keyword == expected) (fail ("AP242 lexical count differs: " ++ show (keyword, count keyword, expected)))
  -- Check every span and ensure separating trivia contains no dropped token.
  let spans !i !previousEnd = case tokenAt schema i of
        Nothing -> checkTrivia (B.drop previousEnd source)
        Just (_,offset,spelling) -> do
          unless (offset >= previousEnd && not (B.null spelling)) (fail "bad EXPRESS span")
          checkTrivia (B.take (offset-previousEnd) (B.drop previousEnd source))
          spans (i+1) (offset+B.length spelling)
  spans 0 0
  checkTypes schema
  checkExpressions schema
  checkStatements schema
  checkRoutines schema
  checkSource schema
  checkScopes schema
  checkEvaluation schema
  checkEntities schema
  checkSchema schema
  putStrLn ("EXPRESS lexer: literal/comment/operator checks and complete AP242 spans passed; "
    ++ show (tokenCount schema) ++ " tokens")

tokens :: B.ByteString -> [(TokenKind,B.ByteString)] -> IO ()
tokens source expected = do
  tape <- either (fail . show) pure (lexExpress source)
  let actual = [ (kind, spelling) | i <- [0..tokenCount tape-1], Just (kind,_,spelling) <- [tokenAt tape i] ]
  unless (actual == expected) (fail ("EXPRESS tokens differ: " ++ show (source, actual, expected)))

checkTrivia :: B.ByteString -> IO ()
checkTrivia source = case lexExpress source of
  Right tape | tokenCount tape == 0 -> pure ()
  _ -> fail ("dropped EXPRESS input: " ++ show source)
