{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.DeepSeq (NFData, rnf)
import Control.Exception (evaluate)
import Control.Monad (forM_, unless, when)
import qualified Data.ByteString as B
import qualified Data.ByteString.Builder as Bytes
import qualified Data.ByteString.Lazy as Lazy
import Data.Bits (shiftL)
import qualified Data.Text.Encoding as T
import Data.List.NonEmpty (NonEmpty (..))
import Foreign.StablePtr (newStablePtr, deRefStablePtr, freeStablePtr)
import Force (forceFile)
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Stats
import Stepladder.Core (expand, share)
import qualified Stepladder.Types as Surface
import Stepladder.Codec (writeStep)
import Stepladder.Reader (readCoreBytes, readStepBytes)
import Stepladder.Internal.Core (encodeCoreUnchecked)
import System.Directory (doesPathExist, getFileSize)
import System.Environment (getArgs)
import System.Exit (die)
import System.IO (hFlush, stdout, withBinaryFile, IOMode (WriteMode))
import System.Mem (performMajorGC)
import Text.Printf (printf)

-- Timing excludes the boundary collections, but includes every forced result
-- and any collections triggered by the operation. Allocation is sampled after
-- GC so the RTS counter includes the final nursery; the result stays rooted.
measure :: NFData a => String -> IO a -> IO a
measure = measureWith rnf

measureWith :: (a -> ()) -> String -> IO a -> IO a
measureWith demand label action = do
  performMajorGC
  before <- getRTSStats
  begin <- getMonotonicTimeNSec
  value <- action
  _ <- evaluate (demand value)
  end <- getMonotonicTimeNSec
  root <- newStablePtr value
  performMajorGC
  after <- getRTSStats
  printf "%s: %.6f seconds; %d allocated bytes; %d live heap bytes\n" label
    (fromIntegral (end-begin)/1e9 :: Double)
    (allocated_bytes after - allocated_bytes before)
    (gcdetails_live_bytes (gc after))
  hFlush stdout
  retained <- deRefStablePtr root
  freeStablePtr root
  pure retained

main :: IO ()
main = do
  enabled <- getRTSStatsEnabled
  unless enabled (die "Use +RTS -T -s")
  args <- getArgs
  case args of
    "check" : paths -> do
      let huge = shiftL 1 80
          boundary = shiftL 1 63
          fields = [Surface.IntegerValue n | n <- [-huge,-boundary,0,boundary-1,huge]]
            ++ map Surface.RealValue ["0.", "1.2345678901"]
            ++ map Surface.StringValue ["", "é", "'\\", "\0\t\x7f\x10ffff", "long plain string"]
            ++ map Surface.Enumeration ["T", "LONG_ENUMERATION"]
            ++ map Surface.BinaryValue ["0", "0A", "31", "0ABCDEF123456"]
            ++ [Surface.Reference (Surface.EntityId huge), Surface.Omitted, Surface.Derived,
                Surface.Aggregate [], Surface.Typed "TYPE" (Surface.Aggregate [Surface.IntegerValue 1])]
          record = Surface.Record "ALL_VALUES" fields
          entity = Surface.Entity (Surface.EntityId 1) (record :| [Surface.Record "SECOND" []])
          specimen = Surface.StepFile [] (Surface.DataSection Nothing [entity] :| [])
      either (die . show) pure (share specimen) >>= check "generated scalar/packing boundaries"
      forM_ paths $ \path -> do
        source <- B.readFile path
        either (die . show) pure (readCoreBytes source) >>= check path
    ["direct", input, output] -> do
      exists <- doesPathExist output
      when exists (die "Output already exists; refusing to overwrite")
      core <- measure "load Core (excluded from save)" $ do
        source <- B.readFile input
        either (die . show) pure (readCoreBytes source)
      measure "direct builder and file close (OS cache; unchecked encoder)" $
        withBinaryFile output WriteMode (\handle -> Bytes.hPutBuilder handle (encodeCoreUnchecked core))
      equal <- measure "reload and structural equality (excluded from save)" $ do
        saved <- B.readFile output
        reparsed <- either (die . show) pure (readStepBytes saved)
        pure (reparsed == expand core)
      unless equal (die "Saved file changed document structure")
      putStrLn "direct saved document structural equality passed"
    [input, output] -> do
      exists <- doesPathExist output
      when exists (die "Output already exists; refusing to overwrite")
      core <- measure "load Core (excluded from save)" $ do
        bytes <- B.readFile input
        either (die . show) pure (readCoreBytes bytes)
      saveBegin <- getMonotonicTimeNSec
      document <- measureWith forceFile "expand Core" (pure (expand core))
      rendered <- measure "checked serialization" (either (die . show) pure (writeStep document))
      bytes <- measure "UTF-8 encoding" (pure (T.encodeUtf8 rendered))
      measure "write and close (OS cache; no durable flush)" (B.writeFile output bytes)
      saveEnd <- getMonotonicTimeNSec
      printf "save wall time including measurement GCs/logging: %.6f seconds\n"
        (fromIntegral (saveEnd-saveBegin)/1e9 :: Double)
      size <- getFileSize output
      printf "saved bytes: %d\n" size
      equal <- measure "reload and structural equality (excluded from save)" $ do
        saved <- B.readFile output
        reparsed <- either (die . show) pure (readStepBytes saved)
        pure (reparsed == document)
      unless equal (die "Saved file changed document structure")
      putStrLn "saved document structural equality passed"
    _ -> die "save-probe INPUT OUTPUT +RTS -T -s"
  where
    check label core = do
      expected <- either (die . show) pure (writeStep (expand core))
      let actual = Lazy.toStrict (Bytes.toLazyByteString (encodeCoreUnchecked core))
      unless (actual == T.encodeUtf8 expected) (die (label ++ ": checked-writer byte mismatch"))
      putStrLn (label ++ ": exact checked-writer byte agreement")
