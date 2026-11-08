{-# LANGUAGE OverloadedStrings #-}
module Stepladder.Internal.Express.Parser
  ( Parser, runParserAt, subparse, peek, peekAhead, spelling, upper, advance, bad
  , accept, expect, name, delimited, sourceStart, sourceEnd
  , isBuiltinFunction, isBuiltinProcedure
  ) where

import Control.Monad (unless)
import Control.Monad.Trans.Class (lift)
import Control.Monad.Trans.Reader (ReaderT, ask, runReaderT)
import Control.Monad.Trans.State.Strict (StateT, get, put, modify', runStateT)
import qualified Data.ByteString.Char8 as B
import Data.Primitive.SmallArray (SmallArray, smallArrayFromList)
import qualified Data.Set as Set
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Syntax

type Parser = ReaderT L.Tokens (StateT Int (Either ParseError))

runParserAt :: Parser a -> L.Tokens -> Int -> Either ParseError (a, Int)
runParserAt parser tokens start
  | start < 0 || start > L.tokenCount tokens = Left (ParseError start 0 "valid token index")
  | otherwise = runStateT (runReaderT parser tokens) start

subparse :: (L.Tokens -> Int -> Either ParseError (a, Int)) -> Parser a
subparse parser = do
  tokens <- ask
  start <- lift get
  (result,end) <- lift (lift (parser tokens start))
  lift (put end)
  pure result

peek :: Parser (Maybe (L.TokenKind, Int, B.ByteString))
peek = peekAhead 0

peekAhead :: Int -> Parser (Maybe (L.TokenKind, Int, B.ByteString))
peekAhead distance = do
  tokens <- ask
  index <- lift get
  pure (L.tokenAt tokens (index+distance))

spelling :: Parser B.ByteString
spelling = maybe B.empty (upper . third) <$> peek
  where third (_,_,text) = text

upper :: B.ByteString -> B.ByteString
upper = B.map (\c -> if c >= 'a' && c <= 'z' then toEnum (fromEnum c - 32) else c)

advance :: Parser ()
advance = lift (modify' (+1))

-- Byte boundaries of the next token and the last consumed token. Separating
-- comments and whitespace are not part of an expression's source span.
sourceStart :: Parser Int
sourceStart = do
  tokens <- ask
  index <- lift get
  pure (maybe (L.sourceLength tokens) (\(_,offset,_) -> offset) (L.tokenAt tokens index))

sourceEnd :: Parser Int
sourceEnd = do
  tokens <- ask
  index <- lift get
  pure (maybe 0 (\(_,offset,text) -> offset + B.length text) (L.tokenAt tokens (index-1)))

bad :: String -> Parser a
bad expected = do
  tokens <- ask
  index <- lift get
  let offset = case L.tokenAt tokens index of
        Just (_,position,_) -> position
        Nothing -> L.sourceLength tokens
  lift (lift (Left (ParseError index offset expected)))

accept :: B.ByteString -> Parser Bool
accept text = do
  next <- spelling
  if next == text then advance >> pure True else pure False

expect :: B.ByteString -> Parser ()
expect text = accept text >>= \found -> unless found (bad (B.unpack text))

name :: Parser TypeName
name = do
  next <- peek
  case next of
    Just (L.Name,_,text) | not (Set.member (upper text) reserved) ->
      advance >> pure (TypeName (upper text))
    _ -> bad "identifier"

-- Comma-separated material is frozen as a small array, preserving schema order.
delimited :: Bool -> Parser a -> Parser (SmallArray a)
delimited allowEmpty item = do
  next <- spelling
  if allowEmpty && next == ")" then advance >> pure (smallArrayFromList [])
    else item >>= \first -> more [first]
  where
    more reversed = do
      comma <- accept ","
      if comma then item >>= \value -> more (value:reversed)
        else expect ")" >> pure (smallArrayFromList (reverse reversed))

reserved :: Set.Set B.ByteString
reserved = Set.unions [builtinFunctions,builtinProcedures,Set.fromList (B.words "PI CONST_E"),keywords]

-- Part 11 section 7.2 reserves built-in names as well as language keywords.
-- Calls admit these spellings explicitly; declaration identifiers never do.
isBuiltinFunction, isBuiltinProcedure :: B.ByteString -> Bool
isBuiltinFunction = (`Set.member` builtinFunctions)
isBuiltinProcedure = (`Set.member` builtinProcedures)

builtinFunctions, builtinProcedures, keywords :: Set.Set B.ByteString
builtinFunctions = Set.fromList (B.words
  "ABS ACOS ASIN ATAN BLENGTH COS EXISTS EXP FORMAT HIBOUND HIINDEX LENGTH LOBOUND LOG LOG2 LOG10 LOINDEX NVL ODD ROLESOF SIN SIZEOF SQRT TAN TYPEOF USEDIN VALUE VALUE_IN VALUE_UNIQUE")
builtinProcedures = Set.fromList (B.words "INSERT REMOVE")
keywords = Set.fromList (B.words
  "ABSTRACT AGGREGATE ALIAS AND ANDOR ARRAY AS BAG BEGIN BINARY BOOLEAN BY CASE CONSTANT DERIVE DIV ELSE END END_ALIAS END_CASE END_CONSTANT END_ENTITY END_FUNCTION END_IF END_LOCAL END_PROCEDURE END_REPEAT END_RULE END_SCHEMA END_SUBTYPE_CONSTRAINT END_TYPE ENTITY ENUMERATION ESCAPE EXTENSIBLE FALSE FIXED FOR FROM FUNCTION GENERIC GENERIC_ENTITY IF IN INTEGER INVERSE LIKE LIST LOCAL LOGICAL MOD NOT NUMBER OF ONEOF OPTIONAL OR OTHERWISE PROCEDURE QUERY REAL REFERENCE RENAMED REPEAT RETURN RULE SCHEMA SELECT SELF SET SKIP STRING SUBTYPE SUBTYPE_CONSTRAINT SUPERTYPE THEN TO TOTAL_OVER TRUE TYPE UNIQUE UNKNOWN UNTIL USE VAR WHERE WHILE WITH XOR BASED_ON")
