{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.Monad (forM_, unless)
import Data.Bits ((.|.), shiftL, bit)
import Data.Word (Word64)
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
  putStrLn "binary64 STEP encoding: exponent/mantissa boundaries, 100000 bit patterns, and small buffers passed"

check :: Int -> Word64 -> IO ()
check bufferSize bits
  | not (isFiniteReal value) = pure ()
  | otherwise = do
      let bytes = Lazy.toStrict (Builder.toLazyByteStringWith
            (Builder.safeStrategy bufferSize bufferSize) Lazy.empty (encodeReal value))
          spelling = Text.decodeUtf8 bytes
          readable = Text.replace ".E" ".0E" spelling
          haskell = if Text.isSuffixOf "." readable then readable <> "0" else readable
      case parseStepValue "numeric encoding" spelling of
        Right (RealValue _) -> pure ()
        result -> fail ("not a STEP REAL: " ++ show (bits, spelling, result))
      case readMaybe (Text.unpack haskell) of
        Just parsed | castDoubleToWord64 parsed == bits -> pure ()
        _ -> fail ("binary64 roundtrip changed bits: " ++ show (bits, spelling))
  where value = castWord64ToDouble bits
