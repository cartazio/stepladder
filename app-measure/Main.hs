{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Data.ByteString.Builder as Builder
import qualified Data.ByteString.Lazy as Lazy
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Stats
import System.Directory (doesPathExist, getFileSize)
import System.Environment (getArgs)
import System.IO (IOMode(..), withBinaryFile)
import System.Mem (performGC)
import Stepladder.Edition (Edition(..))
import qualified Stepladder.Schema as Model
import qualified Stepladder.Model.Instances as Instances

load :: Edition -> FilePath -> IO Model.Model
load edition path = withBinaryFile path ReadMode $ \handle -> do
  bytes <- Lazy.hGetContents handle
  model <- either (fail . show) pure (Model.readCompleteChunks edition (Lazy.toChunks bytes))
  _ <- evaluate (Instances.recordCount (snd model))
  pure model

measure :: String -> IO a -> IO a
measure label action = do
  performGC
  before <- getRTSStats
  start <- getMonotonicTimeNSec
  !value <- action
  stop <- getMonotonicTimeNSec
  performGC
  after <- getRTSStats
  putStrLn (label ++ "_seconds=" ++ show (fromIntegral (stop - start) / 1e9 :: Double))
  putStrLn (label ++ "_allocated_bytes=" ++ show (allocated_bytes after - allocated_bytes before))
  putStrLn (label ++ "_live_bytes_after_gc=" ++ show (gcdetails_live_bytes (gc after)))
  pure value

main :: IO ()
main = do
  enabled <- getRTSStatsEnabled
  unless enabled (fail "enable RTS counters with +RTS -T -s")
  arguments <- getArgs
  case arguments of
    [flavor,"--load-only",input] -> do
      edition <- parseEdition flavor
      size <- getFileSize input
      putStrLn ("input_bytes=" ++ show size)
      model <- measure "load" (load edition input)
      putStrLn ("accepted_entities=" ++ show (Instances.recordCount (snd model)))
      putStrLn "decode_rejected_entities=0"
      stats <- getRTSStats
      putStrLn ("max_live_bytes=" ++ show (max_live_bytes stats))
      putStrLn ("peak_heap_to_input_ratio=" ++ show
        (fromIntegral (max_live_bytes stats) / fromIntegral size :: Double))
    [flavor,input,output] -> do
      edition <- parseEdition flavor
      exists <- doesPathExist output
      unless (not exists) (fail "output must be a new file")
      model <- measure "load" (load edition input)
      let count = Instances.recordCount (snd model)
      putStrLn ("accepted_entities=" ++ show count)
      putStrLn "decode_rejected_entities=0"
      measure "save" $ do
        encoded <- either fail pure (Model.encode edition model)
        withBinaryFile output WriteMode $ \handle -> Builder.hPutBuilder handle encoded
      restored <- measure "reread" (load edition output)
      unless (Instances.recordCount (snd restored) == count) (fail "reread entity count differs")
      encoded <- either fail pure (Model.encode edition restored)
      actual <- Lazy.readFile output
      unless (Builder.toLazyByteString encoded == actual) (fail "canonical reread/write differs")
      putStrLn "verification=canonical-reread-write-equal"
    _ -> fail "usage: stepladder-measure EDITION --load-only INPUT | EDITION INPUT NEW_OUTPUT; +RTS -T -s"

parseEdition :: String -> IO Edition
parseEdition "AP203" = pure AP203
parseEdition "AP214" = pure AP214
parseEdition "AP242" = pure AP242
parseEdition _ = fail "edition must be AP203, AP214, or AP242"
