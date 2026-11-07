{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE CPP #-}
-- Author: Carter Schonwald
-- Full typed schema load and disk save; verification is outside measured phases.
module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (unless)
#if !defined(CHUNKED_INPUT) || defined(TRACE_INPUT) || defined(BATCHED_INPUT)
import qualified Data.ByteString as B
#endif
import qualified Data.ByteString.Builder as Builder
import qualified Data.ByteString.Lazy as Lazy
#if defined(SLICED_INPUT) || defined(TRACE_INPUT) || defined(BATCHED_INPUT)
import Data.ByteString.Lazy.Internal (defaultChunkSize)
#endif
#ifdef TRACE_INPUT
import Data.IORef
import Data.Word (Word64)
import System.IO (Handle)
import System.IO.Unsafe (unsafeInterleaveIO)
#endif
import qualified Data.Map.Strict as Map
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Stats
import System.Directory (canonicalizePath, doesPathExist)
import System.Environment (getArgs)
import System.IO (IOMode(..), withBinaryFile)
import System.Mem (performGC)
#ifdef USE_MIXED
import qualified Stepladder.Mixed.Model as Model
#elif defined(USE_AP242)
import qualified Stepladder.AP242.Model as Model
#elif defined(USE_AP214)
import qualified Stepladder.AP214.Model as Model
#else
import qualified Stepladder.AP203.Model as Model
#endif

load :: FilePath -> IO Model.Model
#ifdef CHUNKED_INPUT
load path = withBinaryFile path ReadMode $ \handle -> do
#ifdef TRACE_INPUT
  readLog <- newIORef []
  chunks <- tracedChunks handle readLog
  model <- either (fail . show) pure (Model.readChunks chunks)
#else
  bytes <- Lazy.hGetContents handle
#ifdef PREFETCH_INPUT
  -- Control read/parse interleaving; file IO remains inside the load phase.
  _ <- evaluate (Lazy.length bytes)
#endif
#ifdef BATCHED_INPUT
  model <- either (fail . show) pure (Model.readChunks (prefetchChunks bytes))
#else
  model <- either (fail . show) pure (Model.readChunks (Lazy.toChunks bytes))
#endif
#endif
#else
load path = do
  bytes <- B.readFile path
#ifdef DIRECT_READER
  model <- either (fail . show) pure (Model.readBytesDirect bytes)
#elif defined(SLICED_INPUT)
  model <- either (fail . show) pure (Model.readChunks (slices bytes))
#else
  model <- either (fail . show) pure (Model.readChunks [bytes])
#endif
#endif
  -- Force the complete exchange and final entity map before closing the handle.
  -- Strict generated fields and packed arrays are built before insertion.
  _ <- evaluate (Map.size (snd model))
#ifdef TRACE_INPUT
  samples <- reverse <$> readIORef readLog
  putStrLn ("read_trace=" ++ show (path, defaultChunkSize, samples))
#endif
  pure model

#ifdef TRACE_INPUT
-- Diagnostic only: retain individual completed read durations and byte counts.
-- The caller owns the handle and forces the full parser before leaving its scope.
tracedChunks :: Handle -> IORef [(Int, Word64)] -> IO [B.ByteString]
tracedChunks handle readLog = unsafeInterleaveIO $ do
  start <- getMonotonicTimeNSec
  bytes <- B.hGetSome handle defaultChunkSize
  stop <- getMonotonicTimeNSec
  let !sample = (B.length bytes, stop - start)
  modifyIORef' readLog (sample :)
  if B.null bytes then pure [] else (bytes :) <$> tracedChunks handle readLog
#endif

#ifdef SLICED_INPUT
-- Isolate parser boundary costs while keeping the strict whole-file IO path.
slices :: B.ByteString -> [B.ByteString]
slices bytes
  | B.null bytes = []
  | otherwise = let (first, rest) = B.splitAt defaultChunkSize bytes
                in first : slices rest
#endif

#ifdef BATCHED_INPUT
-- Read one bounded batch before exposing its original chunks to the parser.
-- No payload concatenation; the next batch is demanded only after this one.
prefetchChunks :: Lazy.ByteString -> [B.ByteString]
prefetchChunks bytes
  | Lazy.null bytes = []
  | otherwise =
      let (batch, rest) = Lazy.splitAt (32 * fromIntegral defaultChunkSize) bytes
      in Lazy.length batch `seq` (Lazy.toChunks batch ++ prefetchChunks rest)
#endif

measure :: String -> IO a -> IO a
measure name action = do
  performGC
  before <- getRTSStats
  start <- getMonotonicTimeNSec
  !result <- action
  stop <- getMonotonicTimeNSec
  -- Attribute collections during the action, excluding the accounting GC below.
  completed <- getRTSStats
  -- Flush nursery allocation counters after stopping the phase clock.
  performGC
  after <- getRTSStats
  putStrLn (name ++ "_seconds=" ++ show (fromIntegral (stop - start) / 1e9 :: Double))
  putStrLn (name ++ "_gc_elapsed_ns=" ++ show (gc_elapsed_ns completed - gc_elapsed_ns before))
  putStrLn (name ++ "_gc_cpu_ns=" ++ show (gc_cpu_ns completed - gc_cpu_ns before))
  putStrLn (name ++ "_collections=" ++ show (gcs completed - gcs before))
  putStrLn (name ++ "_major_collections=" ++ show (major_gcs completed - major_gcs before))
  putStrLn (name ++ "_copied_bytes=" ++ show (copied_bytes completed - copied_bytes before))
  putStrLn (name ++ "_allocated_bytes=" ++ show (allocated_bytes after - allocated_bytes before))
  putStrLn (name ++ "_live_bytes_after_gc=" ++ show (gcdetails_live_bytes (gc after)))
  pure result

main :: IO ()
main = do
  arguments <- getArgs
  case arguments of
    ["--load-only", input] -> do
      enabled <- getRTSStatsEnabled
      unless enabled (fail "enable RTS counters with +RTS -T")
      putStrLn "measurement=full-typed-load-only; no save or verification reload"
      model <- measure "load" (load input)
      putStrLn ("entities=" ++ show (Map.size (snd model)))
    [input, output] -> do
      enabled <- getRTSStatsEnabled
      unless enabled (fail "enable RTS counters with +RTS -T")
      source <- canonicalizePath input
      target <- canonicalizePath output
      unless (source /= target) (fail "input and output must differ")
      exists <- doesPathExist output
      unless (not exists) (fail "measurement output must be a new file")
#ifdef USE_MIXED
#ifdef DIRECT_READER
      putStrLn "strategy=file-read/token-tape/direct-typed-AP214-plus-AP203/source-ID-map; save=Builder/file-close"
#else
      putStrLn "strategy=file-read/evented-typed-AP214-plus-AP203/source-ID-map; save=Builder/file-close"
#endif
#elif defined(USE_AP242)
#ifdef DIRECT_READER
      putStrLn "strategy=file-read/token-tape/direct-typed-AP242/source-ID-map; save=Builder/file-close"
#else
      putStrLn "strategy=file-read/evented-typed-AP242/source-ID-map; save=Builder/file-close"
#endif
#elif defined(USE_AP214)
#ifdef DIRECT_READER
      putStrLn "strategy=file-read/token-tape/direct-typed-AP214/source-ID-map; save=Builder/file-close"
#elif defined(TRACE_INPUT)
      putStrLn "strategy=timed-chunked-handle-read/evented-typed-AP214/source-ID-map; save=Builder/file-close"
#elif defined(PREFETCH_INPUT)
      putStrLn "strategy=prefetched-chunked-handle-read/evented-typed-AP214/source-ID-map; save=Builder/file-close"
#elif defined(BATCHED_INPUT)
      putStrLn "strategy=batch32-chunked-handle-read/evented-typed-AP214/source-ID-map; save=Builder/file-close"
#elif defined(CHUNKED_INPUT)
      putStrLn "strategy=chunked-handle-read/evented-typed-AP214/source-ID-map; save=Builder/file-close"
#elif defined(SLICED_INPUT)
      putStrLn "strategy=file-read/sliced-default-chunks/evented-typed-AP214/source-ID-map; save=Builder/file-close"
#else
      putStrLn "strategy=file-read/evented-typed-AP214/source-ID-map; save=Builder/file-close"
#endif
#else
      putStrLn "strategy=file-read/evented-typed-AP203/source-ID-map; save=Builder/file-close"
#endif
      model <- measure "load" ({-# SCC "load_phase" #-} load input)
      putStrLn ("entities=" ++ show (Map.size (snd model)))
      measure "save" ({-# SCC "save_phase" #-} withBinaryFile output WriteMode $ \handle ->
        Builder.hPutBuilder handle (Model.encode model))
      -- No disk durability flush is requested. Save includes handle close.
      ({-# SCC "verification_phase" #-} do
        restored <- load output
        actual <- Lazy.readFile output
        unless (Builder.toLazyByteString (Model.encode restored) == actual)
          (fail "saved model failed canonical reread/write comparison"))
      putStrLn "verification=canonical-reread-write-equal"
    _ -> fail "usage: stepladder-ap{203,214}-measure INPUT NEW_OUTPUT +RTS -T"
