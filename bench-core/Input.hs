{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
module Input (inputChunks) where

import qualified Data.ByteString as B
import qualified Data.Map.Strict as M
import Data.IORef
import Data.Word (Word64)
import GHC.Clock (getMonotonicTimeNSec)
import System.IO (Handle)

data Stats = Stats !Int !Int !Word64 !Word64 !(M.Map Int Int)

-- Instrument read calls, while independently slicing buffers for the parser.
-- These are application-level reads, not physical storage requests.
inputChunks :: Handle -> Int -> Int -> IO (IO (Maybe B.ByteString), IO ())
inputChunks handle requestSize feedSize
  | requestSize <= 0 || feedSize <= 0 = fail "input and feed sizes must be positive"
  | otherwise = do
      remaining <- newIORef B.empty
      statistics <- newIORef (Stats 0 0 0 0 M.empty)
      let takeSlice bytes = do
            let (front, rest) = B.splitAt feedSize bytes
            writeIORef remaining rest
            pure (Just front)
          next = do
            buffered <- readIORef remaining
            if not (B.null buffered) then takeSlice buffered else do
              start <- getMonotonicTimeNSec
              bytes <- B.hGetSome handle requestSize
              end <- getMonotonicTimeNSec
              let !count = B.length bytes
                  !elapsed = end - start
              modifyIORef' statistics $ \(Stats calls total duration longest sizes) ->
                Stats (calls+1) (total+count) (duration+elapsed) (max longest elapsed)
                  (M.insertWith (+) count 1 sizes)
              if B.null bytes then pure Nothing else takeSlice bytes
          report = do
            Stats calls total duration longest sizes <- readIORef statistics
            putStrLn ("input_request_bytes=" ++ show requestSize ++ " parser_feed_bytes=" ++ show feedSize)
            putStrLn ("read_calls_including_eof=" ++ show calls ++ " returned_bytes=" ++ show total)
            putStrLn ("read_elapsed_ns=" ++ show duration ++ " longest_read_ns=" ++ show longest)
            putStrLn ("returned_size_counts=" ++ show (M.toAscList sizes))
      pure (next, report)
