{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE ScopedTypeVariables #-}
-- Author: Carter Schonwald
-- Mechanism experiment, NOT a STEP reader: recognize each input byte and emit
-- count/checksum contributions. All modes must produce the same final result.
module Main (main) where

import Control.DeepSeq (NFData(..), force)
import Control.Exception (evaluate)
import Control.Monad (unless, forM_)
import qualified Data.ByteString as B
import Data.Word (Word64)
import Foreign.StablePtr
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Stats
import System.Environment (getArgs)
import System.Exit (die)
import System.IO
import System.Mem (performMajorGC)
import Text.Printf (printf)
import Text.Read (readMaybe)
import qualified Text.ParserCombinators.Incremental.LeftBiasedLocal as P

data LazySummary = LazySummary Word64 Word64 deriving (Eq, Show)
data StrictSummary = StrictSummary !Word64 !Word64 deriving (Eq, Show)
instance Semigroup LazySummary where
  LazySummary n x <> LazySummary m y = LazySummary (n+m) (x+y)
instance Monoid LazySummary where mempty = LazySummary 0 0
instance NFData LazySummary where rnf (LazySummary n x) = rnf n `seq` rnf x
instance Semigroup StrictSummary where
  StrictSummary n x <> StrictSummary m y = StrictSummary (n+m) (x+y)
instance Monoid StrictSummary where mempty = StrictSummary 0 0
instance NFData StrictSummary where rnf value = value `seq` ()

data Consumption = Deferred | PrefixWHNF | PrefixNF deriving (Eq, Show)

parser :: Monoid a => (Word64 -> a) -> P.Parser B.ByteString a
parser singleton = P.concatMany (singleton . fromIntegral . B.head <$> P.anyToken)

consumeChunk :: (Monoid a, NFData a) => Consumption -> a -> P.Parser B.ByteString a
             -> B.ByteString -> IO (a, P.Parser B.ByteString a)
consumeChunk mode !acc current bytes = case mode of
  Deferred -> do
    next <- evaluate (P.feed bytes current)
    pure (acc, next)
  _ -> do
    let (piece, next) = P.resultPrefix (P.feed bytes current)
    combined <- evaluate (if mode == PrefixNF then force (acc <> piece) else acc <> piece)
    pure (combined, next)

finish :: (Monoid a, NFData a) => a -> P.Parser B.ByteString a -> IO a
finish acc current = case P.completeResults (P.feedEof current) of
  [(value, rest)] | B.null rest -> evaluate (force (acc <> value))
  _ -> die "missing/ambiguous result or unconsumed input"

load :: (Monoid a, NFData a) => Consumption -> (Word64 -> a) -> Int -> Handle -> IO a
load mode singleton limit handle = loop limit mempty (parser singleton)
  where
    loop !remaining !acc !current = do
      bytes <- B.hGetSome handle (min remaining 65536)
      if B.null bytes then finish acc current else do
        (updated, next) <- consumeChunk mode acc current bytes
        loop (remaining-B.length bytes) updated next

check :: IO ()
check = do
  let bytes = B.pack [0..255]
      expected = B.foldl' (\(n,x) b -> (n+1,x+fromIntegral b)) (0,0) bytes
  forM_ [Deferred,PrefixWHNF,PrefixNF] $ \mode ->
    forM_ [1,7,64,256] $ \size -> do
      let chunks = split size bytes
          run :: (Monoid a, NFData a) => (Word64 -> a) -> IO a
          run singleton = go mempty (parser singleton) chunks
          go :: (Monoid a, NFData a) => a -> P.Parser B.ByteString a -> [B.ByteString] -> IO a
          go acc current [] = finish acc current
          go acc current (chunk:rest) = do
            (nextAcc,next) <- consumeChunk mode acc current chunk
            go nextAcc next rest
      LazySummary n x <- run (LazySummary 1)
      StrictSummary m y <- run (StrictSummary 1)
      unless ((n,x) == expected && (m,y) == expected) (die "count/checksum disagreement")
  putStrLn "All evaluation modes agree on every byte value and four chunk sizes."
  where split size bytes | B.null bytes = []
                         | otherwise = let (prefix,rest) = B.splitAt size bytes
                                       in B.empty : prefix : split size rest

measure :: (NFData a, Show a) => IO a -> IO ()
measure action = do
  performMajorGC
  baseline <- getRTSStats
  start <- getMonotonicTimeNSec
  result <- action >>= evaluate . force
  end <- getMonotonicTimeNSec
  root <- newStablePtr result
  performMajorGC
  stats <- getRTSStats
  print =<< deRefStablePtr root
  printf "seconds=%.6f allocated_bytes=%d retained_bytes=%d\n"
    (fromIntegral (end-start)/1e9 :: Double)
    (allocated_bytes stats-allocated_bytes baseline)
    (toInteger (gcdetails_live_bytes (gc stats))-toInteger (gcdetails_live_bytes (gc baseline)))
  freeStablePtr root

main :: IO ()
main = do
  args <- getArgs
  case args of
    ["check"] -> check
    [storage, consumption, path, byteLimit] -> do
      enabled <- getRTSStatsEnabled
      unless enabled (die "Use +RTS -T -s")
      limit <- case readMaybe byteLimit of
        Just n | n >= 0 -> pure n
        _ -> die "byte limit must be a nonnegative Int"
      mode <- case consumption of
        "deferred" -> pure Deferred
        "whnf" -> pure PrefixWHNF
        "nf" -> pure PrefixNF
        _ -> die "consumption: deferred | whnf | nf"
      case storage of
        "lazy" -> measure (withBinaryFile path ReadMode (load mode (LazySummary 1) limit))
        "strict" -> measure (withBinaryFile path ReadMode (load mode (StrictSummary 1) limit))
        _ -> die "storage: lazy | strict"
    _ -> die "monoidal-output check | {lazy,strict} {deferred,whnf,nf} FILE BYTE_LIMIT +RTS -T -s"
