{-# LANGUAGE BangPatterns, MagicHash, UnboxedTuples #-}
-- Whole-file lexical spans. Physical controls do not separate tokens.
module Stepladder.Internal.WholeLexer (scanSpansM#) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Unsafe as B
import Control.Monad.STE (STE)
import GHC.Exts (Int(I#), Int#)
import Stepladder.Internal.Incremental (logicalChunk)
import Stepladder.Internal.Scanner (ScanError(..))

-- Law: spans/offsets/errors equal scanning logicalChunk input. The common
-- path delivers the original backing store. Only a token with embedded
-- physical controls needs a normalized spelling for existing scalar readers;
-- controls between tokens never allocate a replacement input buffer.
{-# SPECIALIZE scanSpansM# ::
  ((# context, a, Int, B.ByteString, Int#, Int# #) -> STE e s a)
  -> context -> a -> B.ByteString -> STE e s (Either ScanError a) #-}
scanSpansM# :: Monad m
  => ((# context, a, Int, B.ByteString, Int#, Int# #) -> m a)
  -> context -> a -> B.ByteString -> m (Either ScanError a)
scanSpansM# consume context initial source = between 0 0 initial
  where
    !size = B.length source
    byte = B.unsafeIndex source
    control c = c < 32 || c == 127
    next !p | p < size && control (byte p) = next (p+1)
            | otherwise = p
    letter c = c >= 65 && c <= 90 || c >= 97 && c <= 122 || c == 95
    digit c = c >= 48 && c <= 57
    word c = letter c || digit c || c == 45
    number c = digit c || c == 46 || c == 69 || c == 43 || c == 45
    failure err = pure (Left err)

    between !physical !logical !acc
      | p == size = pure (Right acc)
      | c == 32 = between (p+1) (logical+1) acc
      | c == 47 =
          if q < size && byte q == 42
          then comment logical (q+1) (logical+2) acc
          else failure (Unexpected logical c)
      | c == 92 =
          if q < size && (byte q == 78 || byte q == 70) && r < size && byte r == 92
          then between (r+1) (logical+3) acc
          else failure (Unexpected logical c)
      | c == 39 || c == 34 = quoted logical p c (p+1) (logical+1) acc
      | letter c || c == 33 || c == 35 || c == 64 =
          run word False logical p (p+1) (p+1) (logical+1) acc
      | digit c || c == 43 || c == 45 =
          run number False logical p (p+1) (p+1) (logical+1) acc
      | c == 46 = run (\x -> letter x || digit x) True logical p (p+1) (p+1) (logical+1) acc
      | c == 40 || c == 41 || c == 44 || c == 59 || c == 61 || c == 36 || c == 42 || c == 60 || c == 62 =
          emit logical p (p+1) (p+1) (logical+1) acc
      | otherwise = failure (Unexpected logical c)
      where
        !p = next physical
        c = byte p
        q = next (p+1)
        r = next (q+1)

    -- end excludes trailing controls, so a newline following a word does not
    -- turn that word into a copied token. logical excludes all controls.
    run predicate enumeration !start !begin !physical !end !logical !acc
      | p < size && predicate (byte p) = run predicate enumeration start begin (p+1) (p+1) (logical+1) acc
      | enumeration && p < size && byte p == 46 = emit start begin (p+1) (p+1) (logical+1) acc
      | otherwise = emit start begin end p logical acc
      where !p = next physical

    emit !start !begin !end !following !logical !acc =
      if end-begin == logical-start
      then deliver source begin (end-begin)
      else let !token = logicalChunk (B.take (end-begin) (B.drop begin source))
           in deliver token 0 (B.length token)
      where
        deliver bytes (I# offset#) (I# count#) =
          consume (# context, acc, start, bytes, offset#, count# #) >>= between following logical

    comment !start !physical !logical !acc
      | p == size = failure (Unterminated start)
      | byte p == 42 && q < size && byte q == 47 = between (q+1) (logical+2) acc
      | otherwise = comment start (p+1) (logical+1) acc
      where !p = next physical; q = next (p+1)

    quoted !start !begin !delimiter !physical !logical !acc
      | p == size = failure (Unterminated start)
      | delimiter == 39 && byte p == 92 =
          let !width = escapeWidth p
              !following = skipGraphic width p
          in quoted start begin delimiter following (logical+width) acc
      | byte p == delimiter =
          if delimiter == 39 && q < size && byte q == 39
          then quoted start begin delimiter (q+1) (logical+2) acc
          else emit start begin (p+1) (p+1) (logical+1) acc
      | otherwise = quoted start begin delimiter (p+1) (logical+1) acc
      where !p = next physical; q = next (p+1)

    skipGraphic !count !p
      | count == 0 = p
      | otherwise = skipGraphic (count-1) (next p+1)
    escapeWidth p
      | q < size && byte q == 92 = 2
      | s < size && byte q == 83 && byte r == 92 = 4
      | s < size && byte s == 92 &&
          ((byte q == 80 && byte r >= 65 && byte r <= 73) ||
           (byte q == 88 && (byte r == 48 || byte r == 50 || byte r == 52))) = 4
      | r < size && byte r == 92 && (byte q == 78 || byte q == 70 || byte q == 88) = 3
      | otherwise = 1
      where q = next (p+1); r = next (q+1); s = next (r+1)
