{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Typed construction from committed tokens. No choice/backtracking operation:
-- generated entity readers select a constructor before decoding its fields.
module Stepladder.Internal.TypedDecoder
  ( Decoder, DecodeError(..), runDecoderAt, symbol, text, real, realArray
  , integer64, reference64, optional
  , packedArray, array
  ) where

import Control.Monad.STE
import qualified Data.ByteString as B
import Data.Int (Int64)
import Data.Primitive.PrimArray (PrimArray)
import Data.Primitive.SmallArray
import Data.Primitive.Types (Prim)
import Data.Text (Text)
import qualified Stepladder.Internal.CPSState as C
import qualified Stepladder.Internal.Arena as A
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

-- | A homogeneous aggregate stored without per-element boxes. The element
-- decoder is selected once by the enclosing field's type.
packedArray :: Prim a => Decoder a -> Decoder (PrimArray a)
packedArray (Decoder element) = Decoder $ C.StateC $ \cursor success ->
  case A.buildWith (\buffer ->
      let consume value = A.append buffer value >> pure ()
      in aggregateInto element consume cursor pure) of
    Left failure -> throwSTE failure
    Right (!values, !next) -> success values next
{-# INLINE packedArray #-}

-- | Boxed outer storage for variable-sized elements, such as packed rows of a
-- control-point grid. Numeric/reference elements should use 'packedArray'.
-- Filled slots are copied once at publication; no mutable alias escapes.
array :: Decoder a -> Decoder (SmallArray a)
array (Decoder element) = Decoder $ C.StateC $ \cursor success -> do
  -- The mutable root and length are scoped to this one aggregate. A small-array
  -- cell holds the root so appending does not rebuild a boxed accumulator.
  initial <- newSmallArray 8 (error "array: uninitialized element")
  root <- newSmallArray 1 initial
  -- Keep the active length in the recursive worker rather than mutating a
  -- boxed Int. The root changes only when the backing storage grows.
  let finish used next = do
        buffer <- readSmallArray root 0
        values <- freezeSmallArray buffer 0 used
        success values next
      grow !used value continuation = do
        buffer <- readSmallArray root 0
        capacity <- getSizeofSmallMutableArray buffer
        target <- if used < capacity then pure buffer else do
          expanded <- newSmallArray (capacity*2) (error "array: uninitialized element")
          copySmallMutableArray expanded 0 buffer 0 used
          writeSmallArray root 0 expanded
          pure expanded
        writeSmallArray target used value
        continuation (used+1)
  aggregateFold element grow 0 cursor finish
{-# INLINE array #-}

aggregateInto :: C.StateC Cursor (STE DecodeError s) a
              -> (a -> STE DecodeError s ()) -> Cursor
              -> (Cursor -> STE DecodeError s r) -> STE DecodeError s r
aggregateInto element consume cursor success =
  aggregateFold element (\() value next -> consume value >> next ()) () cursor (\() -> success)
{-# INLINE aggregateInto #-}

-- The fold owns delimiters; the selected decoder owns exactly one value.
-- Continuation-based accumulation lets the builder choose its storage without
-- manufacturing intermediate lists or result tuples for individual elements.
aggregateFold :: C.StateC Cursor (STE DecodeError s) a
              -> (b -> a -> (b -> STE DecodeError s r) -> STE DecodeError s r)
              -> b -> Cursor -> (b -> Cursor -> STE DecodeError s r) -> STE DecodeError s r
aggregateFold element consume initial (Cursor tape start) success
  | L.tokenAt tape start /= Just "(" = throwSTE (Expected start "aggregate opening parenthesis")
  | L.tokenAt tape (start+1) == Just ")" = success initial (Cursor tape (start+2))
  | otherwise = more initial (Cursor tape (start+1))
  where
    more !state cursor@(Cursor _ before) = C.runStateC element cursor $ \ !value (Cursor _ after) ->
      if after <= before then throwSTE (Expected before "consuming aggregate element") else
      consume state value $ \ !updated -> case L.tokenAt tape after of
        Just ")" -> success updated (Cursor tape (after+1))
        Just "," -> more updated (Cursor tape (after+1))
        _ -> throwSTE (Expected after "aggregate comma or closing parenthesis")
{-# INLINE aggregateFold #-}

optional :: Decoder a -> Decoder (Maybe a)
optional (Decoder present) = Decoder $ C.StateC $ \cursor@(Cursor tape index) success ->
  if L.tokenAt tape index == Just "$" then success Nothing (Cursor tape (index+1))
  else C.runStateC present cursor $ \ !value next -> success (Just value) next
{-# INLINE optional #-}
