{-# LANGUAGE BangPatterns, ForeignFunctionInterface #-}
module Main (main) where
import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Data.ByteString as B
import Data.Primitive.PrimArray (primArrayToList, sizeofPrimArray)
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Stats
import System.Environment (getArgs)
import System.Mem (performGC)
import TokenCount
foreign import ccall unsafe "gate" gate :: Int -> IO ()

main :: IO ()
main = do
  args <- getArgs
  case args of
    ["--load-only", path] -> measure path
    ["--string-census", path] -> do
      bytes <- B.readFile path
      result <- either (fail . show) pure (stringCensus [bytes])
      mapM_ (\(name,n) -> putStrLn (name ++ "=" ++ show n))
        (zip ["empty_strings", "plain_nonempty_strings", "other_nonempty_strings", "encoded_string_body_bytes"]
             (primArrayToList result))
    _ -> fail "usage: step-token-count --load-only|--string-census INPUT +RTS -T"

measure :: FilePath -> IO ()
measure path = do
  enabled <- getRTSStatsEnabled
  unless enabled (fail "enable RTS counters with +RTS -T")
  putStrLn "measurement=lexical-token-kinds; file-read; no scalar decoding or model"
  performGC
  before <- getRTSStats
  gate 1
  start <- getMonotonicTimeNSec
  bytes <- B.readFile path
  counts <- evaluate (countChunks [bytes]) >>= either (fail . show) pure
  _ <- evaluate (sizeofPrimArray counts)
  stop <- getMonotonicTimeNSec
  gate 0
  completed <- getRTSStats
  performGC
  after <- getRTSStats
  putStrLn ("load_start_ns=" ++ show start)
  putStrLn ("load_stop_ns=" ++ show stop)
  putStrLn ("load_seconds=" ++ show (fromIntegral (stop-start) / 1e9 :: Double))
  putStrLn ("load_gc_elapsed_ns=" ++ show (gc_elapsed_ns completed - gc_elapsed_ns before))
  putStrLn ("load_gc_cpu_ns=" ++ show (gc_cpu_ns completed - gc_cpu_ns before))
  putStrLn ("load_collections=" ++ show (gcs completed - gcs before))
  putStrLn ("load_major_collections=" ++ show (major_gcs completed - major_gcs before))
  putStrLn ("load_copied_bytes=" ++ show (copied_bytes completed - copied_bytes before))
  putStrLn ("load_allocated_bytes=" ++ show (allocated_bytes after - allocated_bytes before))
  putStrLn ("load_live_bytes_after_gc=" ++ show (gcdetails_live_bytes (gc after)))
  let values = primArrayToList counts
  putStrLn ("tokens=" ++ show (sum values))
  mapM_ (\(name,n) -> putStrLn ("tokens_" ++ name ++ "=" ++ show n)) (zip kindNames values)
