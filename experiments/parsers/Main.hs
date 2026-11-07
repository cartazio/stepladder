-- Author: Carter Schonwald
{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.DeepSeq (force)
import Control.Exception (evaluate)
import Control.Monad (forM_, unless)
import qualified Data.ByteString as B
import qualified Data.Text.Encoding as T
import Foreign.StablePtr
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Stats
import System.Mem (performMajorGC)
import System.IO (withBinaryFile, IOMode(ReadMode))
import Text.Printf (printf)
import qualified Data.ByteString.Builder as Builder
import Mega (readMega)
import Atto (readAtto)
import Stepladder.Codec (parseStep, writeStep)
import Stepladder.Reader (readStepBytes, readCoreBytes)
import qualified Stepladder.Reader.Stream as Stream
import Stepladder.Core (Core, share, expand, coreStats, encodeCore)
import System.Environment (getArgs)
import System.Directory (getFileSize)
import System.Exit (die)

main :: IO ()
main = do
  arguments <- getArgs
  case arguments of
    "check" : paths | not (null paths) -> checkRejections >> forM_ paths check
    ["check-backend", backend, path] -> do
      expected <- load "core" path
      candidate <- load backend path
      unless (coreStats candidate == coreStats expected &&
        Builder.toLazyByteString (encodeCore candidate) == Builder.toLazyByteString (encodeCore expected))
        (die (backend ++ ": full encoding/sharing mismatch"))
      putStrLn (backend ++ ": complete content, identities, order and sharing counts agree")
    [backend, path] -> measure backend path
    _ -> die "parser-comparison check FILE... | {core,stream,mega,atto,bytes,parsec} FILE +RTS -T -s"
  where
    checkRejections = forM_
      ["#0=A();", "#1=A(. T .);", "#1=A(.!A.);", "#1=A(.T/*x*/.);"
      ,"#1=A(1E2);", "#1=A(1.E);", "#1=A((1,));", "#1=A(A());"
      ,"#1=A('unterminated);", "#1=A(\"18\");", "#1=A('\\X4\\00110000\\X0\\');"] $ \body ->
        forM_ [("Megaparsec", readMega), ("Attoparsec", readAtto)] $ \(label, parser) ->
         case parser ("ISO-10303-21;HEADER;ENDSEC;DATA;" <> body <> "ENDSEC;END-ISO-10303-21;") of
          Left _ -> pure ()
          Right _ -> die (label ++ " accepted malformed input: " ++ show body)
    check path = do
      source <- B.readFile path
      expected <- either (die . show) pure (parseStep path (T.decodeLatin1 source))
      direct <- either (die . show) pure (readCoreBytes source)
      unless (expand direct == expected) (die (path ++ ": direct Core mismatch"))
      forM_ [("Megaparsec", readMega), ("Attoparsec", readAtto)] $ \(label, parser) -> do
        candidate <- either die pure (parser source)
        unless (candidate == expected) (die (path ++ ": " ++ label ++ " AST mismatch"))
        let encoded = writeStep candidate
        reparsed <- either die pure (parser (T.encodeUtf8 encoded))
        unless (reparsed == expected) (die (path ++ ": " ++ label ++ " roundtrip mismatch"))
        putStrLn (path ++ ": " ++ label ++ " AST equality and structural roundtrip passed")

load :: String -> FilePath -> IO Core
load backend path = do
  result <- if backend == "stream" then
    fmap (either (Left . show) Right) (withBinaryFile path ReadMode Stream.readCoreHandle)
    else do
      source <- B.readFile path
      pure $ case backend of
        "core" -> either (Left . show) Right (readCoreBytes source)
        "mega" -> withSharing readMega source
        "atto" -> withSharing readAtto source
        "bytes" -> withSharing (either (Left . show) Right . readStepBytes) source
        "parsec" -> withSharing (either (Left . show) Right . parseStep path . T.decodeLatin1) source
        _ -> Left "backend must be core, stream, mega, atto, bytes, or parsec"
  either die (evaluate . force) result
  where withSharing parser source = parser source >>= either (Left . show) Right . share
{-# NOINLINE load #-}

strategy :: String -> String
strategy backend = case backend of
  "core" -> "Whole-file bytes -> token tape -> direct Core occurrence tables"
  "stream" -> "Input chunks -> incremental lexical spans -> structural/path events -> construction stack and Core occurrence tables"
  "bytes" -> "Whole-file bytes -> token tape -> recursive surface AST -> packed Core"
  "mega" -> "Whole-file bytes -> Megaparsec grammar -> recursive surface AST -> packed Core"
  "atto" -> "Whole-file bytes -> Attoparsec grammar -> recursive surface AST -> packed Core"
  "parsec" -> "Whole-file bytes -> Latin1 Text -> Parsec grammar -> recursive surface AST -> packed Core"
  _ -> "Unknown backend (load rejects it)"

measure :: String -> FilePath -> IO ()
measure backend path = do
  enabled <- getRTSStatsEnabled
  unless enabled (die "Use +RTS -T -s")
  inputBytes <- getFileSize path
  putStrLn ("input: " ++ path ++ " (" ++ show inputBytes ++ " bytes)")
  putStrLn ("strategy: " ++ strategy backend)
  putStrLn "result: complete fully forced generic packed STEP Core; no schema-specialized CAD construction or rendering"
  putStrLn "timed work: file read, parsing, model construction and forcing; excludes final retention GC"
  performMajorGC
  baseline <- getRTSStats
  start <- getMonotonicTimeNSec
  core <- load backend path
  end <- getMonotonicTimeNSec
  loaded <- getRTSStats
  root <- newStablePtr core
  performMajorGC
  retained <- getRTSStats
  print . coreStats =<< deRefStablePtr root
  printf "%s seconds=%.6f allocated_bytes=%d retained_bytes=%d gc_seconds=%.6f\n" backend
    (fromIntegral (end-start)/1e9 :: Double)
    (allocated_bytes retained-allocated_bytes baseline)
    (toInteger (gcdetails_live_bytes (gc retained))-toInteger (gcdetails_live_bytes (gc baseline)))
    (fromIntegral (gc_elapsed_ns loaded-gc_elapsed_ns baseline)/1e9 :: Double)
  freeStablePtr root
