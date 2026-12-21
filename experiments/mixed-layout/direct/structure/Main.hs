{-# LANGUAGE BangPatterns, CPP, ForeignFunctionInterface #-}
module Main where

import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Data.ByteString as B
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Stats
import System.Environment (getArgs)
import System.Mem (performGC)
import qualified MappedFile
#ifdef STRUCTURE_TREE
import StructuralTree
#else
import StructuralIndex
#endif

foreign import ccall unsafe "gate" gate :: Int -> IO ()

main :: IO ()
main = do
  ["--load-only", path] <- getArgs
  enabled <- getRTSStatsEnabled
  unless enabled (fail "RTS counters require +RTS -T")
#if defined(STRUCTURE_COUNT)
  putStrLn "measurement=structural-count; mmap; no scalar decoding or semantic model"
#elif defined(STRUCTURE_INTMAP)
  putStrLn "measurement=strict-structural-index-then-intmap; mmap; no scalar decoding or semantic model"
#elif defined(STRUCTURE_TREE)
  putStrLn "measurement=direct-nested-structural-tree; mmap; no scalar decoding or semantic model"
#else
  putStrLn "measurement=strict-structural-index; mmap; no scalar decoding or semantic model"
#endif
  performGC
  before <- getRTSStats
  gate 1
  start <- getMonotonicTimeNSec
  bytes <- MappedFile.readFile path
  !index <- evaluate (scan bytes) >>= either (fail . show) pure
  scanned <- getMonotonicTimeNSec
#ifdef STRUCTURE_INTMAP
  result <- evaluate (toKeyed index)
#else
  let result = index
#endif
  stop <- getMonotonicTimeNSec
  gate 0
  completed <- getRTSStats
  performGC
  after <- getRTSStats
  -- Using the whole result after GC keeps it alive for residency accounting.
  -- Strict/unlifted fields force all nodes before scan returns, not here.
#ifdef STRUCTURE_INTMAP
  observed <- evaluate (keyedFingerprint result)
  let expected = keyedChecksum result
      nGroups = keyedGroups result; nSeparators = keyedSeparators result; depth = keyedDepth result
#else
  observed <- evaluate (fingerprint result)
  let expected = positionChecksum result
      nGroups = groupCount result; nSeparators = separatorCount result; depth = maximumDepth result
#endif
  unless (observed == expected) (fail "index position checksum mismatch")
  putStrLn ("input_bytes=" ++ show (B.length bytes))
  putStrLn ("groups=" ++ show nGroups)
  putStrLn ("separators=" ++ show nSeparators)
  putStrLn ("maximum_depth=" ++ show depth)
  putStrLn ("position_checksum=" ++ show observed)
  putStrLn ("load_start_ns=" ++ show start)
  putStrLn ("load_stop_ns=" ++ show stop)
  putStrLn ("load_seconds=" ++ show (fromIntegral (stop-start) / 1e9 :: Double))
  putStrLn ("scan_seconds=" ++ show (fromIntegral (scanned-start) / 1e9 :: Double))
  putStrLn ("keyed_seconds=" ++ show (fromIntegral (stop-scanned) / 1e9 :: Double))
  putStrLn ("load_gc_elapsed_ns=" ++ show (gc_elapsed_ns completed - gc_elapsed_ns before))
  putStrLn ("load_gc_cpu_ns=" ++ show (gc_cpu_ns completed - gc_cpu_ns before))
  putStrLn ("load_collections=" ++ show (gcs completed - gcs before))
  putStrLn ("load_major_collections=" ++ show (major_gcs completed - major_gcs before))
  putStrLn ("load_copied_bytes=" ++ show (copied_bytes completed - copied_bytes before))
  putStrLn ("load_allocated_bytes=" ++ show (allocated_bytes after - allocated_bytes before))
  putStrLn ("load_live_bytes_after_gc=" ++ show (gcdetails_live_bytes (gc after)))
