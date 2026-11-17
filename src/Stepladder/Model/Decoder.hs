-- Author: Carter Schonwald
-- Schema-selected constructor decoders. Complete file/assembly construction
-- belongs to the model reader; decodeBytes checks one complete value.
module Stepladder.Model.Decoder
  ( Decoder, DecodeError(..), ValueError(..), decodeBytes
  , failure, symbol, text, textValue, real, realArray, integer64, integralNumber, reference64, reference
  , optional, derivedOr, packedArray, array, singletonArray, enumeration, select
  , boolean, logical, number, binary
  ) where

import qualified Data.ByteString as B
import Data.Primitive.SmallArray (sizeofSmallArray, indexSmallArray)
import Stepladder.Internal.TypedDecoder
import qualified Stepladder.Internal.Scanner as Scanner

data ValueError = ScanFailure !Scanner.ScanError | DecodeFailure !DecodeError
                | TrailingInput !Int
  deriving (Eq, Show)

decodeBytes :: Decoder a -> B.ByteString -> Either ValueError a
decodeBytes decoder source = do
  tape <- either (Left . ScanFailure) Right (Scanner.scan source)
  (value, end) <- either (Left . DecodeFailure) Right (runDecoderAt decoder tape 0)
  if end == Scanner.tokenCount tape then Right value else Left (TrailingInput end)

singletonArray :: Decoder a -> Decoder a
singletonArray element = do
  values <- array element
  if sizeofSmallArray values == 1
    then pure (indexSmallArray values 0)
    else failure ("exactly one aggregate element; actual count: " ++ show (sizeofSmallArray values))
