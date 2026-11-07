{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Typed construction from committed tokens. No choice/backtracking operation:
-- generated entity readers select a constructor before decoding its fields.
module Stepladder.Internal.TypedDecoder
  ( Decoder, DecodeError(..), runDecoderAt, symbol, text, textValue, real, realArray
  , integer64, integralNumber, reference64, optional, derivedOr
  , packedArray, array
  , enumeration, select, reference, boolean, logical, number, binary
  , peek, name, failure, special, records
  ) where

import Control.Monad.STE
import qualified Data.ByteString as B
import qualified Data.Map.Strict as Map
import Data.Int (Int64)
import Data.Primitive.PrimArray (PrimArray)
import Data.Primitive.SmallArray
import Data.Primitive.Types (Prim)
import Foreign.Storable (Storable)
import Data.Text (Text)
import qualified Stepladder.Internal.CPSState as C
import qualified Stepladder.Internal.Arena as A
import Stepladder.Internal.Decimal (decodeReal, decodeIntegralReal)
import Stepladder.Internal.Binary (packBinary)
import Stepladder.Internal.NumericAggregate
import Stepladder.Internal.Scalar (ScalarCases(..))
import Stepladder.Internal.Scalar.Decode (decodeScalarWith, decodeIntegerWith, decodeReference64With, decodeStringWith)
import qualified Stepladder.Internal.Scanner as L
import qualified Stepladder.Model.Types as Model

data Cursor = Cursor !L.TokenTape !Int
data DecodeError = Expected !Int !String | NumericAggregate !AggregateError
  deriving (Eq, Show)

newtype Decoder a = Decoder (forall s. C.StateC Cursor (STE DecodeError s) a)

instance Functor Decoder where
  fmap f (Decoder action) = Decoder (fmap f action)
instance Applicative Decoder where
  pure value = Decoder (pure value)
  Decoder function <*> Decoder argument = Decoder (function <*> argument)
instance Monad Decoder where
  Decoder action >>= next = Decoder $ action >>= \value ->
    case next value of Decoder following -> following

-- | Run a constructor decoder, returning its next token position. Whole-file
-- framing belongs to the enclosing reader. Force the constructed record before
-- publishing it; its field strictness remains a property of the domain datatype.
runDecoderAt :: Decoder a -> L.TokenTape -> Int -> Either DecodeError (a, Int)
runDecoderAt (Decoder action) tape start = handleSTE id $
  C.runStateC action (Cursor tape start) $ \ !value (Cursor _ end) -> pure (value, end)

symbol :: B.ByteString -> Decoder ()
symbol expected = Decoder $ C.StateC $ \(Cursor tape index) success ->
  let matches = if B.length expected == 1
        then L.tokenIsByte tape index (B.head expected)
        else L.tokenAt tape index == Just expected
  in if matches then success () (Cursor tape (index+1))
  else throwSTE (Expected index (show expected))

peek :: Decoder (Maybe B.ByteString)
peek = Decoder $ C.StateC $ \cursor@(Cursor tape index) success ->
  success (L.tokenAt tape index) cursor

failure :: String -> Decoder a
failure message = Decoder $ C.StateC $ \(Cursor _ index) _ -> throwSTE (Expected index message)

name :: Decoder B.ByteString
name = Decoder $ C.StateC $ \(Cursor tape index) success ->
  case L.tokenAt tape index of
    Just token | valid token -> success token (Cursor tape (index+1))
    _ -> throwSTE (Expected index "entity or component name")
  where
    upper c = c >= 65 && c <= 90 || c == 95
    valid token = case B.uncons (if B.take 1 token == "!" then B.drop 1 token else token) of
      Just (first, rest) -> upper first && B.all (\c -> upper c || c >= 48 && c <= 57) rest
      Nothing -> False

-- Section keywords and their semicolons form adjacent special tokens.
special :: B.ByteString -> Decoder ()
special expected = Decoder $ C.StateC $ \(Cursor tape index) success ->
  if L.tokenAt tape index == Just expected && L.tokenIsByte tape (index+1) 59 && L.tokensAdjacent tape index
    then success () (Cursor tape (index+2))
    else throwSTE (Expected index (show expected ++ ";"))

-- Adjacent external records are nonempty and strictly ordered by source name.
records :: (B.ByteString -> Decoder a) -> Decoder (SmallArray a)
records choose = Decoder $ C.StateC $ \cursor success -> do
  buffer <- newSmallArray 4 (error "uninitialized component")
  let begin = symbol "("
      more !target !used previous current@(Cursor tape index)
        | L.tokenIsByte tape index 41 =
            if used == 0 then throwSTE (Expected index "nonempty external components")
            else freezeSmallArray target 0 used >>= \values -> success values (Cursor tape (index+1))
        | otherwise = case name of
          Decoder readName -> C.runStateC readName current $ \recordName arguments ->
            if maybe False (>= recordName) previous then throwSTE (Expected index "ordered unique components")
            else case choose recordName of
              Decoder readFields -> C.runStateC readFields arguments $ \ !value next -> do
                  capacity <- getSizeofSmallMutableArray target
                  grown <- if used < capacity then pure target else do
                    expanded <- newSmallArray (capacity*2) (error "uninitialized component")
                    copySmallMutableArray expanded 0 target 0 used
                    pure expanded
                  writeSmallArray grown used value
                  more grown (used+1) (Just recordName) next
  case begin of Decoder opening -> C.runStateC opening cursor (\() -> more buffer 0 Nothing)

-- | Select scalar continuations without allocating a generic scalar node.
scalar :: String -> (forall r. r -> (a -> r) -> ScalarCases r) -> Decoder a
scalar expected cases = Decoder $ C.StateC $ \(Cursor tape index) success ->
  let failure = throwSTE (Expected index expected)
      consume !value = success value (Cursor tape (index+1))
  in case L.tokenAt tape index of
    Nothing -> failure
    Just token -> decodeScalarWith (const failure) (cases failure consume) token

reject :: r -> ScalarCases r
reject failure = ScalarCases (const failure) (const failure) (const failure)
  (const failure) (const failure) (const failure) (const failure)
  (const failure) failure failure

text :: Decoder Text
text = Decoder $ C.StateC $ \(Cursor tape index) success ->
  let invalid = throwSTE (Expected index "STRING")
  in case L.tokenAt tape index of
    Nothing -> invalid
    Just token -> decodeStringWith (const invalid)
      (\ !value -> success value (Cursor tape (index+1))) token

textValue :: Decoder Model.TextValue
textValue = Decoder $ C.StateC $ \(Cursor tape index) success ->
  let invalid = throwSTE (Expected index "STRING or absent text")
      consume !value = success value (Cursor tape (index+1))
  in case L.tokenAt tape index of
    Nothing -> invalid
    Just token | token == "$" -> consume Model.MissingText
    Just token -> decodeStringWith (const invalid) (consume . Model.SuppliedText) token

integer64 :: Decoder Int64
integer64 = scalar "INTEGER within Int64" $ \failure success ->
  (reject failure) {integer64Case = success}

-- NUMBER wire encoding with an exact INTEGER domain value (redeclared field).
integralNumber :: Decoder Int64
integralNumber = Decoder $ C.StateC $ \cursor@(Cursor tape index) success ->
  case L.tokenAt tape index of
    Just token | B.elem 46 token -> case decodeIntegralReal token of
      Just !value -> success value (Cursor tape (index+1))
      Nothing -> throwSTE (Expected index "integral NUMBER within Int64")
    _ -> case integer64 of Decoder action -> C.runStateC action cursor success

reference64 :: Decoder Int64
reference64 = Decoder $ C.StateC $ \(Cursor tape index) success ->
  let invalid = throwSTE (Expected index "entity reference within Int64")
  in case L.tokenAt tape index of
    Nothing -> invalid
    Just token -> decodeReference64With invalid
      (\ !value -> success value (Cursor tape (index+1))) token

real :: Decoder Double
real = Decoder $ C.StateC $ \(Cursor tape index) success ->
  let failure = throwSTE (Expected index "REAL or INTEGER")
      consume !value = success value (Cursor tape (index+1))
  in case L.tokenAt tape index of
    Just token | B.elem 46 token -> case decodeReal token of
      Left _ -> failure
      Right value -> consume value
    Just token -> decodeIntegerWith failure (consume . fromIntegral) (consume . fromInteger) token
    Nothing -> failure

realArray :: Decoder (PrimArray Double)
realArray = Decoder $ C.StateC $ \(Cursor tape index) success ->
  case realArrayAt tape index of
    Left failure -> throwSTE (NumericAggregate failure)
    Right (!values, !end) -> success values (Cursor tape end)

-- | A homogeneous aggregate stored without per-element boxes. The element
-- decoder is selected once by the enclosing field's type.
packedArray :: (Prim a, Storable a) => Decoder a -> Decoder (PrimArray a)
packedArray (Decoder element) = Decoder $ C.StateC $ \cursor success ->
  case A.buildPrimWith (\buffer ->
      let consume value = A.append buffer value >> pure ()
      in aggregateInto element consume cursor pure) of
    Left failure -> throwSTE failure
    Right (!values, !next) -> success values next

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

aggregateInto :: C.StateC Cursor (STE DecodeError s) a
              -> (a -> STE DecodeError s ()) -> Cursor
              -> (Cursor -> STE DecodeError s r) -> STE DecodeError s r
aggregateInto element consume cursor success =
  aggregateFold element (\() value next -> consume value >> next ()) () cursor (\() -> success)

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

optional :: Decoder a -> Decoder (Maybe a)
optional (Decoder present) = Decoder $ C.StateC $ \cursor@(Cursor tape index) success ->
  if L.tokenAt tape index == Just "$" then success Nothing (Cursor tape (index+1))
  else C.runStateC present cursor $ \ !value next -> success (Just value) next

derivedOr :: a -> Decoder a -> Decoder a
derivedOr !derived (Decoder supplied) = Decoder $ C.StateC $ \cursor@(Cursor tape index) success ->
  if L.tokenIsByte tape index 42 then success derived (Cursor tape (index+1))
  else C.runStateC supplied cursor success

reference :: Decoder (Model.Ref entity)
reference = Model.Ref <$> reference64

-- | A schema-specific enumeration table. Only the selected value is produced;
-- enum names do not become retained strings in the domain representation.
enumeration :: String -> Map.Map B.ByteString a -> Decoder a
enumeration expected choices = Decoder $ C.StateC $ \(Cursor tape index) success ->
  let failure = throwSTE (Expected index expected)
  in case L.tokenAt tape index of
    Just token | B.length token >= 3 && B.head token == 46 && B.last token == 46 ->
      case Map.lookup (B.init (B.tail token)) choices of
        Just !value -> success value (Cursor tape (index+1))
        Nothing -> failure
    _ -> failure

-- | A committed SELECT: entity references defer alternative checking until
-- reference resolution; a named value dispatches before reading its payload.
-- There is no retry or backtracking through alternative decoders.
select :: String -> Maybe (Decoder a) -> Map.Map B.ByteString (Decoder a) -> Decoder a
select expected referenceBranch alternatives = Decoder $ C.StateC $ \cursor@(Cursor tape index) success ->
  let failure = throwSTE (Expected index expected)
  in case L.tokenAt tape index of
    Just token | not (B.null token) && B.head token == 35 -> case referenceBranch of
      Just (Decoder chosen) -> C.runStateC chosen cursor success
      Nothing -> failure
    Just token -> case Map.lookup token alternatives of
      Just chosen -> case symbol "(" *> chosen <* symbol ")" of
        Decoder body -> C.runStateC body (Cursor tape (index+1)) success
      Nothing -> failure
    Nothing -> failure

boolean :: Decoder Bool
boolean = enumeration "BOOLEAN" (Map.fromList [("F",False),("T",True)])

logical :: Decoder Model.Logical
logical = enumeration "LOGICAL" (Map.fromList
  [("F",Model.FalseValue),("U",Model.UnknownValue),("T",Model.TrueValue)])

number :: Decoder Model.Number
number = Decoder $ C.StateC $ \cursor@(Cursor tape index) success ->
  case L.tokenAt tape index of
    Just token | B.elem 46 token -> case Model.RealNumber <$> real of
      Decoder chosen -> C.runStateC chosen cursor success
    _ -> case Model.IntegralNumber <$> integer64 of
      Decoder chosen -> C.runStateC chosen cursor success

binary :: Decoder Model.Binary
binary = scalar "BINARY" $ \failure success -> (reject failure)
  { binaryCase = success . packBinary }
