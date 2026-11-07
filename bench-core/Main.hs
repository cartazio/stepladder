module Main (main) where

import Control.DeepSeq (force)
import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Data.ByteString as Bytes
import qualified Data.ByteString.Builder as Builder
import GHC.Clock (getMonotonicTimeNSec)
import Foreign.StablePtr
import GHC.Stats
import GHC.Profiling (requestHeapCensus, stopHeapProfTimer)
import Stepladder.Core
import Stepladder.Reader
import qualified Stepladder.Reader.Stream as Stream
import System.Directory (getFileSize)
import System.Environment (getArgs)
import System.Exit (die)
import System.IO (hFlush, stdout, withBinaryFile, IOMode(ReadMode))
import System.Mem (performMajorGC)
import Text.Printf (printf)
import Text.Read (readMaybe)
import Input (inputChunks)

main :: IO ()
main = do
  statsEnabled <- getRTSStatsEnabled
  unless statsEnabled (die "Use +RTS -T -s")
  arguments <- getArgs
  case arguments of
    ["census", backend, path] | backend == "direct" || backend == "stream" -> do
      stopHeapProfTimer
      core <- loadCore backend path
      root <- newStablePtr core
      performMajorGC
      requestHeapCensus
      performMajorGC
      retained <- deRefStablePtr root
      print (coreStats retained)
      putStrLn "Requested final-model census with only the forced Core explicitly rooted."
      freeStablePtr root
    ["stream-sized", path, requestText, feedText]
      | Just request <- readMaybe requestText, Just feed <- readMaybe feedText,
        request > 0, feed > 0 -> withBinaryFile path ReadMode $ \handle -> do
          (next, report) <- inputChunks handle request feed
          putStrLn "strategy: instrumented file reads -> independent parser slices -> spans -> events -> CPS builder -> forced shared Core"
          measureLoad path (Stream.readCoreFrom next >>= either (die . show) (evaluate . force))
          report
    ["check", path] -> do
      direct <- loadCore "direct" path
      streamed <- loadCore "stream" path
      unless (coreStats direct == coreStats streamed &&
        Builder.toLazyByteString (encodeCore direct) == Builder.toLazyByteString (encodeCore streamed))
        (die "complete Core encoding or sharing mismatch")
      putStrLn "Complete encoded content, source identities, ordering and sharing counts agree."
    [path] -> measure "direct" path
    [backend, path] | backend == "direct" || backend == "stream" -> measure backend path
    _ -> die "Usage: stepladder-core-measure [direct|stream|check] FILE.step, or census (direct|stream) FILE.step +RTS -T -s"

measure :: String -> FilePath -> IO ()
measure backend path = measureLoad path (loadCore backend path)

measureLoad :: FilePath -> IO Core -> IO ()
measureLoad path load = do
      inputBytes <- getFileSize path
      performMajorGC
      baseline <- getRTSStats
      putStrLn "read, interpret, share and force core..."
      hFlush stdout
      start <- getMonotonicTimeNSec
      core <- load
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

{-# NOINLINE loadCore #-}
loadCore :: String -> FilePath -> IO Core
loadCore backend path = do
  core <- if backend == "stream" then
    withBinaryFile path ReadMode Stream.readCoreHandle >>= either (die . show) pure
    else do
      source <- Bytes.readFile path
      either (die . show) pure (readCoreBytes source)
  evaluate (force core)
