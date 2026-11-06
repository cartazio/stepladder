{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- File IO is included in timings; verification is a separate exact comparison.
module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Data.ByteString as B
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Stats
import qualified Stepladder.Internal.Incremental as I
import qualified Stepladder.Internal.Scanner as S
import qualified Stepladder.Internal.DocumentStream as D
import qualified Stepladder.Internal.Structure as Structure
import System.Environment (getArgs)
import System.Exit (die)
import System.IO (Handle, IOMode (ReadMode), withBinaryFile)
import System.Mem (performMajorGC)
import Text.Printf (printf)
import Text.Read (readMaybe)

data Counts = Counts !Int !Int deriving Show

main :: IO ()
main = do
  args <- getArgs
  case args of
    [mode, path, sizeText] | Just size <- readMaybe sizeText, size > 0 ->
      case mode of
        "verify" -> verify path size
        "stream" -> measure $ withBinaryFile path ReadMode $ \handle ->
          stream count (Counts 0 0) handle size
        "drain" -> measure $ withBinaryFile path ReadMode $ \handle -> drain handle size 0
        "logical" -> measure $ withBinaryFile path ReadMode $ \handle -> logicalBytes handle size 0
        "document" -> measure $ withBinaryFile path ReadMode $ \handle -> do
          (document, counts) <- stream documentToken (D.initial, Counts 0 0) handle size
          either (die . show) pure (D.finish 0 document)
          pure counts
        "tape" -> measure $ do
          source <- B.readFile path
          tape <- either (die . show) pure (S.scan source)
          evaluate (S.tokenCount tape)
        _ -> usage
    _ -> usage
  where
    usage = die "Usage: stepladder-lexer-measure (verify|stream|document|drain|logical|tape) FILE CHUNK_BYTES +RTS -T -s"
    count (Counts tokens bytes) _ _ _ length' =
      pure $! Counts (tokens+1) (bytes + length')

documentToken :: (D.Document, Counts) -> Int -> B.ByteString -> Int -> Int -> IO (D.Document, Counts)
documentToken (document, counts) offset buffer start count = do
  result <- D.step event counts document offset buffer start count
  either (die . show) pure result
  where
    event (Counts entities atoms) item = pure $! case item of
      D.BeginEntity _ -> Counts (entities+1) atoms
      D.Parameter (Structure.Atom {}) -> Counts entities (atoms+1)
      _ -> Counts entities atoms
{-# INLINE documentToken #-}

measure :: Show a => IO a -> IO ()
measure action = do
  enabled <- getRTSStatsEnabled
  unless enabled (die "RTS statistics require +RTS -T")
  performMajorGC
  before <- getRTSStats
  start <- getMonotonicTimeNSec
  result <- action >>= evaluate
  end <- getMonotonicTimeNSec
  performMajorGC
  after <- getRTSStats
  print result
  printf "seconds=%.6f allocated_bytes=%d max_live_bytes=%d\n"
    (fromIntegral (end-start) / 1e9 :: Double)
    (allocated_bytes after - allocated_bytes before)
    (max_live_bytes after)

stream :: (a -> Int -> B.ByteString -> Int -> Int -> IO a) -> a -> Handle -> Int -> IO a
stream consume initial handle chunkSize = loop I.initial initial
  where
    loop lexer !acc = do
      bytes <- B.hGetSome handle chunkSize
      if B.null bytes
        then I.finishSpansM consume acc lexer >>= either (die . show) pure
        else do
          result <- I.feedSpansM consume acc lexer bytes
          (next, updated) <- either (die . show) pure result
          loop next updated
{-# INLINE stream #-}

drain :: Handle -> Int -> Int -> IO Int
drain handle chunkSize !total = do
  bytes <- B.hGetSome handle chunkSize
  if B.null bytes then pure total
  else drain handle chunkSize (total + B.length bytes)

-- Isolate physical-control filtering from lexical state and consumer costs.
logicalBytes :: Handle -> Int -> Int -> IO Int
logicalBytes handle chunkSize !total = do
  bytes <- B.hGetSome handle chunkSize
  if B.null bytes then pure total
  else do
    let graphic = I.logicalChunk bytes
    logicalBytes handle chunkSize (total + B.length graphic)

-- Exact token bytes AND logical offsets, not a checksum or only counts.
-- This intentionally retains the reference tape and is outside performance runs.
verify :: FilePath -> Int -> IO ()
verify path chunkSize = do
  source <- B.readFile path
  tape <- either (die . show) pure (S.scan source)
  let compareToken !index offset buffer start length' = do
        let spelling = B.take length' (B.drop start buffer)
        unless (S.tokenAt tape index == Just spelling
             && S.tokenOffsetAt tape index == Just offset) $
          die ("token mismatch at " ++ show index ++ ": " ++ show spelling)
        pure $! index+1
  count <- withBinaryFile path ReadMode $ \handle -> stream compareToken 0 handle chunkSize
  unless (count == S.tokenCount tape) (die "token count mismatch")
  printf "verified %d token spellings and offsets, chunk_bytes=%d\n" count chunkSize
