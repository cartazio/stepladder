{-# LANGUAGE CPP #-}
#include "MachDeps.h"
#if WORD_SIZE_IN_BITS != 64
#error stepladder requires a 64-bit host
#endif

-- | Bit-level counterpart of NanBoxModel.agda. An offset counts slab words,
-- not bytes. The slab owns bounds checks, placement and object lifetimes.
module Stepladder.Syntax.Slot
  ( WordOffset(..), SlotWord(..)
  , packHeader, unpackHeader, intHeader
  , realSlot, smallIntSlot, fitsSmall, refSlot, intBoxSlot, missingSlot, derivedSlot
  , asReal, asSmallInt, asRef, asIntBox, decodeIntBox, validSlot
  ) where

import Data.Bits ((.&.), (.|.), shiftL, shiftR)
import Data.Int (Int64)
import Data.Word (Word8, Word64)
import GHC.Float (castDoubleToWord64, castWord64ToDouble)

newtype WordOffset = WordOffset { wordOffset :: Int }
  deriving (Eq, Ord, Show)

newtype SlotWord = SlotWord { slotBits :: Word64 }
  deriving (Eq, Show)

-- The low octet is the kind; the upper 56 bits are a kind-interpreted count.
-- Slab nodes count payload words; inline atom kinds count payload bytes.
packHeader :: Word8 -> Int -> Either String Word64
packHeader kind count
  | count < 0 || count > 0x00ffffffffffffff = Left "payload count outside unsigned 56 bits"
  | otherwise = Right (fromIntegral count `shiftL` 8 .|. fromIntegral kind)

unpackHeader :: Word64 -> (Word8, Int)
unpackHeader w = (fromIntegral w, fromIntegral (w `shiftR` 8))

intHeader :: Word64
intHeader = 0x105

-- A binary64 encoding with the sign bit removed exceeds +infinity precisely
-- when the exponent is all ones and the fraction is nonzero.
numericBits :: Word64 -> Bool
numericBits w = w .&. 0x7fffffffffffffff <= 0x7ff0000000000000

realSlot :: Double -> Either String SlotWord
realSlot x
  | numericBits w = Right (SlotWord w)
  | otherwise = Left "NaN is not a numeric slot"
  where w = castDoubleToWord64 x

asReal :: SlotWord -> Maybe Double
asReal (SlotWord w)
  | numericBits w = Just (castWord64ToDouble w)
  | otherwise = Nothing

payloadMask, refTag, smallIntTag, intBoxTag :: Word64
payloadMask = 0x0000ffffffffffff
refTag      = 0x7ff9000000000000
smallIntTag = 0x7ffa000000000000
intBoxTag   = 0x7ffd000000000000

missingSlot, derivedSlot :: SlotWord
missingSlot = SlotWord 0x7ffb000000000000
derivedSlot = SlotWord 0x7ffc000000000000

prefix :: Word64 -> Word64
prefix w = w .&. 0xffff000000000000

signExtend :: Word64 -> Int64
signExtend w = fromIntegral (w `shiftL` 16) `shiftR` 16

fitsSmall :: Int64 -> Bool
fitsSmall i = signExtend (fromIntegral i) == i

-- Nothing requests a two-word integer object, never a truncated integer.
smallIntSlot :: Int64 -> Maybe SlotWord
smallIntSlot i
  | fitsSmall i = Just (SlotWord (smallIntTag .|. (fromIntegral i .&. payloadMask)))
  | otherwise = Nothing

asSmallInt :: SlotWord -> Maybe Int64
asSmallInt (SlotWord w)
  | prefix w == smallIntTag = Just (signExtend w)
  | otherwise = Nothing

offsetSlot :: Word64 -> WordOffset -> Either String SlotWord
offsetSlot tag (WordOffset n)
  | n < 0 || fromIntegral n > payloadMask = Left "word offset outside unsigned 48 bits"
  | otherwise = Right (SlotWord (tag .|. fromIntegral n))

refSlot, intBoxSlot :: WordOffset -> Either String SlotWord
refSlot = offsetSlot refTag
intBoxSlot = offsetSlot intBoxTag

asOffset :: Word64 -> SlotWord -> Maybe WordOffset
asOffset tag (SlotWord w)
  | prefix w == tag = Just (WordOffset (fromIntegral (w .&. payloadMask)))
  | otherwise = Nothing

asRef, asIntBox :: SlotWord -> Maybe WordOffset
asRef = asOffset refTag
asIntBox = asOffset intBoxTag

-- Only read the payload as a raw two's-complement word, not as a slot.
decodeIntBox :: Word64 -> Word64 -> Maybe Int64
decodeIntBox header payload
  | header == intHeader = Just (fromIntegral payload)
  | otherwise = Nothing

-- Bit validity only. An integer box still needs an in-bounds target and
-- the exact header checked by decodeIntBox; a reference need not be a box.
validSlot :: SlotWord -> Bool
validSlot s@(SlotWord w) =
  numericBits w || s == missingSlot || s == derivedSlot ||
  tag == refTag || tag == smallIntTag || tag == intBoxTag
  where tag = prefix w
