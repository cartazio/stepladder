{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Exact source labels, with machine-sized labels kept unboxed in consumers.
module Stepladder.Internal.Label (Label(..), fromIntegerLabel, labelInteger, decimalLabel, decimalLabelWith, decimalLabelCases) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Unsafe as B
import Data.Int (Int64)

data Label = SmallLabel {-# UNPACK #-} !Int64 | LargeLabel !Integer
  deriving (Eq, Show)

fromIntegerLabel :: Integer -> Label
fromIntegerLabel n
  | n >= 0 && n <= toInteger (maxBound :: Int64) = SmallLabel (fromInteger n)
  | otherwise = LargeLabel n

labelInteger :: Label -> Integer
labelInteger (SmallLabel n) = toInteger n
labelInteger (LargeLabel n) = n
{-# INLINE labelInteger #-}

-- Complete, nonempty unsigned decimal token. Check and accumulate in one pass;
-- promote only when the next digit would overflow, including leading-zero input.
decimalLabel :: B.ByteString -> Maybe Label
decimalLabel = decimalLabelWith Nothing Just

decimalLabelWith :: r -> (Label -> r) -> B.ByteString -> r
decimalLabelWith failure success = decimalLabelCases failure (success . SmallLabel) (success . LargeLabel)
{-# INLINE decimalLabelWith #-}

decimalLabelCases :: r -> (Int64 -> r) -> (Integer -> r) -> B.ByteString -> r
decimalLabelCases failure smallLabel largeLabel bytes
  | B.null bytes = failure
  | end <= 18 = short 0 0
  | otherwise = small 0 0
  where
    !end = B.length bytes
    -- At most eighteen digits fit in Int64. The length dispatch removes
    -- overflow checks from this loop. Every index starts at zero, increases
    -- by one, and is checked against end before the unchecked access.
    short !i !n
      | i == end = smallLabel n
      | otherwise = let b = B.unsafeIndex bytes i in
          if b < 48 || b > 57 then failure
          else short (i+1) (n*10+fromIntegral (b-48))
    small !i !n
      | i == end = smallLabel n
      | otherwise = let b = B.unsafeIndex bytes i in
          if b < 48 || b > 57 then failure else
            let d = fromIntegral (b - 48)
            in if n < 922337203685477580 || n == 922337203685477580 && d <= 7
               then small (i+1) (n*10+d)
               else large (i+1) (toInteger n*10+toInteger d)
    large !i !n
      | i == end = largeLabel n
      | otherwise = let b = B.unsafeIndex bytes i in
          if b < 48 || b > 57 then failure
          else large (i+1) (n*10+fromIntegral (b-48))
{-# INLINE decimalLabelCases #-}
