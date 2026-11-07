{-# LANGUAGE BangPatterns, RankNTypes, OverloadedStrings, DerivingVia #-}
-- Author: Carter Schonwald
-- Schema-selected construction from committed structure events. A suspension
-- owns only unfinished typed construction; it does not buffer tokens or values.
module Stepladder.Internal.EventDecoder
  ( Decoder, Progress, DecodeError(..), start, feed, finish
  , atom, text, textValue, real, integer64, integralNumber, reference, optional, derivedOr, packedArray, array, arguments
  , symbol, enumeration, select, boolean, logical, number, binary, real1To3
  ) where

import Control.Monad.STE
import Control.Applicative (WrappedMonad(..))
import qualified Data.ByteString as B
import Data.Int (Int64)
import Data.Text (Text)
import qualified Data.Map.Strict as Map
import Data.Primitive.PrimArray (PrimArray)
import Data.Primitive.SmallArray
import Data.Primitive.MutVar
import Data.Primitive.Types (Prim)
import Foreign.Storable (Storable)
import qualified Stepladder.Internal.Arena as A
import Stepladder.Internal.Decimal (decodeReal, decodeIntegralReal)
import Stepladder.Internal.Binary (packBinary)
import Stepladder.Internal.Scalar (ScalarCases(..))
import Stepladder.Internal.Scalar.Decode (decodeScalarWith, decodeIntegerWith, decodeReference64With, decodeStringWith)
import qualified Stepladder.Internal.Structure as S
import Stepladder.Model.Types (Ref(..))
import qualified Stepladder.Model.Types as Model

data DecodeError = Expected !String | InvalidScalar !String
  deriving (Eq, Show)

-- dispatch supplies a function closure. A strict function field makes GHC
-- defer Await construction in an updateable thunk; keep this field lazy.
data Progress s a
  = Await (S.Event -> STE DecodeError s (Progress s a))
  | Done !a

-- A forwarded event stays local until the first consuming operation. Threading
-- this state through CPS avoids rebuilding a suspended decoder's continuation.
data Input = Consumed | Pending !S.Event

newtype Decoder s a = Decoder
  (forall r. (a -> Input -> STE DecodeError s (Progress s r))
    -> Input -> STE DecodeError s (Progress s r))

deriving via (WrappedMonad (Decoder s)) instance Functor (Decoder s)
instance Applicative (Decoder s) where
  pure !value = Decoder $ \next !input -> next value input
  Decoder function <*> Decoder argument = Decoder $ \next ->
    function $ \ !f -> argument $ \ !value !input ->
      let !result = f value in next result input
instance Monad (Decoder s) where
  Decoder action >>= following = Decoder $ \next -> action $ \ !value ->
    case following value of Decoder rest -> rest next

start :: Decoder s a -> STE DecodeError s (Progress s a)
start (Decoder action) = action complete Consumed
  where
    complete !value Consumed = pure (Done value)
    complete _ (Pending _) = throwSTE (Expected "consumed input before completion")

feed :: Progress s a -> S.Event -> STE DecodeError s (Progress s a)
feed (Await consume) event = consume event
feed (Done _) _ = throwSTE (Expected "end of decoded value")

finish :: Progress s a -> STE DecodeError s a
finish (Done value) = pure value
finish (Await _) = throwSTE (Expected "remaining fields or closing event")

effect :: STE DecodeError s a -> Decoder s a
effect action = Decoder $ \next !input -> action >>= \ !value -> next value input

-- Dispatch consumes the event itself, or forwards that same event exactly once
-- to the selected decoder. This is committed lookahead, never backtracking.
dispatch :: (S.Event -> Decoder s a) -> Decoder s a
dispatch choose = Decoder $ \next !input ->
  let consume event = case choose event of Decoder selected -> selected next Consumed
  in case input of
    Pending event -> consume event
    Consumed -> pure (Await consume)

forward :: S.Event -> Decoder s a -> Decoder s a
forward event (Decoder action) = Decoder $ \next !input ->
  action (\ !value remaining -> case remaining of
    Consumed -> next value input
    Pending _ -> throwSTE (Expected "event-consuming element decoder")) (Pending event)

failure :: String -> Decoder s a
failure = effect . throwSTE . Expected

atom :: String -> (B.ByteString -> Either String a) -> Decoder s a
atom expected decode = dispatch $ \event -> case event of
  S.Atom path index buffer offset count ->
    either (\message -> effect $ throwSTE $ InvalidScalar $
      message ++ " at " ++ show path ++ " argument " ++ show index
        ++ " (token buffer byte " ++ show offset ++ ")")
      pure (decode (B.take count (B.drop offset buffer)))
  _ -> failure expected

reject :: r -> ScalarCases r
reject no = ScalarCases (const no) (const no) (const no) (const no)
  (const no) (const no) (const no) (const no) no no

text :: Decoder s Text
text = atom "STRING" $ decodeStringWith Left Right

textValue :: Decoder s Model.TextValue
textValue = atom "STRING or absent text" $ \spelling ->
  if spelling == "$" then Right Model.MissingText
  else decodeStringWith Left (Right . Model.SuppliedText) spelling

integer64 :: Decoder s Int64
integer64 = atom "INTEGER within Int64" $ decodeScalarWith Left
  ((reject (Left "expected INTEGER within Int64")) { integer64Case = Right })

integralNumber :: Decoder s Int64
integralNumber = atom "integral NUMBER within Int64" $ \spelling ->
  if B.elem 46 spelling then maybe (Left "expected integral NUMBER within Int64") Right
    (decodeIntegralReal spelling)
  else decodeScalarWith Left
    ((reject (Left "expected INTEGER within Int64")) { integer64Case = Right }) spelling

reference :: Decoder s (Ref entity)
reference = atom "entity reference within Int64" $
  decodeReference64With (Left "expected entity reference within Int64") (Right . Ref)

binary :: Decoder s Model.Binary
binary = atom "BINARY" $ decodeScalarWith Left
  ((reject (Left "expected BINARY")) { binaryCase = Right . packBinary })

real :: Decoder s Double
real = atom "REAL or INTEGER" $ \spelling ->
  if B.elem 46 spelling then either (Left . show) Right (decodeReal spelling) else
    decodeIntegerWith (Left "expected REAL or INTEGER")
      (Right . fromIntegral) (Right . fromInteger) spelling

optional :: Decoder s a -> Decoder s (Maybe a)
optional present = dispatch $ \event -> case event of
  S.Atom _ _ buffer offset count | count == 1 && B.index buffer offset == 36 -> pure Nothing
  _ -> Just <$> forward event present

-- | Retain a derived marker until a later component determines the effective
-- attribute declaration. The caller chooses the result representation. '$'
-- remains the supplied decoder's responsibility; it is distinct from '*'.
derivedOr :: a -> Decoder s a -> Decoder s a
derivedOr !derived supplied = dispatch $ \event -> case event of
  S.Atom _ _ buffer offset count | count == 1 && B.index buffer offset == 42 -> pure derived
  _ -> forward event supplied

-- | Construct a bounded numeric aggregate directly into its caller's fields.
-- The continuations choose the domain representation; no array or list is built.
real1To3 :: (Double -> a) -> (Double -> Double -> a)
         -> (Double -> Double -> Double -> a) -> Decoder s a
real1To3 one two three = dispatch $ \opening -> case opening of
  S.OpenAggregate path index -> do
    let next count done more = dispatch $ \event -> case event of
          S.CloseAggregate parent position supplied
            | parent == path && position == index && supplied == count -> pure done
            | otherwise -> failure "matching numeric aggregate closure"
          _ -> more event
    x <- real
    next 1 (one x) $ \second -> do
      y <- forward second real
      next 2 (two x y) $ \third -> do
        z <- forward third real
        next 3 (three x y z) (const (failure "at most three coordinates"))
  _ -> failure "numeric aggregate opening"

-- The structural recognizer owns paths and delimiter validity. This consumer
-- uses the aggregate's path to recognize its own closing event, while selected
-- element decoders own all events belonging to their nested values.
packedArray :: (Prim a, Storable a) => Decoder s a -> Decoder s (PrimArray a)
packedArray element = dispatch $ \event -> case event of
  S.OpenAggregate path index -> do
    buffer <- effect A.new
    let more !count = dispatch $ \item -> case item of
          S.CloseAggregate parent position supplied
            | parent == path && position == index && supplied == count -> effect (A.snapshotPrim buffer)
          S.CloseAggregate {} -> failure "matching aggregate closure"
          _ -> do
            value <- forward item element
            _ <- effect (A.append buffer value)
            more (count + 1)
    more 0
  _ -> failure "aggregate opening"

-- Boxed storage is only for variable-sized fields, such as packed spline rows.
-- Elements are already constructed domain values, never generic parameter nodes.
array :: Decoder s a -> Decoder s (SmallArray a)
array element = dispatch $ \event -> case event of
  S.OpenAggregate path index -> do
    initial <- effect (newSmallArray 8 (error "uninitialized aggregate slot"))
    root <- effect (newMutVar initial)
    let more !count = dispatch $ \item -> case item of
          S.CloseAggregate parent position supplied
            | parent == path && position == index && supplied == count -> effect $ do
                buffer <- readMutVar root
                freezeSmallArray buffer 0 count
          S.CloseAggregate {} -> failure "matching aggregate closure"
          _ -> do
            value <- forward item element
            effect $ do
              buffer <- readMutVar root
              capacity <- getSizeofSmallMutableArray buffer
              target <- if count < capacity then pure buffer else do
                grown <- newSmallArray (capacity * 2) (error "uninitialized aggregate slot")
                copySmallMutableArray grown 0 buffer 0 count
                writeMutVar root grown
                pure grown
              writeSmallArray target count value
            more (count + 1)
    more 0
  _ -> failure "aggregate opening"

symbol :: B.ByteString -> Decoder s ()
symbol expected = atom (show expected) $ \actual ->
  if actual == expected then Right () else Left ("expected " ++ show expected)

enumeration :: String -> Map.Map B.ByteString a -> Decoder s a
enumeration expected choices = atom expected $ \spelling ->
  if B.length spelling >= 3 && B.head spelling == 46 && B.last spelling == 46
    then maybe (Left expected) Right (Map.lookup (B.init (B.tail spelling)) choices)
    else Left expected

select :: String -> Maybe (Decoder s a) -> Map.Map B.ByteString (Decoder s a) -> Decoder s a
select expected referenceBranch alternatives = dispatch $ \event -> case event of
  S.Atom _ _ buffer offset count | count > 0 && B.index buffer offset == 35 ->
    maybe (failure expected) (forward event) referenceBranch
  S.OpenTyped path index name -> case Map.lookup name alternatives of
    Nothing -> failure expected
    Just chosen -> do
      value <- chosen
      dispatch $ \closing -> case closing of
        S.CloseTyped parent position | parent == path && position == index -> pure value
        _ -> failure "matching typed-parameter closure"
  _ -> failure expected

boolean :: Decoder s Bool
boolean = enumeration "BOOLEAN" (Map.fromList [("F", False), ("T", True)])

logical :: Decoder s Model.Logical
logical = enumeration "LOGICAL" (Map.fromList
  [("F", Model.FalseValue), ("U", Model.UnknownValue), ("T", Model.TrueValue)])

number :: Decoder s Model.Number
number = dispatch $ \event -> case event of
  S.Atom _ _ buffer offset count
    | B.elem 46 (B.take count (B.drop offset buffer)) -> Model.RealNumber <$> forward event real
    | otherwise -> Model.IntegralNumber <$> forward event integer64
  _ -> failure "NUMBER"

-- Generated entity field decoders do not consume punctuation. Exactly one
-- EndArguments event closes the record after the selected fields complete.
arguments :: Int -> Decoder s a -> Decoder s a
arguments arity fields = do
  value <- fields
  dispatch $ \event -> case event of
    S.EndArguments count | count == arity -> pure value
    _ -> failure "record argument count and closure"
