module SlotLaws (main, slotLaws) where

import Control.Monad (forM_, unless)
import Data.Bits ((.|.), bit, shiftL)
import Data.Either (isLeft)
import Data.Int (Int64)
import Data.Word (Word64)
import GHC.Float (castDoubleToWord64, castWord64ToDouble)
import Stepladder.Syntax.Slot

check :: String -> Bool -> IO ()
check label ok = unless ok (fail label)

checkInt :: Int64 -> IO ()
checkInt i = do
  let small = -140737488355328 <= i && i < 140737488355328
      context = "Int64 " ++ show i
  check (context ++ " fits") (fitsSmall i == small)
  case smallIntSlot i of
    Just s -> do
      let payload = toInteger i `mod` 281474976710656
      check (context ++ " inline") (small && asSmallInt s == Just i &&
        slotBits s == 0x7ffa000000000000 + fromInteger payload)
    Nothing -> do
      check (context ++ " escape") (not small)
      check (context ++ " full-width payload")
        (decodeIntBox intHeader (fromIntegral i) == Just i)

-- Exhaust the high halfword for payloads spanning zero/nonzero, both
-- sides of bit 47 and all ones. IEEE isNaN is independent of the bit test.
checkBits :: Word64 -> Word64 -> IO ()
checkBits hi lo = do
  let w = hi `shiftL` 48 .|. lo
      s = SlotWord w
      x = castWord64ToDouble w
      offset = WordOffset (fromIntegral lo)
      signed = if lo < bit 47 then toInteger lo else toInteger lo - bit 48
      tagged = hi == 0x7ff9 || hi == 0x7ffa || hi == 0x7ffd ||
               ((hi == 0x7ffb || hi == 0x7ffc) && lo == 0)
      context = "raw word " ++ show w
  check (context ++ " valid") (validSlot s == (not (isNaN x) || tagged))
  check (context ++ " reference") (asRef s == if hi == 0x7ff9 then Just offset else Nothing)
  check (context ++ " box") (asIntBox s == if hi == 0x7ffd then Just offset else Nothing)
  check (context ++ " signed") (asSmallInt s ==
    if hi == 0x7ffa then Just (fromInteger signed) else Nothing)
  if isNaN x
    then check (context ++ " NaN") (isLeft (realSlot x) && asReal s == Nothing)
    else check (context ++ " numeric bits")
      (realSlot x == Right s && fmap castDoubleToWord64 (asReal s) == Just w)
  check (context ++ " header") (uncurry packHeader (unpackHeader w) == Right w)
  checkInt (fromIntegral w)

slotLaws :: IO ()
slotLaws = do
  check "markers" (missingSlot == SlotWord 0x7ffb000000000000 &&
                   derivedSlot == SlotWord 0x7ffc000000000000 && missingSlot /= derivedSlot)
  check "int header" (intHeader == 0x105 && packHeader 5 1 == Right intHeader)
  forM_ [0, 5, 0x106, 0x205, maxBound] $ \header ->
    check "malformed int box" (decodeIntBox header 0 == Nothing)
  forM_ [minBound, -140737488355329, -140737488355328, -1, 0, 1,
         140737488355327, 140737488355328, maxBound] checkInt
  forM_ [0, 1, bit 47, bit 48 - 1] $ \n -> do
    let p = WordOffset n
    check "word reference" (refSlot p == Right (SlotWord (0x7ff9000000000000 + fromIntegral n)))
    check "word integer box" (intBoxSlot p == Right (SlotWord (0x7ffd000000000000 + fromIntegral n)))
  forM_ [minBound, -1, bit 48, maxBound] $ \n ->
    check "offset overflow" (isLeft (refSlot (WordOffset n)) && isLeft (intBoxSlot (WordOffset n)))
  forM_ [minBound, -1, bit 56, maxBound] $ \n ->
    check "count overflow" (isLeft (packHeader 5 n))
  forM_ [0 .. 255] $ \k ->
    forM_ [0, 1, bit 48, bit 56 - 1] $ \n ->
      check "header kind/count" (packHeader k n == Right (fromIntegral n * 256 + fromIntegral k))
  forM_ [0 .. 0xffff] $ \hi ->
    forM_ [0, 1, bit 47 - 1, bit 47, bit 48 - 1] (checkBits hi)
  putStrLn "Slot laws passed: 327680 raw words, Int64, word offsets, headers, markers and NaN exclusion."

main :: IO ()
main = slotLaws
