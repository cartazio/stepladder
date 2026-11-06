{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Experimental lexical boundary scanner, NOT a STEP grammar validator.
-- Keeps two unboxed Ints per token (offset, length), plus the original bytes.
-- String escape interpretation and numeric/keyword validity belong to the
-- grammar pass. No AST, identifier index, or schema validation is built here.
module Stepladder.Internal.Scanner (scan, TokenTape, tokenCount, tokenAt, ScanError (..)) where

import qualified Stepladder.Internal.Arena as Arena
import Control.Monad (void)
import Control.Monad.STE
import qualified Data.ByteString as B
import Data.Primitive.PrimArray
import Data.Word (Word8)

data ScanError = Unterminated !Int | Unexpected !Int !Word8 deriving (Eq, Show)
data TokenTape = TokenTape !B.ByteString !(PrimArray Int)

tokenCount :: TokenTape -> Int
tokenCount (TokenTape _ a) = sizeofPrimArray a `quot` 2

tokenAt :: TokenTape -> Int -> Maybe B.ByteString
tokenAt tape@(TokenTape source a) i
  | i < 0 || i >= tokenCount tape = Nothing
  | otherwise = Just (B.take (indexPrimArray a (2*i+1)) (B.drop (indexPrimArray a (2*i)) source))

scan :: B.ByteString -> Either ScanError TokenTape
scan source = handleSTE id $ do
  arena <- Arena.new
  loop arena 0
  TokenTape source <$> Arena.snapshot arena
  where
    !n = B.length source
    byte = B.index source
    ws c = c == 32 || c == 9 || c == 10 || c == 13
    letter c = c >= 65 && c <= 90 || c >= 97 && c <= 122 || c == 95
    digit c = c >= 48 && c <= 57
    word c = letter c || digit c || c == 45
    number c = digit c || c == 46 || c == 69 || c == 43 || c == 45
    advance p = go
      where go !i | i < n && p (byte i) = go (i+1)
                  | otherwise = i
    emit :: Arena.Arena s -> Int -> Int -> STE ScanError s ()
    emit arena !start !end = do
      void (Arena.append arena start)
      void (Arena.append arena (end-start))
      loop arena end
    loop :: Arena.Arena s -> Int -> STE ScanError s ()
    loop arena !i
      | i == n = pure ()
      | ws c = loop arena (advance ws (i+1))
      | c == 47 && i+1 < n && byte (i+1) == 42 = comment arena i (i+2)
      | c == 39 || c == 34 = quoted arena i c (i+1)
      | letter c || c == 33 = emit arena i (advance word (i+1))
      | digit c || c == 43 || c == 45 = emit arena i (advance number (i+1))
      | c == 35 || c == 64 = emit arena i (advance word (i+1))
      | c == 46 = emit arena i (advance (\x -> letter x || digit x) (i+1))
      | c `elem` [40,41,44,59,61,36,42,60,62] = emit arena i (i+1)
      | otherwise = throwSTE (Unexpected i c)
      where c = byte i
    comment :: Arena.Arena s -> Int -> Int -> STE ScanError s ()
    comment arena !start !i
      | i+1 >= n = throwSTE (Unterminated start)
      | byte i == 42 && byte (i+1) == 47 = loop arena (i+2)
      | otherwise = comment arena start (i+1)
    quoted :: Arena.Arena s -> Int -> Word8 -> Int -> STE ScanError s ()
    quoted arena !start !delimiter !i
      | i >= n = throwSTE (Unterminated start)
      | byte i == delimiter =
          if delimiter == 39 && i+1 < n && byte (i+1) == 39
          then quoted arena start delimiter (i+2)
          else emit arena start (i+1)
      | otherwise = quoted arena start delimiter (i+1)
