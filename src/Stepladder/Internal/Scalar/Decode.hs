{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Scalar decoding shared by tape and incremental readers. Input is one
-- committed logical token; aggregate and typed construction belongs upstream.
module Stepladder.Internal.Scalar.Decode (decodeScalar, decodeScalarWith, decodeIntegerWith, decodeReference64With, decodeStringWith) where

import qualified Data.ByteString as B
import qualified Data.Text.Encoding as T
import Data.Int (Int64)
import Data.Text (Text)
import Stepladder.Codec (parseStepValue)
import Stepladder.Internal.Scalar (Scalar, ScalarCases(..), scalarCases)
import Stepladder.Internal.Label (decimalLabelCases)
import qualified Stepladder.Types as Surface

decodeScalar :: B.ByteString -> Either String Scalar
decodeScalar = decodeScalarWith Left (fmap Right scalarCases)

-- | Decode only signed integer syntax, preserving the machine/large split.
-- Schema-selected consumers need no handlers for unrelated scalar categories.
decodeIntegerWith :: r -> (Int64 -> r) -> (Integer -> r) -> B.ByteString -> r
decodeIntegerWith failure small large bytes = case B.uncons bytes of
  Just (45, digits) -> decimalLabelCases failure (small . negate)
    (\n -> if n == 9223372036854775808 then small minBound else large (negate n)) digits
  Just (43, digits) -> positive digits
  _ -> positive bytes
  where positive = decimalLabelCases failure small large

-- | Schema-selected reference decoding avoids constructing unrelated scalar
-- handlers. Decimal syntax and overflow detection remain shared with labels.
decodeReference64With :: r -> (Int64 -> r) -> B.ByteString -> r
decodeReference64With failure success token = case B.uncons token of
  Just (35, digits) -> decimalLabelCases failure
    (\n -> if n > 0 then success n else failure) (const failure) digits
  _ -> failure

decodeStringWith :: (String -> r) -> (Text -> r) -> B.ByteString -> r
decodeStringWith failure success token = case B.uncons token of
  Just (39, _) | B.length token >= 2 && B.last token == 39 ->
    let body = B.drop 1 (B.init token)
    in if B.all (\c -> c >= 32 && c <= 126 && c /= 39 && c /= 92) body
       then success (T.decodeLatin1 body)
       else literalWith failure string token
  _ -> failure "expected STRING"
  where
    string (Surface.StringValue value) = success value
    string _ = failure "expected STRING"

literalWith :: (String -> r) -> (Surface.Value -> r) -> B.ByteString -> r
literalWith failure success token = case T.decodeUtf8' token of
  Left err -> failure (show err)
  Right text -> case parseStepValue "literal" text of
    Left err -> failure (show err)
    Right value -> success value

decodeScalarWith :: (String -> r) -> ScalarCases r -> B.ByteString -> r
decodeScalarWith failure cases token = case B.uncons token of
  Just (36, rest) | B.null rest -> omittedCase cases
  Just (42, rest) | B.null rest -> derivedCase cases
  Just (35, rest) -> decimalLabelCases (failure "positive entity reference")
    (\n -> if n > 0 then referenceCase cases n else failure "positive entity reference")
    (largeReferenceCase cases) rest
  Just (46, rest) | B.length rest >= 2 && B.last rest == 46 ->
    let name = B.init rest
    in if upper (B.head name) && B.all (\c -> upper c || digit c) name
       then enumerationCase cases (T.decodeLatin1 name) else failure "enumeration name"
  Just (39, _) -> decodeStringWith failure (stringCase cases) token
  Just (34, _) -> literal
  Just (c, _) | c == 43 || c == 45 || digit c ->
    if B.elem 46 token then
      if validReal token then realCase cases (T.decodeLatin1 token) else failure "real"
    else decodeIntegerWith (failure "integer") (integer64Case cases) (integerCase cases) token
  _ -> failure "scalar parameter"
  where
    literal = literalWith failure literalValue token
    literalValue (Surface.StringValue string) = stringCase cases string
    literalValue (Surface.BinaryValue bits) = binaryCase cases bits
    literalValue _ = failure "string or binary literal"
    digit c = c >= 48 && c <= 57
    upper c = c >= 65 && c <= 90 || c == 95
    signed bytes = case B.uncons bytes of
      Just (c, rest) | c == 43 || c == 45 -> rest
      _ -> bytes
    validReal bytes =
      let (whole, rest) = B.span digit (signed bytes)
          exponentOK suffix = case B.uncons suffix of
            Nothing -> True
            Just (69, digits) -> let ds = signed digits in not (B.null ds) && B.all digit ds
            _ -> False
      in not (B.null whole) && case B.uncons rest of
        Just (46, fraction) -> exponentOK (B.dropWhile digit fraction)
        _ -> False
