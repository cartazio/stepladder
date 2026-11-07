{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Lexical boundary scanner; grammar validation belongs to the interpreter.
-- Keeps two unboxed Ints per token plus bytes with physical controls removed.
-- String escape interpretation and numeric/keyword validity belong to the
-- grammar pass. No AST, identifier index, or schema validation is built here.
module Stepladder.Internal.Scanner (scan, TokenTape, tokenCount, tokenAt, tokenIsByte, tokenOffsetAt, tokensAdjacent, ScanError (..)) where

import qualified Stepladder.Internal.Arena as Arena
import Control.Monad (void)
import Control.Monad.STE
import qualified Data.ByteString as B
import qualified Data.ByteString.Unsafe as BU
import Data.Primitive.PrimArray
import Data.Word (Word8)

data ScanError = Unterminated !Int | Unexpected !Int !Word8 deriving (Eq, Show)
data TokenTape = TokenTape !B.ByteString !(PrimArray Int)

tokenCount :: TokenTape -> Int
tokenCount (TokenTape _ a) = sizeofPrimArray a `quot` 2

-- | Start in logical bytes, after physical control removal.
tokenOffsetAt :: TokenTape -> Int -> Maybe Int
tokenOffsetAt tape@(TokenTape _ spans) i
  | i < 0 || i >= tokenCount tape = Nothing
  | otherwise = Just (indexPrimArray spans (2*i))

tokenAt :: TokenTape -> Int -> Maybe B.ByteString
tokenAt tape@(TokenTape source a) i
  | i < 0 || i >= tokenCount tape = Nothing
  -- TokenTape is abstract: scan records only spans within its retained source.
  -- The public index check above is still required; slice clamping is not.
  | otherwise = Just (BU.unsafeTake (indexPrimArray a (2*i+1)) (BU.unsafeDrop (indexPrimArray a (2*i)) source))

-- | Recognise an entire one-byte token without constructing a ByteString slice.
-- Abstract tapes contain only valid source spans; check the public token index
-- before indexing either the span array or the retained bytes.
tokenIsByte :: TokenTape -> Int -> Word8 -> Bool
tokenIsByte tape@(TokenTape source spans) index expected
  | index < 0 || index >= tokenCount tape = False
  | indexPrimArray spans (2*index+1) /= 1 = False
  | otherwise = BU.unsafeIndex source (indexPrimArray spans (2*index)) == expected

-- | Whether a token touches its successor in the logical source. Physical
-- controls have already been removed; spaces, comments and print directives
-- still occupy a gap. This lets grammar tokens span several scanner spans
-- without admitting separators inside an indivisible special token.
tokensAdjacent :: TokenTape -> Int -> Bool
tokensAdjacent tape@(TokenTape _ spans) i
  | i < 0 || i >= tokenCount tape - 1 = False
  | otherwise = indexPrimArray spans (2*i) + indexPrimArray spans (2*i+1)
             == indexPrimArray spans (2*i+2)

scan :: B.ByteString -> Either ScanError TokenTape
scan source
  | not (B.any physicalControl source) = scanLogical source
  | otherwise = case scanLogical (B.filter (not . physicalControl) source) of
      Left (Unterminated offset) -> Left (Unterminated (physicalOffset offset))
      Left (Unexpected offset byte) -> Left (Unexpected (physicalOffset offset) byte)
      Right tape -> Right tape
  where
    -- Reconstruct offsets only on failure; successful loads need no offset map.
    physicalOffset target = go 0 0
      where
        go !physical !logical
          | physical == B.length source = physical
          | physicalControl (B.index source physical) = go (physical + 1) logical
          | logical == target = physical
          | otherwise = go (physical + 1) (logical + 1)

-- Physical controls are not token separators (Part 21, sections 5.2 and 5.6).
-- Escaped controls remain ordinary graphic bytes here and are decoded later.
physicalControl :: Word8 -> Bool
physicalControl byte = byte < 32 || byte == 127

scanLogical :: B.ByteString -> Either ScanError TokenTape
scanLogical source = TokenTape source <$> Arena.build (\arena -> loop arena 0)
  where
    !n = B.length source
    byte = B.index source
    ws c = c == 32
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
      | c == 92 && i+2 < n && (byte (i+1) == 78 || byte (i+1) == 70)
          && byte (i+2) == 92 = loop arena (i+3)
      | c == 47 && i+1 < n && byte (i+1) == 42 = comment arena i (i+2)
      | c == 39 || c == 34 = quoted arena i c (i+1)
      | letter c || c == 33 = emit arena i (advance word (i+1))
      | digit c || c == 43 || c == 45 = emit arena i (advance number (i+1))
      | c == 35 || c == 64 = emit arena i (advance word (i+1))
      | c == 46 =
          let end = advance (\x -> letter x || digit x) (i+1)
          in emit arena i (if end < n && byte end == 46 then end+1 else end)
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
      -- Consume whole directive introducers. Otherwise the terminating slash
      -- of one directive and the opening slash of the next look like an
      -- escaped slash, hiding a subsequent PAGE apostrophe payload.
      | delimiter == 39 && byte i == 92 && i+1 < n && byte (i+1) == 92 =
          quoted arena start delimiter (i+2)
      | delimiter == 39 && byte i == 92 && i+3 < n && byte (i+1) == 83
          && byte (i+2) == 92 = quoted arena start delimiter (i+4)
      | delimiter == 39 && byte i == 92 && i+3 < n && byte (i+3) == 92
          && ((byte (i+1) == 80 && byte (i+2) >= 65 && byte (i+2) <= 73)
              || (byte (i+1) == 88 && byte (i+2) `elem` [48,50,52])) =
          quoted arena start delimiter (i+4)
      | delimiter == 39 && byte i == 92 && i+2 < n && byte (i+2) == 92
          && byte (i+1) `elem` [78,70,88] = quoted arena start delimiter (i+3)
      | byte i == delimiter =
          if delimiter == 39 && i+1 < n && byte (i+1) == 39
          then quoted arena start delimiter (i+2)
          else emit arena start (i+1)
      | otherwise = quoted arena start delimiter (i+1)
