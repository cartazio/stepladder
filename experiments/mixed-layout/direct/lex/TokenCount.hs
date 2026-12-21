{-# LANGUAGE BangPatterns, MagicHash, UnboxedTuples #-}
-- Lexical boundary census: no token objects, tape, decoded scalars or model.
module TokenCount (countChunks, kindNames, stringCensus) where
import Control.Monad (foldM)
import Control.Monad.STE
import Control.Monad.STE.Internal (STE(..), unSTE)
import qualified Data.ByteString as B
import Data.Primitive.PrimArray
import GHC.Exts (Int(I#), Int#)
import qualified Stepladder.Internal.Incremental as I
import Stepladder.Internal.Scanner (ScanError)

kindNames :: [String]
kindNames = ["word", "number", "string", "binary", "entity-label", "value-label",
             "enumeration", "open", "close", "comma", "semicolon", "equals",
             "omitted", "derived", "less", "greater"]

countChunks :: [B.ByteString] -> Either ScanError (PrimArray Int)
countChunks chunks = handleSTE id $ do
  counts <- newPrimArray 16
  setPrimArray counts 0 16 0
  let checked = either throwSTE pure
      feed (lexer, ()) bytes = I.feedSpansM# count counts () lexer bytes >>= checked
  (lexer, ()) <- foldM feed (I.initial, ()) chunks
  I.finishSpansM# count counts () lexer >>= checked
  unsafeFreezePrimArray counts

count :: (# MutablePrimArray s Int, (), Int, B.ByteString, Int#, Int# #)
      -> STE ScanError s ()
count (# counts, _, _, bytes, begin, _ #) = STE $ \state -> unSTE (do
  let !index = case B.index bytes (I# begin) of
        39 -> 2; 34 -> 3; 35 -> 4; 64 -> 5; 46 -> 6
        40 -> 7; 41 -> 8; 44 -> 9; 59 -> 10; 61 -> 11
        36 -> 12; 42 -> 13; 60 -> 14; 62 -> 15
        c | c >= 48 && c <= 57 || c == 43 || c == 45 -> 1
          | otherwise -> 0
  n <- readPrimArray counts index
  writePrimArray counts index (n + 1)) state

-- Separate diagnostic pass, never called by the timed token-kind counter.
-- (empty, nonempty plain ASCII, nonempty other, encoded body bytes).
stringCensus :: [B.ByteString] -> Either ScanError (PrimArray Int)
stringCensus chunks = handleSTE id $ do
  counts <- newPrimArray 4
  setPrimArray counts 0 4 0
  let checked = either throwSTE pure
      feed (lexer, ()) bytes = I.feedSpansM# stringCount counts () lexer bytes >>= checked
  (lexer, ()) <- foldM feed (I.initial, ()) chunks
  I.finishSpansM# stringCount counts () lexer >>= checked
  unsafeFreezePrimArray counts

stringCount :: (# MutablePrimArray s Int, (), Int, B.ByteString, Int#, Int# #)
            -> STE ScanError s ()
stringCount (# counts, _, _, bytes, begin, size #) = STE $ \state -> unSTE (do
  let start = I# begin; width = I# size
  if B.index bytes start /= 39 then pure () else do
    let body = B.take (width - 2) (B.drop (start + 1) bytes)
        index | width == 2 = 0
              | B.all (\c -> c >= 32 && c <= 126 && c /= 39 && c /= 92) body = 1
              | otherwise = 2
    n <- readPrimArray counts index
    writePrimArray counts index (n+1)
    total <- readPrimArray counts 3
    writePrimArray counts 3 (total + width - 2)) state
