module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Data.ByteString as B
import Data.Time.Clock (getCurrentTime, diffUTCTime)
import Fast
import Force
import Foreign.StablePtr
import GHC.Stats
import Scanner
import Stepladder
import System.Directory (getFileSize)
import System.Environment (getArgs)
import System.Exit (die)
import System.Mem (performMajorGC)
import Text.Printf (printf)

main :: IO ()
main = do
  enabled <- getRTSStatsEnabled
  unless enabled (die "Use +RTS -T -s")
  args <- getArgs
  case args of
    [path] -> do
      bytes <- getFileSize path
      performMajorGC
      baseline <- getRTSStats
      start <- getCurrentTime
      graph <- load path
      end <- getCurrentTime
      root <- newStablePtr graph
      performMajorGC
      stats <- getRTSStats
      retained <- deRefStablePtr root
      n <- evaluate (length (entities retained))
      let delta = toInteger (gcdetails_live_bytes (gc stats)) - toInteger (gcdetails_live_bytes (gc baseline))
          seconds = realToFrac (diffUTCTime end start) :: Double
      printf "input bytes: %d\ninstances: %d\nread + scan + interpret + full force: %.6f seconds\n" bytes n seconds
      printf "throughput: %.2f MB/s\n" (fromIntegral bytes/1000000/seconds)
      printf "live heap delta: %d bytes\nheap/input: %.3f\nbytes/instance: %.3f\n" delta
        (fromIntegral delta/fromIntegral bytes :: Double) (fromIntegral delta/fromIntegral n :: Double)
      printf "cumulative allocation during load: %d bytes\n" (allocated_bytes stats - allocated_bytes baseline)
      freeStablePtr root
    _ -> die "Usage: measure-probe FILE.step +RTS -T -s"

{-# NOINLINE load #-}
load :: FilePath -> IO StepFile
load path = do
  source <- B.readFile path
  tape <- either (die . show) pure (scan source)
  file <- either (die . show) pure (interpret tape)
  _ <- evaluate (forceFile file)
  pure file
