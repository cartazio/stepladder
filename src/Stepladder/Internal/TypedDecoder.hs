{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Typed construction from committed tokens. No choice/backtracking operation:
-- generated entity readers select a constructor before decoding its fields.
module Stepladder.Internal.TypedDecoder
  ( Decoder, DecodeError(..), runDecoderAt, symbol, text, real, realArray
  , integer64, reference64, optional
  ) where

import Control.Monad.STE
import qualified Data.ByteString as B
import Data.Int (Int64)
import Data.Primitive.PrimArray (PrimArray)
import Data.Text (Text)
import qualified Stepladder.Internal.CPSState as C
import Stepladder.Internal.Decimal (decodeReal)
import Stepladder.Internal.NumericAggregate
import Stepladder.Internal.Scalar (ScalarCases(..))
import Stepladder.Internal.Scalar.Decode (decodeScalarWith)
import qualified Stepladder.Internal.Scanner as L

data Cursor = Cursor !L.TokenTape !Int
data DecodeError = Expected !Int !String | NumericAggregate !AggregateError
  deriving (Eq, Show)

newtype Decoder a = Decoder (forall s. C.StateC Cursor (STE DecodeError s) a)

instance Functor Decoder where
  fmap f (Decoder action) = Decoder (fmap f action)
  {-# INLINE fmap #-}
instance Applicative Decoder where
  pure value = Decoder (pure value)
  Decoder function <*> Decoder argument = Decoder (function <*> argument)
  {-# INLINE pure #-}
  {-# INLINE (<*>) #-}
instance Monad Decoder where
  Decoder action >>= next = Decoder $ action >>= \value ->
    case next value of Decoder following -> following
  {-# INLINE (>>=) #-}

-- | Run a constructor decoder, returning its next token position. Whole-file
-- framing belongs to the enclosing reader. Force the constructed record before
-- publishing it; its field strictness remains a property of the domain datatype.
runDecoderAt :: Decoder a -> L.TokenTape -> Int -> Either DecodeError (a, Int)
runDecoderAt (Decoder action) tape start = handleSTE id $
  C.runStateC action (Cursor tape start) $ \ !value (Cursor _ end) -> pure (value, end)
{-# INLINE runDecoderAt #-}

symbol :: B.ByteString -> Decoder ()
symbol expected = Decoder $ C.StateC $ \(Cursor tape index) success ->
  if L.tokenAt tape index == Just expected then success () (Cursor tape (index+1))
  else throwSTE (Expected index (show expected))
{-# INLINE symbol #-}

-- | Select scalar continuations without allocating a generic scalar node.
scalar :: String -> (forall r. r -> (a -> r) -> ScalarCases r) -> Decoder a
scalar expected cases = Decoder $ C.StateC $ \(Cursor tape index) success ->
  let failure = throwSTE (Expected index expected)
      consume !value = success value (Cursor tape (index+1))
  in case L.tokenAt tape index of
    Nothing -> failure
    Just token -> decodeScalarWith (const failure) (cases failure consume) token
{-# INLINE scalar #-}

reject :: r -> ScalarCases r
reject failure = ScalarCases (const failure) (const failure) (const failure)
  (const failure) (const failure) (const failure) (const failure)
  (const failure) failure failure
{-# INLINE reject #-}

text :: Decoder Text
text = scalar "STRING" $ \failure success -> (reject failure) {stringCase = success}
{-# INLINE text #-}

integer64 :: Decoder Int64
integer64 = scalar "INTEGER within Int64" $ \failure success ->
  (reject failure) {integer64Case = success}
{-# INLINE integer64 #-}

reference64 :: Decoder Int64
reference64 = scalar "entity reference within Int64" $ \failure success ->
  (reject failure) {referenceCase = success}
{-# INLINE reference64 #-}

real :: Decoder Double
real = Decoder $ C.StateC $ \(Cursor tape index) success ->
  let failure = throwSTE (Expected index "REAL or INTEGER")
      consume !value = success value (Cursor tape (index+1))
  in case L.tokenAt tape index of
    Just token | B.elem 46 token -> case decodeReal token of
      Left _ -> failure
      Right value -> consume value
    Just token -> decodeScalarWith (const failure)
      ((reject failure) {integer64Case = consume . fromIntegral, integerCase = consume . fromInteger}) token
    Nothing -> failure
{-# INLINE real #-}

realArray :: Decoder (PrimArray Double)
realArray = Decoder $ C.StateC $ \(Cursor tape index) success ->
  case realArrayAt tape index of
    Left failure -> throwSTE (NumericAggregate failure)
    Right (!values, !end) -> success values (Cursor tape end)
{-# INLINE realArray #-}

optional :: Decoder a -> Decoder (Maybe a)
optional (Decoder present) = Decoder $ C.StateC $ \cursor@(Cursor tape index) success ->
  if L.tokenAt tape index == Just "$" then success Nothing (Cursor tape (index+1))
  else C.runStateC present cursor $ \ !value next -> success (Just value) next
{-# INLINE optional #-}
