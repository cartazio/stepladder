-- Author: Carter Schonwald
module Main (main) where

import Control.DeepSeq (force)
import Control.Exception (bracket, evaluate)
import Control.Monad (unless)
import qualified Data.ByteString as B
import Data.Time.Clock
import Snapshot (readSnapshot)
import Stepladder.Reader (readCoreBytes)
import Stepladder.Core (coreStats)
import System.Environment (getArgs)
import System.Exit (die)
import System.Directory (getTemporaryDirectory, removeFile, doesFileExist)
import System.IO (openBinaryTempFile, hClose)
import System.Mem (performGC)

-- Return only a slice: the full ByteString must not be needed to own the pages.
snapshotSlice :: FilePath -> IO B.ByteString
snapshotSlice path = do
  bytes <- readSnapshot path
  evaluate (B.take 8193 (B.drop 4093 bytes))
{-# NOINLINE snapshotSlice #-}

checkOwnership :: IO ()
checkOwnership = do
  temporary <- getTemporaryDirectory
  bracket (openBinaryTempFile temporary "stepladder-snapshot")
    (\(path, _) -> do
      exists <- doesFileExist path
      if exists then removeFile path else pure ()) $ \(path, handle) -> do
      hClose handle
      empty <- readSnapshot path
      unless (B.null empty) (die "empty snapshot failed")
      let original = B.pack (take 32771 (cycle [0..255]))
          expected = B.take 8193 (B.drop 4093 original)
      B.writeFile path original
      slice <- snapshotSlice path
      B.writeFile path (B.replicate 19 42)
      performGC
      unless (slice == expected) (die "snapshot changed after source truncation")
      removeFile path
      performGC
      unless (slice == expected) (die "slice lost ownership after unlink and GC")
      putStrLn "snapshot ownership passed: empty, source overwrite/truncate, unlink, slice across GC"

main :: IO ()
main = do
  arguments <- getArgs
  case arguments of
    ["ownership"] -> checkOwnership
    ["check", path] -> do
      expected <- B.readFile path
      actual <- readSnapshot path
      unless (actual == expected) (die "snapshot bytes differ")
      putStrLn "snapshot byte equality passed"
    [mode, path] -> do
      acquire <- case mode of
        "anonymous" -> pure readSnapshot
        "bytestring" -> pure B.readFile
        _ -> die "mode: check, anonymous, bytestring"
      start <- getCurrentTime
      source <- acquire path
      acquired <- getCurrentTime
      core <- either (die . show) pure (readCoreBytes source)
      _ <- evaluate (force core)
      finished <- getCurrentTime
      print (coreStats core)
      putStrLn ("acquire: " ++ show (diffUTCTime acquired start))
      putStrLn ("parse + share + force: " ++ show (diffUTCTime finished acquired))
    _ -> die "snapshot-probe {check,anonymous,bytestring} FILE +RTS -s"
