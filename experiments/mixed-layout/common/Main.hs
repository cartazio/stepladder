{-# LANGUAGE BangPatterns, MagicHash, UnboxedTuples, UnliftedFFITypes #-}
module Main where
import Control.Monad
import Data.Bits
import Data.Word (Word8)
import qualified Data.ByteString as BS
import GHC.Clock
import GHC.Exts hiding (build)
import GHC.IO (IO(..))
import GHC.Ptr (Ptr(..))
import GHC.Stats
import Probe (build)
import System.Environment
import System.Mem
import Types

foreign import ccall unsafe "inspect_rep"
  inspectRaw :: Addr# -> Addr# -> Int# -> Int# -> Int# -> Word# -> IO Int

inspect :: Any -> Any -> Int -> Int -> Int -> Word -> IO Int
inspect r tag (I# w) (I# h) (I# c) (W# x) = IO $ \s ->
  case anyToAddr# r s of
    (# t,p #) -> case anyToAddr# tag t of
      (# u,q #) -> case inspectRaw p q w h c x of IO k -> k u

data Box = Box Any
data Ring = Ring (SmallMutableArray# RealWorld Any)

tagFor :: Int -> Any
tagFor k | even k = unsafeCoerce# TagA
         | otherwise = unsafeCoerce# TagB

sample :: Int -> Int -> IO Box
sample (I# i) k@(I# n) =
  let !tag = tagFor k
      !child = Cell n
      !(W# x) = patternFor k
  in IO (\s -> case build i tag child x s of
    (# t, r #) -> (# t, Box r #))

patternFor :: Int -> Word
patternFor k = complement (fromIntegral k * 0x100000001)

check :: IO ()
check = do
  rows <- lines <$> readFile "shapes.txt"
  let shapes = [(i, read w, read h) | (i,[w,h]) <- zip [0..] (map words rows)]
  unless (length shapes == 79) (fail "bad shape fixture")
  -- Only the object retains its Cell between construction and the GC checks.
  held <- forM [0..255] $ \j -> forM shapes $ \(i,w,h) -> do
    let !k = 1000+79*j+i
    b <- sample i k
    pure (i,w,h,k,b)
  let verify = forM_ held $ mapM_ $ \(i,w,h,k,Box r) -> do
        let !tag = tagFor k
        rc <- inspect r tag w h k (patternFor k)
        unless (rc==0) (fail (show (i,w,h,k,rc)))
  verify
  performMinorGC >> verify
  performMajorGC >> verify
  performMajorGC >> verify
  putStrLn "PASS 79 shapes x 256 live objects x 4 inspections; two singleton types"

-- One dynamic dispatch per trace byte. The ring forces the result to escape
-- without keeping an entire synthetic CAD model or allocating list nodes.
replay :: Ring -> Ptr Word8 -> Int -> IO ()
replay (Ring a) (Ptr src) (I# len) = IO (go 0#)
  where
    go i s | isTrue# (i ==# len) = (# s, () #)
           | otherwise =
      let j = word2Int# (word8ToWord# (indexWord8OffAddr# src i))
          !tag = tagFor (I# i)
          !child = Cell i
      in case build j tag child (int2Word# i) s of
           (# t,r #) -> case writeSmallArray# a (andI# i 1023#) r t of
             u -> go (i +# 1#) u

bench :: FilePath -> Int -> IO ()
bench path n = do
  input <- BS.readFile path
  unless (BS.length input >= 1024 && BS.all (<79) input && n>0) (fail "invalid trace")
  enabled <- getRTSStatsEnabled
  unless enabled (fail "use +RTS -T")
  let !initTag = tagFor 0
  ring@(Ring a) <- IO (\s -> case newSmallArray# 1024# initTag s of
                         (# t,b #) -> (# t,Ring b #))
  BS.useAsCStringLen input $ \(Ptr addr,len) -> do
    performMajorGC
    r0 <- getRTSStats
    start <- getMonotonicTimeNSec
    replicateM_ n (replay ring (Ptr addr) len)
    stop <- getMonotonicTimeNSec
    r1 <- getRTSStats
    performMajorGC
    r2 <- getRTSStats
    rows <- lines <$> readFile "shapes.txt"
    forM_ [len-1024..len-1] $ \i@(I# ix) -> do
      Box r <- IO (\s -> case readSmallArray# a (andI# ix 1023#) s of
                          (# t,o #) -> (# t,Box o #))
      let !tag = tagFor i
          [w,h] = map read (words (rows !! fromIntegral (BS.index input i)))
      rc <- inspect r tag w h i (fromIntegral i)
      unless (rc == 0) (fail (show (i,rc)))
    print (n * len,stop-start,allocated_bytes r2 - allocated_bytes r0,
           gcs r1 - gcs r0,gc_elapsed_ns r1 - gc_elapsed_ns r0)

main :: IO ()
main = getArgs >>= \args -> case args of
  ["check"] -> check
  ["bench",path,n] -> bench path (read n)
  _ -> fail "check | bench TRACE REPEATS"
