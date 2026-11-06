{-# LANGUAGE ScopedTypeVariables #-}
{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.Monad (unless, forM_)
import Data.Bits (bit)
import Data.ByteString.Builder (Builder, toLazyByteString)
import qualified Data.ByteString.Lazy as B
import Data.Word (Word64)
import qualified Data.Vector.Storable as S
import qualified Data.Vector.Unboxed as U
import Foreign.Marshal.Array (allocaArray)
import Foreign.Storable (Storable(..))
import GHC.Float (castDoubleToWord64, castWord64ToDouble)
import Stepladder.Codec (parseStepValue)
import Stepladder.Geometry
import Stepladder.Numeric (decodeReal)
import Stepladder.Types (Value(..))
import qualified Data.Text.Encoding as T

main :: IO ()
main = do
  let bits = [0, bit 63, 1, 0x0010000000000000, 0x3ff0000000000000, 0x7fefffffffffffff]
      values = map castWord64ToDouble bits
  storage 8 (map Point1 values) (\(Point1 x) -> [castDoubleToWord64 x])
  storage 16 [Point2 x y | x <- values, y <- values]
    (\(Point2 x y) -> map castDoubleToWord64 [x,y])
  storage 24 [Point3 x y z | x <- values, y <- values, z <- values]
    (\(Point3 x y z) -> map castDoubleToWord64 [x,y,z])
  forM_ values $ \x -> do
    encoded [x] (encodePoint1 (Point1 x))
    encoded [x,negate x] (encodePoint2 (Point2 x (negate x)))
    encoded [x,negate x,0] (encodePoint3 (Point3 x (negate x) 0))
  let p = Point3 1 2 3
      q = Point3 4 8 16
  unless (p .+^ (q .-. p) == q && q .-^ (q .-. p) == p)
    (fail "affine coordinate operations differ")
  putStrLn "Point1/2/3: packed layouts, slice offsets, bit preservation, affine operations and STEP builders passed"

storage :: forall a. (Storable a, U.Unbox a) => Int -> [a] -> (a -> [Word64]) -> IO ()
storage _ [] _ = fail "empty coordinate test corpus"
storage bytes values@(sample:_) bits = do
  let storable = S.fromList values
      unboxed = U.fromList values
      expected = map bits values
  unless (sizeOf sample == bytes && alignment sample == alignment (0 :: Double))
    (fail "unexpected coordinate size or alignment")
  unless (map bits (S.toList storable) == expected && map bits (U.toList unboxed) == expected)
    (fail "packed coordinate storage changed bits")
  unless (map bits (S.toList (S.slice 1 3 storable)) == take 3 (drop 1 expected)
       && map bits (U.toList (U.slice 1 3 unboxed)) == take 3 (drop 1 expected))
    (fail "packed coordinate slice changed offsets")
  allocaArray (length values + 1) $ \pointer -> do
    forM_ (zip [1..] values) $ \(i, value) -> pokeElemOff pointer i value
    actual <- mapM (peekElemOff pointer) [1..length values]
    unless (map bits actual == expected) (fail "Storable coordinate stride changed bits")

encoded :: [Double] -> Builder -> IO ()
encoded expected builder =
  case parseStepValue "coordinate builder" (T.decodeUtf8 (B.toStrict (toLazyByteString builder))) of
    Right (Aggregate values) -> do
      actual <- mapM real values
      unless (map castDoubleToWord64 actual == map castDoubleToWord64 expected)
        (fail "coordinate builder changed components")
    result -> fail ("coordinate builder emitted invalid STEP: " ++ show result)
  where
    real (RealValue spelling) = either (fail . show) pure (decodeReal (T.encodeUtf8 spelling))
    real value = fail ("coordinate builder emitted non-real: " ++ show value)
