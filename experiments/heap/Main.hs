-- Author: Carter Schonwald
module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (unless)
import Data.Foldable (toList)
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import Data.Time.Clock (diffUTCTime, getCurrentTime)
import Foreign.StablePtr (newStablePtr, deRefStablePtr, freeStablePtr)
import GHC.Stats
import Stepladder
import System.Directory (getFileSize)
import System.Environment (getArgs)
import System.Exit (die)
import System.IO (hFlush, stdout)
import System.Mem (performMajorGC)
import Text.Printf (printf)

main :: IO ()
main = do
  enabled <- getRTSStatsEnabled
  unless enabled (die "Run with +RTS -T -s")
  args <- getArgs
  case args of
    [path] -> do
      bytes <- getFileSize path
      performMajorGC
      baseline <- getRTSStats
      putStrLn "parse and fully force (no writer, no second graph)..."
      hFlush stdout
      begin <- getCurrentTime
      graph <- loadForced path
      end <- getCurrentTime
      root <- newStablePtr graph
      performMajorGC
      measured <- getRTSStats
      -- The stable root makes liveness independent of optimiser scheduling.
      retained <- deRefStablePtr root
      count <- evaluate (length (entities retained))
      let live = gcdetails_live_bytes (gc measured)
          baseLive = gcdetails_live_bytes (gc baseline)
          delta = toInteger live - toInteger baseLive
          seconds = realToFrac (diffUTCTime end begin) :: Double
      printf "input bytes: %d\ninstances: %d\n" bytes count
      printf "read + parse + full force seconds: %.6f\n" seconds
      printf "baseline live bytes: %d\npost-GC live bytes: %d\n" baseLive live
      printf "live heap delta bytes: %d\n" delta
      printf "heap/input ratio: %.3f\nbytes/instance: %.3f\n"
        (fromIntegral delta / fromIntegral bytes :: Double)
        (fromIntegral delta / fromIntegral count :: Double)
      printf "cumulative allocated bytes during load: %d\n"
        (allocated_bytes measured - allocated_bytes baseline)
      freeStablePtr root
    _ -> die "Usage: heap-probe FILE.step +RTS -T -s"

-- Input is local to this function. No deliberate input root survives it.
{-# NOINLINE loadForced #-}
loadForced :: FilePath -> IO StepFile
loadForced path = do
  input <- TIO.readFile path
  file <- either (die . show) pure (parseStep path input)
  _ <- evaluate (forceFile file)
  pure file

forceFile :: StepFile -> ()
forceFile (StepFile hs ds) = forceList forceRecord hs `seq` forceList forceSection (toList ds)
  where
    forceSection (DataSection ps es) =
      maybe () (forceList forceValue) ps `seq` forceList forceEntity es
    forceEntity (Entity (EntityId i) rs) = i `seq` forceList forceRecord (toList rs)

forceRecord :: Record -> ()
forceRecord (Record name values) = T.length name `seq` forceList forceValue values

forceValue :: Value -> ()
forceValue (IntegerValue n) = n `seq` ()
forceValue (RealValue t) = T.length t `seq` ()
forceValue (StringValue t) = T.length t `seq` ()
forceValue (Enumeration t) = T.length t `seq` ()
forceValue (BinaryValue t) = T.length t `seq` ()
forceValue (Reference (EntityId i)) = i `seq` ()
forceValue (Aggregate xs) = forceList forceValue xs
forceValue (Typed name x) = T.length name `seq` forceValue x
forceValue Omitted = ()
forceValue Derived = ()

forceList :: (a -> ()) -> [a] -> ()
forceList f = foldr (\x rest -> f x `seq` rest) ()
