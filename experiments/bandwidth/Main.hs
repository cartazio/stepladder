{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Raw byte read and byte traversal baselines. OS caching is uncontrolled:
-- these are application measurements, not cold-disk or peak-DRAM claims.
module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (forM_)
import qualified Data.ByteString as B
import Data.Time.Clock (diffUTCTime, getCurrentTime)
import Data.Word (Word64)
import System.Environment (getArgs)
import System.Exit (die)
import Text.Printf (printf)

main :: IO ()
main = do
  args <- getArgs
  case args of
    [path] -> forM_ [1..3 :: Int] $ \trial -> do
      printf "trial %d\n" trial
      begin <- getCurrentTime
      source <- B.readFile path
      n <- evaluate (B.length source)
      readEnd <- getCurrentTime
      printf "raw read: %d bytes, %.6f s, %.2f MB/s\n" n
        (seconds begin readEnd) (rate n begin readEnd)
      scanBegin <- getCurrentTime
      checksum <- evaluate (B.foldl' (\ !acc x -> acc + fromIntegral x) (0 :: Word64) source)
      scanEnd <- getCurrentTime
      printf "byte sum: checksum %d, %.6f s, %.2f MB/s\n" checksum
        (seconds scanBegin scanEnd) (rate n scanBegin scanEnd)
    _ -> die "Usage: bandwidth-probe FILE.step"
  where
    seconds a b = realToFrac (diffUTCTime b a) :: Double
    rate n a b = fromIntegral n / 1000000 / seconds a b
