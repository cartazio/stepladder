{-# LANGUAGE CPP #-}
{-# LANGUAGE BangPatterns, RankNTypes, OverloadedStrings, DerivingVia, GADTs, UnboxedTuples #-}
-- Author: Carter Schonwald
-- Schema-selected construction from committed structure events. A suspension
-- owns only unfinished typed construction; it does not buffer tokens or values.
module Stepladder.Internal.EventDecoder
  ( Decoder, Suspension, DecodeError(..), run, resume, effect, complete
#ifdef POOLED_STRINGS
  , pooledText, pooledTextValue
#endif
  , atom, text, textValue, real, integer64, integralNumber, reference, optional, derivedOr, packedArray, array, arguments
  , symbol, enumeration, select, boolean, logical, number, binary, real1To3
  ) where

import Control.Monad.STE
import Control.Monad.STE.Internal (STE(..), unSTE)
import Control.Applicative (WrappedMonad(..))
import qualified Data.ByteString as B
import Data.Int (Int64)
import Data.Text (Text)
#ifdef SHARE_EMPTY_STRINGS
import qualified Data.Text as Text
#endif
#ifdef POOLED_STRINGS
import qualified Stepladder.Internal.StringPool as Pool
#endif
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

-- A forwarded event stays local until the first consuming operation. Threading
-- this state through CPS avoids rebuilding a suspended decoder's continuation.
data Input = Consumed | Pending !S.Event

newtype Decoder s a = Decoder
  (forall r. (a -> Input -> STE DecodeError s r)
    -> (Suspension s r -> STE DecodeError s r)
    -> Input -> STE DecodeError s r)

-- Suspensions retain typed environments, not event-entry closures. The caller
-- sink is retained only by general dispatch, which can suspend again.
data Suspension s r where
  AwaitAtom :: String -> (B.ByteString -> Either String a)
            -> (a -> Input -> STE DecodeError s r) -> Suspension s r
  AwaitDispatch :: (S.Event -> Decoder s a)
                -> (a -> Input -> STE DecodeError s r)
                -> (Suspension s r -> STE DecodeError s r) -> Suspension s r

  AwaitEndArguments :: Int -> a -> (a -> Input -> STE DecodeError s r)
                    -> Suspension s r

  AwaitPacked :: (Prim a, Storable a)
              => !S.Path -> {-# UNPACK #-} !Int -> {-# UNPACK #-} !Int
              -> A.Buffer s a -> Decoder s a
              -> (PrimArray a -> Input -> STE DecodeError s r)
              -> (Suspension s r -> STE DecodeError s r) -> Suspension s r

#ifdef POOLED_STRINGS
  AwaitPooled :: Pool.Pool s -> StringField a
              -> (a -> Input -> STE DecodeError s r) -> Suspension s r
#endif

resume :: (# Suspension s r, S.Event #)
       -> STE DecodeError s r
resume (# suspended, event #) = STE $ \state -> case suspended of
  AwaitAtom expected decode next ->
    unSTE (consumeAtom expected decode next event) state
#ifdef POOLED_STRINGS
  AwaitPooled pool field next -> unSTE (consumePooled (# pool, field, next, event #)) state
#endif
  AwaitDispatch choose next waiting -> case choose event of
    Decoder selected -> unSTE (selected next waiting Consumed) state
  AwaitEndArguments arity value next ->
    unSTE (endArguments (# arity, value, next, event #)) state
  AwaitPacked path index count buffer element next waiting ->
    unSTE (packedStep (# path, index, count, buffer, element, next, waiting, event #)) state

deriving via (WrappedMonad (Decoder s)) instance Functor (Decoder s)
instance Applicative (Decoder s) where
  pure !value = Decoder $ \next _ input -> STE $ \state ->
    case input of !ready -> unSTE (next value ready) state
  Decoder function <*> Decoder argument = Decoder $ \next waiting input -> STE $ \state ->
    let supplied f value rest = STE $ \s ->
          case value of
            !v -> case rest of
              !i -> let !result = f v in unSTE (next result i) s
        applied f remaining = STE $ \s -> case f of
          !ready -> unSTE (argument (supplied ready) waiting remaining) s
    in unSTE (function applied waiting input) state
instance Monad (Decoder s) where
  Decoder action >>= following = Decoder $ \next waiting input -> STE $ \state ->
    unSTE (action (\value remaining -> STE $ \s -> case value of
      !ready -> case following ready of
        Decoder rest -> unSTE (rest next waiting remaining) s) waiting input) state

-- | The caller handles suspension and completion in its own result type.
-- Bind composes completion; suspension retains that composed continuation.
run :: Decoder s a
    -> (Suspension s r -> STE DecodeError s r)
    -> (a -> STE DecodeError s r) -> STE DecodeError s r
run (Decoder action) waiting completed = STE $ \state ->
  unSTE (action complete waiting Consumed) state
  where
    complete value remaining = STE $ \s -> case value of
      !ready -> unSTE (case remaining of
        Consumed -> completed ready
        Pending _ -> throwSTE (Expected "consumed input before completion")) s

effect :: STE DecodeError s a -> Decoder s a
effect action = Decoder $ \next _ !input -> action >>= \ !value -> next value input

-- Dispatch consumes the event itself, or forwards that same event exactly once
-- to the selected decoder. This is committed lookahead, never backtracking.
dispatch :: (S.Event -> Decoder s a) -> Decoder s a
dispatch choose = Decoder $ \next waiting !input ->
  let consume event = case choose event of Decoder selected -> selected next waiting Consumed
  in case input of
    Pending event -> consume event
    Consumed -> waiting (AwaitDispatch choose next waiting)

forward :: S.Event -> Decoder s a -> Decoder s a
forward event (Decoder action) = Decoder $ \next waiting input -> STE $ \state ->
  case input of
    !ready ->
      let completed value remaining = STE $ \s -> case value of
            !v -> unSTE (case remaining of
              Consumed -> next v ready
              Pending _ -> throwSTE (Expected "event-consuming element decoder")) s
      in unSTE (action completed waiting (Pending event)) state

failure :: String -> Decoder s a
failure = effect . throwSTE . Expected

atom :: String -> (B.ByteString -> Either String a) -> Decoder s a
atom expected decode = Decoder $ \next waiting !input -> case input of
  Consumed -> waiting (AwaitAtom expected decode next)
  Pending event -> consumeAtom expected decode next event

consumeAtom :: String -> (B.ByteString -> Either String a)
            -> (a -> Input -> STE DecodeError s r) -> S.Event
            -> STE DecodeError s r
consumeAtom expected decode next event = STE $ \state -> unSTE (case event of
  S.Atom path index buffer offset count ->
    case decode (B.take count (B.drop offset buffer)) of
      Left message -> throwSTE $ InvalidScalar $
        message ++ " at " ++ show path ++ " argument " ++ show index
          ++ " (token buffer byte " ++ show offset ++ ")"
      Right !value -> next value Consumed
  _ -> throwSTE (Expected expected)) state

reject :: r -> ScalarCases r
reject no = ScalarCases (const no) (const no) (const no) (const no)
  (const no) (const no) (const no) (const no) no no

text :: Decoder s Text
text = atom "STRING" $ decodeStringWith Left Right

textValue :: Decoder s Model.TextValue
textValue = atom "STRING or absent text" $ \spelling ->
  if spelling == "$" then Right Model.MissingText
#ifdef SHARE_EMPTY_STRINGS
  else decodeStringWith Left (Right . suppliedText) spelling
#else
  else decodeStringWith Left (Right . Model.SuppliedText) spelling
#endif

-- Empty sharing is a compile-time control independent of pooled storage.
#if defined(SHARE_EMPTY_STRINGS) || defined(POOLED_STRINGS)
suppliedText :: Text -> Model.TextValue
#ifdef SHARE_EMPTY_STRINGS
suppliedText value | Text.null value = suppliedEmpty
                  | otherwise = Model.SuppliedText value
suppliedEmpty :: Model.TextValue
suppliedEmpty = Model.SuppliedText Text.empty
#else
suppliedText = Model.SuppliedText
#endif
#endif

#ifdef POOLED_STRINGS
data StringField a where
  PlainText :: StringField Text
  TextValueField :: StringField Model.TextValue

-- Internal constructor-only operations. The generated model loader owns the
-- pool and seals it before returning; ordinary decoder combinators are unchanged.
pooledText :: Pool.Pool s -> Decoder s Text
pooledText pool = pooledString pool PlainText

pooledTextValue :: Pool.Pool s -> Decoder s Model.TextValue
pooledTextValue pool = pooledString pool TextValueField

pooledString :: Pool.Pool s -> StringField a -> Decoder s a
pooledString pool field = Decoder $ \next waiting input -> case input of
  Consumed -> waiting (AwaitPooled pool field next)
  Pending event -> consumePooled (# pool, field, next, event #)

consumePooled :: (# Pool.Pool s, StringField a,
                   a -> Input -> STE DecodeError s r, S.Event #)
              -> STE DecodeError s r
consumePooled (# pool, field, next, event #) = STE $ \state -> unSTE (case event of
  S.Atom path index buffer offset count -> case field of
    TextValueField | count == 1 && B.index buffer offset == 36 ->
      next Model.MissingText Consumed
    _ -> do
      decoded <- Pool.stage pool buffer offset count
      case decoded of
        Left message -> throwSTE $ InvalidScalar $
          message ++ " at " ++ show path ++ " argument " ++ show index
            ++ " (token buffer byte " ++ show offset ++ ")"
        Right value -> case field of
          PlainText -> next value Consumed
          TextValueField -> next (suppliedText value) Consumed
  _ -> throwSTE (Expected (case field of
    PlainText -> "STRING"
    TextValueField -> "STRING or absent text"))) state

#endif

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
    let next count completed more = dispatch $ \event -> case event of
          S.CloseAggregate parent position supplied
            | parent == path && position == index && supplied == count -> pure completed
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
  S.OpenAggregate path index -> Decoder $ \next waiting _ -> do
    buffer <- A.new
    waiting (AwaitPacked path index 0 buffer element next waiting)
  _ -> failure "aggregate opening"

packedStep :: (Prim a, Storable a)
           => (# S.Path, Int, Int, A.Buffer s a, Decoder s a,
                 PrimArray a -> Input -> STE DecodeError s r,
                 Suspension s r -> STE DecodeError s r, S.Event #)
           -> STE DecodeError s r
packedStep (# path, index, count, buffer, element, next, waiting, event #) =
  STE $ \state -> unSTE (case event of
    S.CloseAggregate parent position supplied
      | parent == path && position == index && supplied == count -> do
          !values <- A.snapshotPrim buffer
          next values Consumed
    S.CloseAggregate {} -> throwSTE (Expected "matching aggregate closure")
    _ -> case element of
      Decoder action ->
        let completed value remaining = STE $ \s -> case value of
              !v -> unSTE (case remaining of
                Consumed -> do
                  _ <- A.append buffer v
                  waiting (AwaitPacked path index (count + 1) buffer element next waiting)
                Pending _ -> throwSTE (Expected "event-consuming element decoder")) s
        in action completed waiting (Pending event)) state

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
arguments arity (Decoder fields) = Decoder $ \next waiting input ->
  let completed !value remaining = case remaining of
        Consumed -> waiting (AwaitEndArguments arity value next)
        Pending event -> endArguments (# arity, value, next, event #)
  in STE $ \state -> case input of
       !ready -> unSTE (fields completed waiting ready) state

endArguments :: (# Int, a, a -> Input -> STE DecodeError s r, S.Event #)
             -> STE DecodeError s r
endArguments (# arity, value, next, event #) = STE $ \state ->
  unSTE (case event of
    S.EndArguments count | count == arity -> next value Consumed
    _ -> throwSTE (Expected "record argument count and closure")) state

-- Constructor-at-end return; strict checks remain under the state lambda.
-- Like pure for defined value/input, with an explicitly saturated STE handoff.
complete :: a -> Decoder s a
complete value = Decoder $ \next _ input -> STE $ \state ->
  case value of
    !ready -> case input of
      !remaining -> unSTE (next ready remaining) state
