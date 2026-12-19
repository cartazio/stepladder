{-# LANGUAGE MagicHash #-}
-- x86_64, GHC 9.14.2, tables-next-to-code, non-profiling.
module Main where
import Control.Monad (forM_, unless)
import Data.Int (Int32)
import Data.List (nub)
import Data.Word (Word8, Word32)
import Foreign.C.String (peekCString)
import Foreign.Ptr (plusPtr)
import Foreign.Storable (peekByteOff)
import GHC.Exts (Int(I#))
import GHC.Ptr (Ptr(..))
import Tables (info, infoAt)

main :: IO ()
main = do
  rows <- lines <$> readFile "../shapes.txt"
  let ptrs = [Ptr (infoAt i) :: Ptr () | I# i <- [0..length rows-1]]
  unless (length rows == 79 && length (nub ptrs) == 79) (fail "shape count or duplicate table")
  forM_ (zip3 [0..] rows ptrs) $ \(idx@(I# i), row, p) -> do
    let [w,h] = map read (words row) :: [Word32]
    layout <- mapM (peekByteOff p) [-16,-12,-8,-4] :: IO [Word32]
    delta <- peekByteOff p (-24) :: IO Int32
    desc <- peekCString (plusPtr p (fromIntegral delta))
    entry <- mapM (peekByteOff p) [0..5] :: IO [Word8]
    unless (p == Ptr (info i) && layout == [h+1,w,1,0]
            && desc == "probe:Shapes.S" ++ show w ++ "H" ++ show h
            && entry == [0x48,0xff,0xc3,0xff,0x65,0]) $
      fail (show (idx,p,layout,desc,entry))
  putStrLn "79/79 distinct addresses, direct/vector equality, layout, description, entry bytes OK"
