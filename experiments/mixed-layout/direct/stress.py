from pathlib import Path
print(r'''{-# LANGUAGE RankNTypes, OverloadedStrings, TypeApplications #-}
module Main where
import qualified Layout as L
import qualified Slots as Q
import qualified Stepladder.Internal.EventDecoder as D
import Stepladder.Model.EventDecoder (decodeArgumentChunks)
import GHC.Exts (Any)
import Data.Primitive.SmallArray
import Control.Monad.Primitive (unsafeIOToPrim)
import Control.Monad (forM_, unless)
import System.Mem (performMajorGC,performMinorGC)
import Unsafe.Coerce (unsafeCoerce)
import Control.Exception (evaluate)

probe :: Int -> Int -> Int -> (forall s. Any -> D.Decoder s (Q.Open s))
      -> (a -> ([Int],[Word])) -> IO ()
probe i h w alloc observe = do
  let input = ["(",")"]
      decode n = decodeArgumentChunks (D.arguments 0 (do
        r <- alloc (unsafeCoerce True)
        D.effect (unsafeIOToPrim performMajorGC)
        forM_ [1..h] $ \j -> do
          x <- D.effect (newSmallArray 1 (n+j) >>= unsafeFreezeSmallArray)
          Q.writeRef r j (Q.small x)
          D.effect (unsafeIOToPrim performMinorGC)
        forM_ [1..w] $ \j -> do
          Q.writeWord r (h+j) (fromIntegral (n+j))
          D.effect (unsafeIOToPrim performMinorGC)
        Q.seal r)) input
      check n v = unless (observe v == ([n+j|j<-[1..h]], [fromIntegral (n+j)|j<-[1..w]]))
                    (fail ("bad shape " ++ show i))
  a <- either (fail . show) evaluate (decode (i*1000))
  b <- either (fail . show) evaluate (decode (i*1000+100))
  performMajorGC
  check (i*1000) a
  check (i*1000+100) b

child :: Q.Slot -> Int
child a = indexSmallArray (Q.fromSmall a) 0
main :: IO ()
main = do''')
for i,line in enumerate((Path(__file__).resolve().parent.parent/'shapes.txt').read_text().splitlines()):
    w,h=map(int,line.split())
    p=['p%d'%j for j in range(h)]
    x=['x%d'%j for j in range(w)]
    print('  probe %d %d %d L.fresh%d (\\(L.S%d _ %s) -> ([%s],[%s]))'%(i,h,w,i,i,' '.join(p+x),','.join('child '+a for a in p),','.join(x)))
print('  putStrLn "79 layouts: two fresh records each, major before writes, minor after each write, major before observation: passed"')
