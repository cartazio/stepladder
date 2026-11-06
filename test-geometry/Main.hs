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
import qualified Data.Vector.Unboxed.Mutable as UM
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
  storage 8 (map Vec1 values) (\(Vec1 x) -> [castDoubleToWord64 x])
  storage 16 [Vec2 x y | x <- values, y <- values]
    (\(Vec2 x y) -> map castDoubleToWord64 [x,y])
  storage 24 [Vec3 x y z | x <- values, y <- values, z <- values]
    (\(Vec3 x y z) -> map castDoubleToWord64 [x,y,z])
  forM_ values $ \x -> do
    encoded [x] (encodePoint1 (Point1 x))
    encoded [x,negate x] (encodePoint2 (Point2 x (negate x)))
    encoded [x,negate x,0] (encodePoint3 (Point3 x (negate x) 0))
  let p = Point3 1 2 3
      q = Point3 4 8 16
  unless (p .+^ (q .-. p) == q && q .-^ (q .-. p) == p)
    (fail "affine coordinate operations differ")
  unless (Point1 2 .+^ (Point1 5 .-. Point1 2) == Point1 5
       && Point2 2 3 .+^ (Point2 5 7 .-. Point2 2 3) == Point2 5 7
       && Point1 5 .-^ Vec1 3 == Point1 2
       && Point2 5 7 .-^ Vec2 3 4 == Point2 2 3)
    (fail "lower-dimensional affine operations differ")
  putStrLn "Point1/2/3 and Vec1/2/3: packed layouts, slice offsets, bit preservation, affine operations and STEP builders passed"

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
  mutable <- U.thaw unboxed
  UM.move (UM.slice 1 3 mutable) (UM.slice 0 3 mutable)
  moved <- U.freeze mutable
  unless (map bits (U.toList moved) == take 1 expected ++ take 3 expected ++ drop 4 expected)
    (fail "overlapping unboxed move changed components")
  grown <- UM.grow mutable 2
  UM.set (UM.slice (length values) 2 grown) sample
  copied <- UM.new (UM.length grown)
  UM.copy copied grown
  frozen <- U.freeze copied
  unless (map bits (U.toList frozen) == map bits (U.toList moved) ++ replicate 2 (bits sample))
    (fail "unboxed grow, set or copy changed components")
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
