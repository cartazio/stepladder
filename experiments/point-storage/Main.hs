{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE PatternSynonyms #-}
module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (unless)
import Control.Monad.ST (runST)
import Data.Primitive.SmallArray
import Data.Primitive.PrimArray
import qualified Data.Vector.Storable as S
import qualified Data.Vector.Unboxed as U
import Foreign.StablePtr (newStablePtr, freeStablePtr, deRefStablePtr)
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Stats
import Stepladder.Geometry (Point3, pattern Point3)
import System.Environment (getArgs)
import System.Exit (die)
import System.Mem (performMajorGC)
import Text.Printf (printf)
import Text.Read (readMaybe)

-- Comparator only: the same three binary64 coordinates in a monomorphic
-- constructor. No production representation is changed by this experiment.
data FlatPoint = FlatPoint {-# UNPACK #-} !Double {-# UNPACK #-} !Double {-# UNPACK #-} !Double

main :: IO ()
main = do
  enabled <- getRTSStatsEnabled
  unless enabled (die "Use +RTS -T")
  args <- getArgs
  count <- case args of
    [text] | Just n <- readMaybe text, n > 0, n <= 10000000 -> pure n
    _ -> die "point-storage COUNT (1..10000000) +RTS -T"
  let n = fromIntegral count :: Double
      expected = n*(n-1)/2 - n/4
  putStrLn "Synthetic distinct coordinates; storage/build comparison, not STEP parsing."
  printf "points: %d; flat coordinate payload: %d bytes\n" count (24*count)
  measure "boxed linear points" expected (foldSmall pointSum)
    (evaluate (buildSmall count point))
  measure "boxed unpacked points" expected (foldSmall flatSum)
    (evaluate (buildSmall count flatPoint))
  measure "storable linear points" expected (S.foldl' (\a p -> a + pointSum p) 0)
    (evaluate (S.generate count point))
  measure "unboxed linear points" expected (U.foldl' (\a p -> a + pointSum p) 0)
    (evaluate (U.generate count point))
  measure "primitive doubles" expected sumCoordinates (evaluate (coordinates count))

point :: Int -> Point3
point i = let x = fromIntegral i in Point3 x (x+0.25) (-x-0.5)

flatPoint :: Int -> FlatPoint
flatPoint i = let x = fromIntegral i in FlatPoint x (x+0.25) (-x-0.5)

pointSum :: Point3 -> Double
pointSum (Point3 x y z) = x+y+z

flatSum :: FlatPoint -> Double
flatSum (FlatPoint x y z) = x+y+z

buildSmall :: Int -> (Int -> a) -> SmallArray a
buildSmall count make = runST $ do
  output <- newSmallArray count (make 0)
  let go !i
        | i == count = unsafeFreezeSmallArray output
        | otherwise = do
            let !value = make i
            writeSmallArray output i value
            go (i+1)
  go 0

foldSmall :: (a -> Double) -> SmallArray a -> Double
foldSmall value array = go 0 0
  where
    go !i !acc
      | i == sizeofSmallArray array = acc
      | otherwise = go (i+1) (acc + value (indexSmallArray array i))

coordinates :: Int -> PrimArray Double
coordinates count = runST $ do
  output <- newPrimArray (3*count)
  let go !i
        | i == count = unsafeFreezePrimArray output
        | otherwise = do
            let x = fromIntegral i
            writePrimArray output (3*i) x
            writePrimArray output (3*i+1) (x+0.25)
            writePrimArray output (3*i+2) (-x-0.5)
            go (i+1)
  go 0

sumCoordinates :: PrimArray Double -> Double
sumCoordinates array = go 0 0
  where
    go !i !acc
      | i == sizeofPrimArray array = acc
      | otherwise = go (i+3) (acc + (indexPrimArray array i
          + indexPrimArray array (i+1) + indexPrimArray array (i+2)))

measure :: String -> Double -> (a -> Double) -> IO a -> IO ()
measure label expected checksum build = do
  performMajorGC
  before <- getRTSStats
  begin <- getMonotonicTimeNSec
  value <- build
  actual <- evaluate (checksum value)
  end <- getMonotonicTimeNSec
  unless (actual == expected) (die (label ++ ": checksum mismatch"))
  root <- newStablePtr value
  performMajorGC
  after <- getRTSStats
  printf "%s: %.6f seconds; %d allocated bytes; %d additional live bytes\n" label
    (fromIntegral (end-begin)/1e9 :: Double)
    (allocated_bytes after - allocated_bytes before)
    (toInteger (gcdetails_live_bytes (gc after)) - toInteger (gcdetails_live_bytes (gc before)))
  retained <- deRefStablePtr root
  verified <- evaluate (checksum retained)
  unless (verified == expected) (die (label ++ ": retained checksum mismatch"))
  freeStablePtr root
{-# NOINLINE measure #-}
