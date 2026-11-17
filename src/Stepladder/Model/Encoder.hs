{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Semantic values to STEP parameters. Validation is a separate operation;
-- these functions do not walk the model before writing it.
module Stepladder.Model.Encoder
  ( Builder, writeTo, symbol, text, textValue, real, integer64, reference, optional
  , packedArray, array, singletonArray, components, boolean, logical, number, binary
  , requirePresent, requireSingleton
  ) where

import System.IO (Handle)
import Data.Bits ((.&.), shiftR)
import qualified Data.ByteString as B
import qualified Data.ByteString.Short as Short
import Data.ByteString.Builder (Builder)
import qualified Data.ByteString.Builder as Build
import qualified Data.ByteString.Builder.Internal as Build
import Data.Char (ord)
import Data.Int (Int64)
import Data.Primitive.PrimArray (PrimArray, sizeofPrimArray, indexPrimArray)
import Data.Primitive.SmallArray (SmallArray, sizeofSmallArray, indexSmallArray)
import Data.Primitive.Types (Prim)
import qualified Data.Text as T
import Stepladder.Model.Types
import Stepladder.Numeric (encodeReal)

-- | Borrow the handle: report unsupported encoding as an IO failure, and let
-- builder/IO exceptions propagate. Do not close, flush, delete, rename, recover,
-- or validate editions here. The handle owner controls lifetime and cleanup.
writeTo :: Handle -> Either String Builder -> IO ()
writeTo handle = either (ioError . userError) (Build.hPutBuilder handle)

symbol :: B.ByteString -> Builder
symbol = Build.byteString

real :: Double -> Builder
real = encodeReal

integer64 :: Int64 -> Builder
integer64 = Build.int64Dec

reference :: Ref entity -> Builder
reference (Ref identity) = Build.char8 '#' <> integer64 identity

optional :: (a -> Builder) -> Maybe a -> Builder
optional _ Nothing = symbol "$"
optional encode (Just value) = encode value

-- Shared representability guards; callers supply the qualified field context.
requirePresent :: String -> Maybe a -> Either String a
requirePresent context = maybe (Left (context ++ ": required wire field is absent")) Right

requireSingleton :: String -> SmallArray a -> Either String a
requireSingleton context values
  | sizeofSmallArray values == 1 = Right (indexSmallArray values 0)
  | otherwise = Left (context ++ ": target edition requires exactly one item; actual count: " ++
      show (sizeofSmallArray values))

boolean :: Bool -> Builder
boolean False = symbol ".F."
boolean True = symbol ".T."

logical :: Logical -> Builder
logical FalseValue = symbol ".F."
logical UnknownValue = symbol ".U."
logical TrueValue = symbol ".T."

number :: Number -> Builder
number (IntegralNumber value) = integer64 value
number (RealNumber value) = real value

-- Hand the buffer onward, retaining refill continuations rather than building
-- a list of Builders or a lazy monoidal fold over the remaining aggregate.
indexed :: Int -> (Int -> Builder) -> Builder
indexed count element = Build.builder $ \done ->
  let go !index buffer
        | index == count = done buffer
        | otherwise = Build.runBuilderWith (element index) (go (index + 1)) buffer
  in go 0

-- | External components have adjacent records, without aggregate commas.
components :: (a -> Builder) -> SmallArray a -> Builder
components encode values = symbol "(" <>
  indexed (sizeofSmallArray values) (encode . indexSmallArray values) <> symbol ")"

aggregate :: Int -> (Int -> Builder) -> Builder
aggregate count element = symbol "(" <> indexed count field <> symbol ")"
  where field index = (if index == 0 then mempty else symbol ",") <> element index

packedArray :: Prim a => (a -> Builder) -> PrimArray a -> Builder
packedArray encode values = aggregate (sizeofPrimArray values) (encode . indexPrimArray values)

array :: (a -> Builder) -> SmallArray a -> Builder
array encode values = aggregate (sizeofSmallArray values) (encode . indexSmallArray values)

singletonArray :: (a -> Builder) -> a -> Builder
singletonArray encode value = symbol "(" <> encode value <> symbol ")"

text :: T.Text -> Builder
text value = symbol "'" <> contents <> symbol "'"
  where
    contents = Build.builder $ \done ->
      let go !remaining buffer = case T.uncons remaining of
            Nothing -> done buffer
            Just (character, !rest) -> Build.runBuilderWith (escape character) (go rest) buffer
      in go value
    escape '\'' = symbol "''"
    escape '\\' = symbol "\\\\"
    escape character
      | code >= 32 && code <= 126 = Build.char8 character
      | otherwise = symbol "\\X4\\" <> indexed 8 (\index -> hexDigit (shiftR code (4 * (7-index)))) <> symbol "\\X0\\"
      where code = ord character

textValue :: TextValue -> Builder
textValue MissingText = symbol "$"
textValue (SuppliedText value) = text value

hexDigit :: Int -> Builder
hexDigit value = Build.word8 (fromIntegral (if nibble < 10 then 48+nibble else 55+nibble))
  where nibble = value .&. 15

-- Bytes are big endian and right aligned; a partial leading byte may contain
-- one or two hexadecimal digits. STEP's initial digit counts unused bits.
binary :: Binary -> Builder
binary (Binary bitCount bytes) = symbol "\"" <> Build.intDec padding <> indexed digits nibble <> symbol "\""
  where
    digits = bitCount `quot` 4 + if bitCount `rem` 4 == 0 then 0 else 1
    padding = (4 - bitCount `rem` 4) `rem` 4
    leading = digits `rem` 2
    nibble index =
      let position = index + leading
          byte = fromIntegral (Short.index bytes (position `quot` 2))
      in hexDigit (if even position then shiftR byte 4 else byte)
