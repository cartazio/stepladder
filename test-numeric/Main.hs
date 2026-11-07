{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.Monad (forM_, unless)
import Data.Bits ((.|.), shiftL, bit)
import Data.Word (Word64)
import Data.Ratio ((%))
import qualified Data.ByteString.Char8 as Bytes
import qualified Data.ByteString.Builder.Extra as Builder
import qualified Data.ByteString.Lazy as Lazy
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Text
import GHC.Float (castDoubleToWord64, castWord64ToDouble)
import Stepladder.Codec (parseStepValue)
import Stepladder.Numeric
import Stepladder.Types (Value(..))
import Text.Read (readMaybe)

main :: IO ()
main = do
  -- Ryu's LotsOfTrailingZeros regression: an exact decimal tie chooses the
  -- even final digit. Both neighbouring spellings can round-trip to binary64.
  -- https://github.com/ulfjack/ryu/blob/master/ryu/tests/d2s_test.cc
  forM_ [(2.98023223876953125e-8, "29802322387695312.E-24"),
         (-2.98023223876953125e-8, "-29802322387695312.E-24")] $ \(value, expected) -> do
    let actual = Lazy.toStrict (Builder.toLazyByteStringWith
          (Builder.safeStrategy 32 32) Lazy.empty (encodeReal value))
    unless (actual == expected) (fail ("decimal tie-to-even differs: " ++ show actual))
  let mantissas = [0, 1, 2, bit 51-1, bit 51, bit 52-2, bit 52-1] :: [Word64]
  forM_ [0..2046] $ \exponentBits ->
    forM_ mantissas $ \mantissa ->
      forM_ [0, bit 63] $ \sign ->
        check 32 (sign .|. shiftL exponentBits 52 .|. mantissa)
  let randomCases 0 _ = pure ()
      randomCases count bits = do
        check 32 bits
        randomCases (count-1) (bits * 6364136223846793005 + 1442695040888963407)
  randomCases (100000 :: Int) 0x123456789abcdef0
  forM_ [1..32] $ \size ->
    forM_ [0, bit 63, 1, bit 63+1, 0x7fefffffffffffff, 0xffefffffffffffff] (check size)
  unless (all (not . isFiniteReal) [0/0, 1/0, -1/0]) (fail "nonfinite classification failed")
  forM_ [("", 0), ("+", 1), (".1", 0), ("1", 1), ("1E2", 1), ("1.e2", 2),
         ("1.E", 3), ("1.E+", 4), ("1.E-", 4), ("1.E+2x", 5), ("1. ", 2),
         (" 1.", 0), ("1..", 2), ("NaN", 0), ("Infinity", 0)] $ \(token, offset) ->
    unless (decodeReal token == Left (RealError offset)
         && decodeRealText (Text.drop 2 ("😀x" <> Text.decodeUtf8 token)) == Left (RealError offset))
      (fail ("incorrect lexical error: " ++ show (token, decodeReal token)))
  forM_ ["-0.", "-000.000", "-0.E9999999999999999999999", "-1.E-999999999999999999"]
    (checkDecoded (bit 63))
  forM_ ["0.E99999999999999999999", "1.E-999999999999999999", "+0."] (checkDecoded 0)
  checkDecoded 0x7ff0000000000000 "1.E9999999999999999999"
  checkDecoded 0xfff0000000000000 "-1.E9999999999999999999"
  checkDecoded 0x3ff0000000000000 ("1" <> Bytes.replicate 2000 '0' <> ".E-2000")
  checkDecoded 0x3ff0000000000000 ("0." <> Bytes.replicate 2000 '0' <> "1E2001")
  -- Exact midpoints, just below, and just above. These specify expected bits
  -- without asking a decimal parser or floating-point arithmetic for the answer.
  let halfway coefficient power below tie above = do
        checkDecoded below (decimal (coefficient-1) power)
        checkDecoded tie (decimal coefficient power)
        checkDecoded above (decimal (coefficient+1) power)
  halfway ((bit 53+1) * powerOf 5 53) (-53) 0x3ff0000000000000 0x3ff0000000000000 0x3ff0000000000001
  halfway ((bit 53+3) * powerOf 5 53) (-53) 0x3ff0000000000001 0x3ff0000000000002 0x3ff0000000000002
  halfway (powerOf 5 1075) (-1075) 0 0 1
  halfway (3 * powerOf 5 1075) (-1075) 1 2 2
  -- Word promotion, exact-power fast-path edges, overflow and underflow.
  forM_ [0,1,9007199254740991,9007199254740992,9007199254740993,
         18446744073709551615,18446744073709551616,powerOf 10 40+1] $ \coefficient ->
    forM_ [-350,-344,-343,-342,-324,-323,-23,-22,-1,0,1,22,23,308,309] $ \power ->
      forM_ [coefficient, negate coefficient] $ \signed -> do
        let oracle = read (show signed ++ ".0E" ++ show power) :: Double
        checkDecoded (castDoubleToWord64 oracle) (decimal signed power)
  -- Above 2^53, test exactly representable significands and their immediate
  -- neighbours at every Word64 binade, against exact rational conversion.
  forM_ [53..63] $ \width ->
    forM_ [-1,0,1,2,3,7,31] $ \multiple ->
      forM_ [-1,0,1] $ \delta -> do
        let coefficient = bit width + multiple * bit (width - 52) + delta :: Integer
        forM_ [-22..22] $ \power ->
          forM_ [coefficient, negate coefficient] $ \signed -> do
            let exact = if power < 0 then signed % powerOf 10 (negate power)
                        else (signed * powerOf 10 power) % 1
                oracle = fromRational exact :: Double
            checkDecoded (castDoubleToWord64 oracle) (decimal signed power)
  forM_ [("😀1.", 0), ("1.😀", 2), ("1.E😀", 3)] $ \(token, offset) ->
    unless (decodeRealText token == Left (RealError offset)
      && decodeReal (Text.encodeUtf8 token) == Left (RealError offset))
      (fail "Text numeric error offset is not a byte offset")
  putStrLn "binary64 STEP codec: ByteString/Text bits, sliced Text, halfway rounding, grammar, exponent extremes and small buffers passed"

decimal :: Integer -> Int -> Bytes.ByteString
decimal coefficient power = Bytes.pack (show coefficient ++ ".E" ++ show power)

powerOf :: Integer -> Int -> Integer
powerOf = (^)

checkDecoded :: Word64 -> Bytes.ByteString -> IO ()
checkDecoded bits token = do
  let text = Text.decodeUtf8 token
      slice = Text.take (Text.length text) (Text.drop 2 ("😀x" <> text <> "suffix"))
  forM_ [decodeReal token, decodeRealText text, decodeRealText slice] $ \result ->
    case result of
      Right value | castDoubleToWord64 value == bits -> pure ()
      _ -> fail ("decimal decode changed bits: " ++ show (bits, token, result))

check :: Int -> Word64 -> IO ()
check bufferSize bits
  | not (isFiniteReal value) = pure ()
  | otherwise = do
      let bytes = Lazy.toStrict (Builder.toLazyByteStringWith
            (Builder.safeStrategy bufferSize bufferSize) Lazy.empty (encodeReal value))
          spelling = Text.decodeUtf8 bytes
          readable = Text.replace ".E" ".0E" spelling
          haskell = if Text.isSuffixOf "." readable then readable <> "0" else readable
      checkDecoded bits bytes
      case parseStepValue "numeric encoding" spelling of
        Right (RealValue _) -> pure ()
        result -> fail ("not a STEP REAL: " ++ show (bits, spelling, result))
      case readMaybe (Text.unpack haskell) of
        Just parsed | castDoubleToWord64 parsed == bits -> pure ()
        _ -> fail ("binary64 roundtrip changed bits: " ++ show (bits, spelling))
  where value = castWord64ToDouble bits
