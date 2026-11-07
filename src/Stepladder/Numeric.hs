{-# LANGUAGE OverloadedStrings #-}
-- | Binary64 reading and formatting for semantic numeric fields. Encoding and checking
-- are separate: finite inputs produce STEP REAL literals; nonfinite inputs
-- retain their diagnostic NaN/Infinity spelling, which STEP cannot represent.
module Stepladder.Numeric (encodeReal, decodeReal, decodeRealText, RealError(..), isFiniteReal) where

import qualified Data.ByteString.Builder as Bytes
import qualified Data.ByteString.Builder.Prim as Prim
import Data.ByteString.Builder.Prim ((>$<), (>*<))
import Data.Int (Int32)
import Data.Word (Word64)
import Stepladder.Internal.Decimal (decodeReal, decodeRealText, RealError(..))
import Stepladder.Internal.Ryu.Double (d2s')
import Stepladder.Internal.Ryu.Arithmetic (NonNumbersAndZero(..))

isFiniteReal :: Double -> Bool
isFiniteReal value = not (isNaN value || isInfinite value)

-- | Emit the decimal significand directly, followed by a decimal point and
-- its base-ten exponent. The spelling need not match the source spelling;
-- reading a finite result with correct rounding recovers the original bits.
-- No intermediate String, Text or ByteString is constructed.
encodeReal :: Double -> Bytes.Builder
encodeReal = d2s' decimal special
  where
    sign negative = if negative then Bytes.char8 '-' else mempty
    decimal negative coefficient decimalExponent =
      Prim.primBounded decimalPrimitive (negative, (coefficient, decimalExponent))
    special value
      | mantissa_non_zero value = Bytes.byteString "NaN"
      | exponent_all_one value = sign (negative value) <> Bytes.byteString "Infinity"
      | otherwise = sign (negative value) <> Bytes.byteString "0."

-- One bounded buffer reservation for the entire finite decimal spelling.
-- The library combines the bounds of its existing integer and character writers.
decimalPrimitive :: Prim.BoundedPrim (Bool, (Word64, Int32))
decimalPrimitive = signPrimitive >*< (Prim.word64Dec >*< suffixPrimitive)
  where
    character value = const value >$< Prim.liftFixedToBounded Prim.char8
    signPrimitive = Prim.condB id (character '-') Prim.emptyB
    suffixPrimitive = (\power -> ((), power)) >$<
      (character '.' >*< Prim.condB (== 0) Prim.emptyB exponentPrimitive)
    exponentPrimitive = (\power -> ((), power)) >$<
      (character 'E' >*< Prim.int32Dec)
