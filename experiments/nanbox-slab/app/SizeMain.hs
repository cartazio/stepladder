{-# LANGUAGE BangPatterns, ForeignFunctionInterface #-}
module Main (main) where

import Control.Monad (unless)
import Control.Monad.Primitive (touch)
import qualified Data.ByteString as B
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Stats
import qualified MappedFile
import Stepladder.Syntax.Slab (SlabSizing(..), sizeFile)
import System.Environment (getArgs)
import System.Mem (performGC)

foreign import ccall unsafe "gate" gate :: Int -> IO ()

main :: IO ()
main = do
  args <- getArgs
  input <- case args of
    ["--scan-only", path] -> pure path
    _ -> fail "usage: step-size --scan-only INPUT +RTS -T -s"
  enabled <- getRTSStatsEnabled
  unless enabled (fail "enable RTS counters with +RTS -T")
  performGC
  before <- getRTSStats
  gate 1
  start <- getMonotonicTimeNSec
  bytes <- MappedFile.readFile input
  let !inputBytes = B.length bytes
  mapped <- getMonotonicTimeNSec
  !sizing <- either fail pure (sizeFile bytes)
  stop <- getMonotonicTimeNSec
  gate 0
  completed <- getRTSStats
  performGC
  after <- getRTSStats
  let !seconds = fromIntegral (stop-mapped) / 1e9 :: Double
  putStrLn "kernel=Haskell-sizing; delimiter=table"
  putStrLn ("load_start_ns=" ++ show start)
  putStrLn ("load_stop_ns=" ++ show stop)
  putStrLn ("load_seconds=" ++ show (fromIntegral (stop-start) / 1e9 :: Double))
  putStrLn ("mmap_seconds=" ++ show (fromIntegral (mapped-start) / 1e9 :: Double))
  putStrLn ("scan_seconds=" ++ show seconds)
  putStrLn ("input_bytes=" ++ show inputBytes)
  putStrLn ("scan_MB_per_second=" ++ show (fromIntegral inputBytes / seconds / 1e6))
  putStrLn ("sized_slab_words=" ++ show (finalSlabWords sizing))
  putStrLn ("sized_peak_arena_words=" ++ show (peakArenaWords sizing))
  putStrLn ("load_allocated_bytes=" ++ show (allocated_bytes after - allocated_bytes before))
  putStrLn ("load_copied_bytes=" ++ show (copied_bytes completed - copied_bytes before))
  putStrLn ("load_gc_elapsed_ns=" ++ show (gc_elapsed_ns completed - gc_elapsed_ns before))
  putStrLn ("load_live_bytes_after_gc=" ++ show (gcdetails_live_bytes (gc after)))
  touch sizing
