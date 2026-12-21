{-# LANGUAGE BangPatterns, ForeignFunctionInterface #-}
module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (unless, when)
import Control.Monad.Primitive (touch)
import qualified Data.ByteString as B
import qualified Data.ByteString.Builder as Builder
import Data.Primitive.ByteArray (sizeofByteArray)
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Stats
import qualified MappedFile
import Stepladder.Syntax.Slab (Slab(..), loadFile, encodeFile)
import Stepladder.Syntax.Slot (slotBits)
import System.Directory (doesPathExist)
import System.Environment (getArgs)
import System.IO (IOMode(WriteMode), hFlush, stdout, withBinaryFile)
import System.Mem (performGC)

foreign import ccall unsafe "gate" gate :: Int -> IO ()

load :: FilePath -> IO (Slab, Int, Int)
load input = do
  bytes <- MappedFile.readFile input
  (!slab, !entities) <- either fail pure (loadFile bytes)
  _ <- evaluate (sizeofByteArray (objectWords slab))
  _ <- evaluate (sizeofByteArray (bytePool slab))
  pure (slab, entities, B.length bytes)

main :: IO ()
main = do
  args <- getArgs
  (input, output) <- case args of
    ["--load-only", path] -> pure (path, Nothing)
    [path, target] -> do
      exists <- doesPathExist target
      when exists (fail "output must be a new file")
      pure (path, Just target)
    _ -> fail "usage: step-slab --load-only INPUT | INPUT NEW_OUTPUT; add +RTS -T"
  enabled <- getRTSStatsEnabled
  unless enabled (fail "enable RTS counters with +RTS -T")
  putStrLn "representation=packed-NaN-boxed-syntax-slab; input=mmap; schema-validation=none"
  hFlush stdout
  performGC
  before <- getRTSStats
  gate 1
  start <- getMonotonicTimeNSec
  (!slab, !entities, !inputBytes) <- load input
  stop <- getMonotonicTimeNSec
  gate 0
  completed <- getRTSStats
  performGC
  after <- getRTSStats
  let !seconds = fromIntegral (stop-start) / 1e9 :: Double
  putStrLn ("load_start_ns=" ++ show start)
  putStrLn ("load_stop_ns=" ++ show stop)
  putStrLn ("load_seconds=" ++ show seconds)
  putStrLn ("input_bytes=" ++ show inputBytes)
  putStrLn ("input_MB_per_second=" ++ show (fromIntegral inputBytes / seconds / 1e6))
  putStrLn ("entities=" ++ show entities)
  putStrLn ("slab_words=" ++ show (sizeofByteArray (objectWords slab) `quot` 8))
  putStrLn ("slab_bytes=" ++ show (sizeofByteArray (objectWords slab)))
  putStrLn ("pool_bytes=" ++ show (sizeofByteArray (bytePool slab)))
  putStrLn ("root_slot_bits=" ++ show (slotBits (rootSlot slab)))
  putStrLn ("load_allocated_bytes=" ++ show (allocated_bytes after - allocated_bytes before))
  putStrLn ("load_copied_bytes=" ++ show (copied_bytes completed - copied_bytes before))
  putStrLn ("load_gc_elapsed_ns=" ++ show (gc_elapsed_ns completed - gc_elapsed_ns before))
  putStrLn ("load_gc_cpu_ns=" ++ show (gc_cpu_ns completed - gc_cpu_ns before))
  putStrLn ("load_collections=" ++ show (gcs completed - gcs before))
  putStrLn ("load_major_collections=" ++ show (major_gcs completed - major_gcs before))
  putStrLn ("load_live_bytes_after_gc=" ++ show (gcdetails_live_bytes (gc after)))
  case output of
    Nothing -> pure ()
    Just path -> do
      saveStart <- getMonotonicTimeNSec
      builder <- either fail pure (encodeFile slab)
      withBinaryFile path WriteMode (\handle -> Builder.hPutBuilder handle builder)
      saveStop <- getMonotonicTimeNSec
      putStrLn ("save_seconds=" ++ show (fromIntegral (saveStop-saveStart) / 1e9 :: Double))
  -- Keep the packed result alive through the accounting GC, including load-only.
  touch slab
