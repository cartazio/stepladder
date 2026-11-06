-- Author: Carter Schonwald
{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.DeepSeq (force)
import Control.Exception (evaluate)
import Control.Monad (forM_, unless)
import qualified Data.ByteString as B
import qualified Data.Text.Encoding as T
import Data.Time.Clock (getCurrentTime, diffUTCTime)
import Mega (readMega)
import Atto (readAtto)
import Stepladder.Codec (parseStep, writeStep)
import Stepladder.Reader (readStepBytes, readCoreBytes)
import Stepladder.Core (share, expand, coreStats)
import System.Environment (getArgs)
import System.Exit (die)

main :: IO ()
main = do
  arguments <- getArgs
  case arguments of
    "check" : paths | not (null paths) -> checkRejections >> forM_ paths check
    [backend, path] -> do
      parser <- case backend of
        "core" -> pure (either (Left . show) Right . readCoreBytes)
        "mega" -> pure (withSharing readMega)
        "atto" -> pure (withSharing readAtto)
        "bytes" -> pure (withSharing (either (Left . show) Right . readStepBytes))
        "parsec" -> pure (withSharing (either (Left . show) Right . parseStep path . T.decodeLatin1))
        _ -> die "backend must be core, mega, atto, bytes, or parsec"
      start <- getCurrentTime
      source <- B.readFile path
      core <- either die pure (parser source)
      _ <- evaluate (force core)
      finish <- getCurrentTime
      print (coreStats core)
      putStrLn (backend ++ " read + parse + share + force: " ++ show (diffUTCTime finish start))
    _ -> die "parser-comparison check FILE... | {core,mega,atto,bytes,parsec} FILE +RTS -s"
  where
    withSharing parser source = parser source >>= either (Left . show) Right . share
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
        encoded <- either (die . show) pure (writeStep candidate)
        reparsed <- either die pure (parser (T.encodeUtf8 encoded))
        unless (reparsed == expected) (die (path ++ ": " ++ label ++ " roundtrip mismatch"))
        putStrLn (path ++ ": " ++ label ++ " AST equality and structural roundtrip passed")
