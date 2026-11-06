{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE OverloadedStrings #-}
-- | EXPRESS lexical structure, distinct from the Part 21 exchange syntax.
-- Tokens retain source spans, not copied strings or linked token lists.
-- Keywords remain name tokens: name resolution is case-insensitive, while
-- source spelling and literal contents are preserved exactly.
module Stepladder.Express.Lexer
  ( Tokens, TokenKind(..), LexError(..), lexExpress, tokenCount, tokenAt, sourceLength
  ) where

import Control.Monad (void)
import Control.Monad.STE (STE, throwSTE)
import qualified Data.ByteString as B
import Data.Primitive.PrimArray
import Data.Word (Word8)
import qualified Stepladder.Internal.Arena as Arena

data TokenKind = Name | IntegerLiteral | RealLiteral | StringLiteral
  | EncodedStringLiteral | BinaryLiteral | Symbol
  deriving (Eq, Ord, Show, Enum, Bounded)

data LexError
  = UnexpectedByte !Int !Word8
  | UnclosedComment !Int
  | UnclosedString !Int
  | BadEncodedString !Int
  | BadExponent !Int
  | BadBinary !Int
  | UnmatchedCommentClose !Int
  deriving (Eq, Show)

-- Three machine words per token: kind, start, exclusive end. The source is
-- owned once, and slices returned by tokenAt share it. Offsets are physical
-- byte offsets, including comments and CRLFs, for subsequent diagnostics.
data Tokens = Tokens !B.ByteString !(PrimArray Int)

sourceLength :: Tokens -> Int
sourceLength (Tokens source _) = B.length source

tokenCount :: Tokens -> Int
tokenCount (Tokens _ spans) = sizeofPrimArray spans `quot` 3

tokenAt :: Tokens -> Int -> Maybe (TokenKind, Int, B.ByteString)
tokenAt tape@(Tokens source spans) index
  | index < 0 || index >= tokenCount tape = Nothing
  | otherwise = Just (toEnum (indexPrimArray spans slot), start,
      B.take (end-start) (B.drop start source))
  where
    slot = 3*index
    start = indexPrimArray spans (slot+1)
    end = indexPrimArray spans (slot+2)
{-# INLINE tokenAt #-}

lexExpress :: B.ByteString -> Either LexError Tokens
lexExpress source = Tokens source <$> Arena.build (\arena -> go arena 0)
  where
    !size = B.length source
    byte = B.index source
    at i c = i < size && byte i == c
    pair i a b = at i a && at (i+1) b
    advance predicate = loop
      where
        loop !i | i < size && predicate (byte i) = loop (i+1)
                | otherwise = i
    emit :: Arena.Arena s -> TokenKind -> Int -> Int -> STE LexError s ()
    emit arena kind start end = do
      void (Arena.append arena (fromEnum kind))
      void (Arena.append arena start)
      void (Arena.append arena end)
      go arena end
    go :: Arena.Arena s -> Int -> STE LexError s ()
    go arena !i
      | i == size = pure ()
      | whitespace c = go arena (advance whitespace (i+1))
      | pair i 45 45 = go arena (advance (\x -> x /= 10 && x /= 13) (i+2))
      | pair i 40 42 = comment arena i 1 (i+2)
      | pair i 42 41 = throwSTE (UnmatchedCommentClose i)
      | letter c = emit arena Name i (advance nameRest (i+1))
      | digit c = number arena i (advance digit (i+1))
      | c == 39 = string arena i (i+1)
      | c == 34 = encoded arena i (i+1)
      | c == 37 =
          let end = advance (\x -> x == 48 || x == 49) (i+1)
          in if end == i+1 || end < size && digit (byte end)
             then throwSTE (BadBinary end) else emit arena BinaryLiteral i end
      | otherwise = case symbolLength i of
          0 -> throwSTE (UnexpectedByte i c)
          count -> emit arena Symbol i (i+count)
      where c = byte i
    comment :: Arena.Arena s -> Int -> Int -> Int -> STE LexError s ()
    comment arena start = loop
      where
        loop !depth !i
          | i == size = throwSTE (UnclosedComment start)
          | pair i 40 42 = loop (depth+1) (i+2)
          | pair i 42 41 = if depth == 1 then go arena (i+2) else loop (depth-1) (i+2)
          | otherwise = loop depth (i+1)
    string :: Arena.Arena s -> Int -> Int -> STE LexError s ()
    string arena start = loop
      where
        loop !i
          | i == size || at i 10 || at i 13 = throwSTE (UnclosedString start)
          | pair i 39 39 = loop (i+2)
          | at i 39 = emit arena StringLiteral start (i+1)
          | byte i < 32 || byte i > 126 = throwSTE (UnexpectedByte i (byte i))
          | otherwise = loop (i+1)
    encoded :: Arena.Arena s -> Int -> Int -> STE LexError s ()
    encoded arena start = loop
      where
        loop !i
          | i == size = throwSTE (UnclosedString start)
          | at i 34 = if (i-start-1) `rem` 8 == 0
              then emit arena EncodedStringLiteral start (i+1)
              else throwSTE (BadEncodedString i)
          | hex (byte i) = loop (i+1)
          | otherwise = throwSTE (BadEncodedString i)
    number :: Arena.Arena s -> Int -> Int -> STE LexError s ()
    number arena start end
      | not (at end 46) = emit arena IntegerLiteral start end
      | otherwise =
          let fractionEnd = advance digit (end+1)
          in if at fractionEnd 69 || at fractionEnd 101 then do
               let afterE = fractionEnd+1
                   first = if at afterE 43 || at afterE 45 then afterE+1 else afterE
                   exponentEnd = advance digit first
               if first == exponentEnd then throwSTE (BadExponent first)
                 else emit arena RealLiteral start exponentEnd
             else emit arena RealLiteral start fractionEnd
    -- Longest match, including the four-byte instance-inequality operator.
    symbolLength i
      | pair i 58 60 && pair (i+2) 62 58 = 4
      | pair i 58 61 && at (i+2) 58 = 3
      | pair i 58 61 || pair i 124 124 || pair i 42 42 || pair i 60 42
        || pair i 62 61 || pair i 60 61 || pair i 60 62 = 2
      | B.elem (byte i) ";:,|.=<>?[]{}()+/-*\\" = 1
      | otherwise = 0

whitespace, letter, digit, nameRest, hex :: Word8 -> Bool
whitespace c = c == 32 || c == 9 || c == 10 || c == 13
letter c = c >= 65 && c <= 90 || c >= 97 && c <= 122
digit c = c >= 48 && c <= 57
nameRest c = letter c || digit c || c == 95
hex c = digit c || c >= 65 && c <= 70 || c >= 97 && c <= 102
