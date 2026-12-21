{-# LANGUAGE BangPatterns, MagicHash, UnboxedTuples #-}
{-# LANGUAGE OverloadedStrings, ScopedTypeVariables #-}
module Stepladder.Internal.PDA.String (text, textValue) where

import Control.Monad.STE (STE, throwSTE)
import Control.Monad.Trans.State.Strict (StateT(..))
import qualified Data.ByteString as B
import qualified Data.ByteString.Unsafe as B
import Data.Bits ((.&.), shiftL)
import Data.Char (ord)
import Data.Word (Word8)
import GHC.Exts (Int(I#))
import Stepladder.Internal.CodePage (pageCharacter)
import Stepladder.Internal.PDA.Build
import qualified Stepladder.Internal.PDA.Spans as P
import qualified StructuralTree as T

textValue :: Node -> Build s P.TextValueSpan
textValue node = do
  absent <- startsWith 36 node
  if absent then symbol "$" node >> pure P.MissingTextSpan
  else do
    P.TextSpan start count <- text node
    pure (P.SuppliedTextSpan start count)

-- Decode once into copy-runs and packed UTF-8 emissions. There is no temporary
-- decoded Text, no per-string source owner, and no ordinal-to-owner table.
text :: forall s. Node -> Build s P.TextSpan
text node = StateT $ \ !state ->
  let !bytes = source state
      !limit = I# (T.offset# (end node))
      byte = B.unsafeIndex bytes
      initial = destination state
      bad :: forall a. Int -> String -> STE BuildError s a
      bad !at message = throwSTE (BuildError at (path (accessors node)) message)
      logical !p | p < limit && physical (byte p) = logical (p + 1)
                 | otherwise = p
      copy !first !last dst pending = case (first, last - first) of
        (I# a, I# n) -> P.reserveCopy (P.SourceOffset a) (P.ByteWidth n) dst pending
      scalar :: Int -> Int -> STE BuildError s Int
      scalar !at !cp
        | cp > 0x10ffff || (cp >= 0xd800 && cp <= 0xdfff) = bad at "Unicode scalar"
        | otherwise = pure cp
      hexDigit c
        | c >= 48 && c <= 57 = fromIntegral (c - 48)
        | c >= 65 && c <= 70 = fromIntegral (c - 55)
        | c >= 97 && c <= 102 = fromIntegral (c - 87)
        | otherwise = -1
      hex :: Int -> Int -> STE BuildError s (Int, Int)
      hex !width !at = digits width at 0
        where
          digits !left !position !acc
            | left == 0 = pure (position, acc)
            | p == limit = bad p "hexadecimal escape payload"
            | digit < 0 = bad p "hexadecimal escape digit"
            | otherwise = digits (left - 1) (p + 1) (16 * acc + digit)
            where !p = logical position; digit = hexDigit (byte p)
      expect :: Word8 -> Int -> STE BuildError s Int
      expect !wanted !position
        | p < limit && byte p == wanted = pure (p + 1)
        | otherwise = bad p "string escape delimiter"
        where !p = logical position
      -- A Unicode block is nonempty. X2 surrogate pairs decode to one scalar;
      -- X4 scalar validation rejects surrogate and out-of-range values.
      block :: Int -> Int -> Int -> Bool -> P.DestinationOffset -> P.SpanStack
            -> STE BuildError s (P.TextSpan, BuildState)
      block !width !at !page !seen dst pending
        | p < limit && byte p == 92 = do
            if seen then pure () else bad p "nonempty Unicode escape block"
            q <- expect 88 (p + 1)
            r <- expect 48 q
            following <- expect 92 r
            go following following page dst pending
        | otherwise = do
            (following, cp) <- hex width p
            if width == 4 && cp >= 0xd800 && cp <= 0xdbff then do
              (after, low) <- hex 4 following
              if low < 0xdc00 || low > 0xdfff then bad following "UTF-16 low surrogate"
              else case P.reserveUtf8 (0x10000 + (cp - 0xd800) * 1024 + low - 0xdc00) dst pending of
                (# next, updated #) -> block width after page True next updated
            else do
              valid <- scalar p cp
              case P.reserveUtf8 valid dst pending of
                (# next, updated #) -> block width following page True next updated
        where !p = logical at
      escape :: Int -> Int -> P.DestinationOffset -> P.SpanStack
             -> STE BuildError s (P.TextSpan, BuildState)
      escape !at !page dst pending
        | p == limit = bad p "string escape"
        | byte p == 92 = case P.reserveUtf8 92 dst pending of
            (# next, updated #) -> go (p + 1) (p + 1) page next updated
        | byte p == 78 || byte p == 70 = do
            following <- expect 92 (p + 1)
            go following following page dst pending
        | byte p == 80 =
            let q = logical (p + 1) in
            if q < limit && byte q >= 65 && byte q <= 73 then do
              following <- expect 92 (q + 1)
              go following following (fromIntegral (byte q - 64)) dst pending
            else bad q "ISO-8859 page A through I"
        | byte p == 83 = do
            following <- expect 92 (p + 1)
            let q = logical following
            if q < limit && byte q >= 32 && byte q <= 126
              then case pageCharacter page (fromIntegral (byte q)) of
                Nothing -> bad q "assigned ISO-8859 character"
                Just character -> case P.reserveUtf8 (ord character) dst pending of
                  (# next, updated #) -> go (q + 1) (q + 1) page next updated
              else bad q "ISO-8859 escape payload"
        | byte p == 88 =
            let q = logical (p + 1) in
            if q == limit then bad q "hexadecimal escape kind"
            else case byte q of
              92 -> do
                (following, cp) <- hex 2 (q + 1)
                case P.reserveUtf8 cp dst pending of
                  (# next, updated #) -> go following following page next updated
              50 -> do
                following <- expect 92 (q + 1)
                block 4 following page False dst pending
              52 -> do
                following <- expect 92 (q + 1)
                block 8 following page False dst pending
              _ -> bad q "X, X2 or X4 escape"
        | otherwise = bad p "known string escape"
        where !p = logical at
      -- Physical controls may split a UTF-8 spelling in the original mapping.
      -- Read logical bytes and emit once; never copy a control into the result.
      unicode :: Int -> STE BuildError s (Int, Int)
      unicode !at =
        let c = fromIntegral (byte at) :: Int
            continuation !left !position !acc !minimumScalar
              | left == 0 = do
                  if acc < minimumScalar then bad at "canonical UTF-8" else pure ()
                  valid <- scalar at acc
                  pure (position, valid)
              | p == limit || byte p < 128 || byte p >= 192 = bad p "UTF-8 continuation"
              | otherwise = continuation (left - 1) (p + 1)
                  ((acc `shiftL` 6) + (fromIntegral (byte p) .&. 63)) minimumScalar
              where !p = logical position
        in if c >= 0xc2 && c <= 0xdf then continuation (1 :: Int) (at + 1) (c .&. 31) 0x80
           else if c >= 0xe0 && c <= 0xef then continuation 2 (at + 1) (c .&. 15) 0x800
           else if c >= 0xf0 && c <= 0xf4 then continuation 3 (at + 1) (c .&. 7) 0x10000
           else bad at "UTF-8 leading byte"
      go :: Int -> Int -> Int -> P.DestinationOffset -> P.SpanStack
         -> STE BuildError s (P.TextSpan, BuildState)
      go !at !runStart !page dst pending
        | at == limit = bad at "closing string quote"
        | physical (byte at) = case copy runStart at dst pending of
            (# following, updated #) -> go (at + 1) (at + 1) page following updated
        | byte at == 39 = case copy runStart at dst pending of
            (# following, updated #) ->
              let q = logical (at + 1) in
              if q < limit && byte q == 39
                then case P.reserveUtf8 39 following updated of
                  (# next, more #) -> go (q + 1) (q + 1) page next more
                else case skipTrivia bytes limit (at + 1) of
                  Left err -> throwSTE err { errorPath = path (accessors node) }
                  Right after | after /= limit -> bad after "end of string value"
                  Right _ -> case I# (P.destinationOffset# following) - I# (P.destinationOffset# initial) of
                    I# width ->
                      let !value = P.TextSpan initial (P.ByteWidth width)
                          !finished = state { destination = following, spans = updated }
                      in pure (value, finished)
        | byte at == 92 = case copy runStart at dst pending of
            (# following, updated #) -> escape (at + 1) page following updated
        | byte at >= 128 = case copy runStart at dst pending of
            (# following, updated #) -> do
              (after, cp) <- unicode at
              case P.reserveUtf8 cp following updated of
                (# next, more #) -> go after after page next more
        | otherwise = go (at + 1) runStart page dst pending
  in case skipTrivia bytes limit (I# (T.offset# (begin node))) of
    Left err -> throwSTE err { errorPath = path (accessors node) }
    Right first | first < limit && byte first == 39 ->
      go (first + 1) (first + 1) 1 initial (spans state)
    Right first -> bad first "STRING"
