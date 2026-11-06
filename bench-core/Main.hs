module Main (main) where

import Control.DeepSeq (force)
import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Data.ByteString as Bytes
import GHC.Clock (getMonotonicTimeNSec)
import Foreign.StablePtr
import GHC.Stats
import Stepladder.Core
import Stepladder.Reader
import System.Directory (getFileSize)
import System.Environment (getArgs)
import System.Exit (die)
import System.IO (hFlush, stdout)
import System.Mem (performMajorGC)
import Text.Printf (printf)

main :: IO ()
main = do
  statsEnabled <- getRTSStatsEnabled
  unless statsEnabled (die "Use +RTS -T -s")
  arguments <- getArgs
  case arguments of
    [path] -> do
      inputBytes <- getFileSize path
      performMajorGC
      baseline <- getRTSStats
      putStrLn "read, interpret, share and force core..."
      hFlush stdout
      start <- getMonotonicTimeNSec
      core <- loadCore path
      finish <- getMonotonicTimeNSec
      loaded <- getRTSStats
      root <- newStablePtr core
      performMajorGC
      measured <- getRTSStats
      retained <- deRefStablePtr root
      let liveBytes = toInteger (gcdetails_live_bytes (gc measured)) - toInteger (gcdetails_live_bytes (gc baseline))
          seconds = fromIntegral (finish - start) / 1e9 :: Double
          statistics = coreStats retained
      print statistics
      printf "input bytes: %d\nread + interpret + share + force: %.6f seconds\n" inputBytes seconds
      printf "input throughput: %.3f MB/s\n" (fromIntegral inputBytes / seconds / 1e6 :: Double)
      printf "GC elapsed during load: %.6f seconds\nGC copied during load: %d bytes\n"
        (fromIntegral (gc_elapsed_ns loaded - gc_elapsed_ns baseline) / 1e9 :: Double)
        (copied_bytes loaded - copied_bytes baseline)
      printf "live heap delta: %d bytes\nheap/input: %.3f\nbytes/entity: %.3f\n" liveBytes
        (fromIntegral liveBytes/fromIntegral inputBytes :: Double)
        (fromIntegral liveBytes/fromIntegral (entityBindings statistics) :: Double)
      printf "cumulative allocation during load: %d bytes\n" (allocated_bytes measured - allocated_bytes baseline)
      freeStablePtr root
    _ -> die "Usage: stepladder-core-measure FILE.step +RTS -T -s"

{-# NOINLINE loadCore #-}
loadCore :: FilePath -> IO Core
loadCore path = do
  source <- Bytes.readFile path
  core <- either (die . show) pure (readCoreBytes source)
  evaluate (force core)
