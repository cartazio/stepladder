{-# LANGUAGE BangPatterns #-}
-- | Decimal input for semantic REAL fields. The token grammar is deliberately
-- independent of document parsing: callers pass an already delimited token.
module Stepladder.Internal.Decimal (decodeReal, decodeRealText, decodeIntegralReal, RealError(..)) where

import qualified Data.ByteString as B
import Data.Bits (countLeadingZeros, countTrailingZeros)
import qualified Data.Text.Internal as Text
import qualified Data.Text.Array as TextArray
import Data.Primitive.PrimArray (PrimArray, primArrayFromList, indexPrimArray)
import Data.Word (Word8, Word64)
import Data.Int (Int64)
import GHC.Float (rationalToDouble)

-- | Offset of the first unexpected byte, or the input length for a missing
-- byte. No source buffer is retained by an error.
newtype RealError = RealError { realErrorOffset :: Int }
  deriving (Eq, Show)

-- | Read one complete STEP REAL token: @[+-]?[0-9]+\.[0-9]*(E[+-]?[0-9]+)?@.
-- Rounds to nearest binary64, ties to even, under the normal GHC floating-point
-- environment. Overflow yields infinity and underflow can yield signed zero;
-- finite representability is a separate check, not a lexical failure.
decodeReal :: B.ByteString -> Either RealError Double
decodeReal source = decodeBuffer source

-- | Parse UTF-8 Text in place. Error positions are byte offsets, matching
-- 'decodeReal', including when an invalid token contains non-ASCII characters.
decodeRealText :: Text.Text -> Either RealError Double
decodeRealText source = decodeBuffer source

-- | A REAL spelling for a NUMBER attribute narrowed to INTEGER. Keep the
-- conversion exact, including beyond binary64's consecutive-integer range.
-- Accumulate only the retained integer digits in Int64; discarded digits must
-- be zero. Exponents saturate before they can cause unbounded arithmetic.
decodeIntegralReal :: B.ByteString -> Maybe Int64
decodeIntegralReal source = do
  let (!negative, !start) = signAt 0
      !point = digitsEnd start
      !end = digitsEnd (point + 1)
  if point == start || not (at point 46) then Nothing else pure ()
  exponentValue <- if end == size then Just 0
    else if at end 69 then exponentAt (end + 1) else Nothing
  let !count = end - start - 1
      !power = exponentValue - toInteger (end - point - 1)
      !kept = fromInteger (max 0 (toInteger count + min 0 power)) :: Int
      !limit = if negative then minBound else negate (maxBound :: Int64)
      digits !offset !remaining !value
        | offset == end = Just value
        | offset == point = digits (offset + 1) remaining value
        | remaining <= 0 = if digit == 0 then digits (offset + 1) remaining value else Nothing
        | value < (limit + digit) `quot` 10 = Nothing
        | otherwise = digits (offset + 1) (remaining - 1) (value * 10 - digit)
        where digit = fromIntegral (B.index source offset - 48)
      scale !value !places
        | value == 0 || places <= 0 = Just value
        | places > 18 || value < limit `quot` 10 = Nothing
        | otherwise = scale (value * 10) (places - 1)
  value <- digits start kept 0 >>= \value -> scale value power
  pure (if negative then value else negate value)
  where
    !size = B.length source
    at offset byte = offset < size && B.index source offset == byte
    signAt offset
      | at offset 45 = (True, offset + 1)
      | at offset 43 = (False, offset + 1)
      | otherwise = (False, offset)
    digitsEnd !offset
      | offset < size && isDigit (B.index source offset) = digitsEnd (offset + 1)
      | otherwise = offset
    exponentAt offset =
      let (!negative, !start) = signAt offset
          !limit = toInteger size + 20
          go !position !value
            | position == size = if position == start then Nothing
                else Just (if negative then negate value else value)
            | isDigit byte = go (position + 1) (min limit (value * 10 + toInteger (byte - 48)))
            | otherwise = Nothing
            where byte = B.index source position
      in go start 0

-- Static buffer selection keeps indexing in the recursive scanner workers;
-- callers do not pass a byte-reading closure through the digit loops.
class RealBuffer buffer where
  bufferSize :: buffer -> Int
  bufferByte :: buffer -> Int -> Word8

instance RealBuffer B.ByteString where
  bufferSize = B.length
  bufferByte = B.index

instance RealBuffer Text.Text where
  bufferSize (Text.Text _ _ size) = size
  bufferByte (Text.Text bytes offset _) i = TextArray.unsafeIndex bytes (offset+i)

-- All accesses are guarded by token bounds below.
decodeBuffer :: RealBuffer buffer => buffer -> Either RealError Double
decodeBuffer source = do
  let (!negative, !start) = signAt 0
      !point = digitsEnd start
  if point == start then Left (RealError start) else pure ()
  if not (at point 46) then Left (RealError point) else pure ()
  let !end = digitsEnd (point + 1)
  exponentValue <- if end == size then Right 0
    else if at end 69 then exponentAt (end + 1)
    else Left (RealError end)
  let !decimalExponent = exponentValue - (end - point - 1)
      !magnitude = small start 0 0 point end decimalExponent
  pure (if negative then negate magnitude else magnitude)
  where
    !size = bufferSize source
    at offset byte = offset < size && bufferByte source offset == byte
    signAt offset
      | at offset 45 = (True, offset + 1)
      | at offset 43 = (False, offset + 1)
      | otherwise = (False, offset)
    digitsEnd !offset
      | offset < size && isDigit (bufferByte source offset) = digitsEnd (offset + 1)
      | otherwise = offset
    exponentAt offset =
      let (!negative, !start) = signAt offset
          -- A larger magnitude cannot be cancelled by this token's mantissa.
          -- Saturation avoids both Int overflow and enormous powers of ten.
          !limit = toInteger size + 400
          go !position !value
            | position == size = if position == start
                then Left (RealError position)
                else Right (if negative then negate value else value)
            | isDigit byte = go (position + 1)
                (min limit (value * 10 + toInteger (byte - 48)))
            | otherwise = Left (RealError position)
            where byte = bufferByte source position
      in fmap fromInteger (go start 0)

    -- Ordinary CAD significands stay in a machine word. Promote only when the
    -- next digit would overflow; neither token slicing nor decimal text copies
    -- are needed. Count significant digits to classify extreme exponents.
    small :: Int -> Word64 -> Int -> Int -> Int -> Int -> Double
    small !offset !coefficient !count !point !end !power
      | offset == end = scaleSmall coefficient count power
      | offset == point = small (offset + 1) coefficient count point end power
      | coefficient > (maxBound - digit) `quot` 10 =
          large offset (toInteger coefficient) count point end power
      | otherwise = small (offset + 1) (coefficient * 10 + digit)
          (count + fromEnum (coefficient /= 0 || digit /= 0)) point end power
      where digit = fromIntegral (bufferByte source offset - 48)
    large :: Int -> Integer -> Int -> Int -> Int -> Int -> Double
    large !offset !coefficient !count !point !end !power
      | offset == end = scaleExact coefficient count power
      | offset == point = large (offset + 1) coefficient count point end power
      | otherwise = large (offset + 1) (coefficient * 10 + digit)
          (count + 1) point end power
      where digit = toInteger (bufferByte source offset - 48)

isDigit :: Word8 -> Bool
isDigit byte = byte >= 48 && byte <= 57

-- Clinger's fast path: both operands are exact, so there is one rounding.
-- In particular, do not replace division by multiplication by a reciprocal.
-- A nonzero Word64 is exact when its significant bit span is at most 53:
-- 64 - leadingZeros - trailingZeros <= 53. This includes values above 2^53.
-- The scanner already forces these arguments. Keep that strictness at the
-- scaling boundary so its worker does not require boxed count/power arguments.
scaleSmall :: Word64 -> Int -> Int -> Double
scaleSmall !coefficient !count !power
  | power >= -22 && power <= 22
  , coefficient <= 9007199254740992
      || countLeadingZeros coefficient + countTrailingZeros coefficient >= 11 =
      if power < 0 then fromIntegral coefficient / indexPrimArray powers (-power)
      else fromIntegral coefficient * indexPrimArray powers power
  | otherwise = scaleExact (toInteger coefficient) count power

scaleExact :: Integer -> Int -> Int -> Double
scaleExact !coefficient !count !power
  | coefficient == 0 = 0
  | order > 309 = 1/0
  | order < -323 = 0
  | power >= 0 = fromInteger (coefficient * 10 ^ power)
  | otherwise = rationalToDouble coefficient (10 ^ negate power)
  where order = toInteger count + toInteger power

powers :: PrimArray Double
powers = primArrayFromList
  [ 1e0, 1e1, 1e2, 1e3, 1e4, 1e5, 1e6, 1e7, 1e8, 1e9, 1e10, 1e11
  , 1e12, 1e13, 1e14, 1e15, 1e16, 1e17, 1e18, 1e19, 1e20, 1e21, 1e22
  ]
