{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE Strict #-}
{-# LANGUAGE RankNTypes #-}
{-# LANGUAGE UnboxedTuples #-}
{-# LANGUAGE UnboxedSums #-}
{-# LANGUAGE PatternSynonyms #-}
-- Author: Carter Schonwald
-- Incremental parameter structure after a record's opening parenthesis.
-- The document driver owns entity/record framing. Scalar interpretation belongs
-- to the consumer: schema-directed builders need not construct generic Values.
module Stepladder.Internal.Structure
  ( Structure, initial, complete, finish, step, stepWith, stepC, transition, Transition
  , pattern Rejected, pattern Advanced, pattern Emitted
  , Path(..), Event(..), StructureError(..)
  ) where

import qualified Data.ByteString as B
import Data.Word (Word8)

-- | Shared prefixes. Siblings use the same Path and distinct argument indices;
-- a path node is allocated only when entering an aggregate or typed parameter.
data Path = Root | AggregateAt !Path !Int | TypedAt !Path !Int !B.ByteString
  deriving (Eq, Show)

data Event
  = Atom !Path !Int !B.ByteString !Int !Int -- ^ Prefix, index, buffer, start, length.
  | OpenAggregate !Path !Int
  | CloseAggregate !Path !Int !Int -- ^ Prefix, index, element count.
  | OpenTyped !Path !Int !B.ByteString
  | CloseTyped !Path !Int
  | EndArguments !Int
  deriving (Eq, Show)

-- A completed nested value always resumes at a separator.
data Frame = Frame !Path !Int !Parent
data Parent
  = Top
  | AggregateParent {-# UNPACK #-} !Frame
  | TypedParent {-# UNPACK #-} !Frame
-- Keep active fields directly in the state. Frame objects are saved only when
-- descending, never reconstructed merely to pass an active state to a helper.
data Structure
  = TypedOpening !Frame !B.ByteString
  | Complete
  | Separator !Path !Int !Parent
  | NextValue !Path !Int !Parent
  | FirstValue !Path !Int !Parent

data StructureError = StructureError !Int !String deriving (Eq, Show)

initial :: Structure
initial = FirstValue Root 0 Top

complete :: Structure -> Bool
complete Complete = True
complete _ = False

finish :: Int -> Structure -> Either StructureError ()
finish _ Complete = Right ()
finish offset _ = Left (StructureError offset "unfinished record arguments")

-- | Consume exactly one lexer span. A successfully closed record is explicit;
-- further tokens must be handled by the enclosing document state machine.
step :: Monad m
     => (a -> Event -> m a) -> a -> Structure
     -> Int -> B.ByteString -> Int -> Int
     -> m (Either StructureError (Structure, a))
step = stepWith (pure . Left) (\state acc -> pure (Right (state, acc)))

-- | Continuation form avoids allocating an intermediate result at each token
-- when composing this machine with document framing and semantic consumers.
stepWith :: Monad m
         => (StructureError -> m r) -> (Structure -> a -> m r)
         -> (a -> Event -> m a) -> a -> Structure
         -> Int -> B.ByteString -> Int -> Int -> m r
stepWith failure success consume = stepC failure success
  (\acc event next -> consume acc event >>= next)

-- | Both the event consumer and the state transition return by continuation.
stepC :: (StructureError -> m r) -> (Structure -> a -> m r)
      -> (forall q. a -> Event -> (a -> m q) -> m q)
      -> a -> Structure -> Int -> B.ByteString -> Int -> Int -> m r
stepC failure success consume !acc structure offset buffer start count =
  case transition structure offset buffer start count of
    Rejected err -> failure err
    Advanced next -> success next acc
    Emitted event next -> consume acc event (\ !updated -> success next updated)

type Transition = (# StructureError | Structure | (# Event, Structure #) #)

pattern Rejected :: StructureError -> Transition
pattern Rejected err <- (# err | | #) where
  Rejected !err = (# err | | #)

pattern Advanced :: Structure -> Transition
pattern Advanced next <- (# | next | #) where
  Advanced !next = (# | next | #)

pattern Emitted :: Event -> Structure -> Transition
pattern Emitted event next <- (# | | (# event, next #) #) where
  Emitted !event !next = (# | | (# event, next #) #)
{-# COMPLETE Rejected, Advanced, Emitted #-}

transition :: Structure -> Int -> B.ByteString -> Int -> Int -> Transition
transition structure offset buffer start count
  | start < 0 || count <= 0 || start > B.length buffer - count =
      Rejected (StructureError offset "invalid token span")
  | otherwise = stepValid structure offset buffer start count (B.index buffer start)

-- The entry point checks the span before this strict byte argument is evaluated.
stepValid :: Structure -> Int -> B.ByteString -> Int -> Int -> Word8 -> Transition
stepValid structure offset buffer start count byte = case structure of
      Complete -> bad "token after closed record arguments"
      TypedOpening frame@(Frame path index _) name
        | singleton 40 -> emit (OpenTyped path index name)
            (NextValue (TypedAt path index name) 0 (TypedParent frame))
        | otherwise -> bad "expected opening parenthesis after type name"
      Separator path index parent
          | singleton 41 -> close index parent
          | singleton 44 -> case parent of
              TypedParent _ -> bad "typed parameter has exactly one argument"
              _ -> success (NextValue path index parent)
          | otherwise -> bad "expected comma or closing parenthesis"
      FirstValue path index parent
          | singleton 41 -> close index parent
          | otherwise -> value path index parent
      NextValue path index parent -> value path index parent
  where
    failure = Rejected
    success = Advanced
    emit = Emitted
    singleton wanted = count == 1 && byte == wanted
    bad message = failure (StructureError offset message)
    value path index parent
      | singleton 40 = emit (OpenAggregate path index)
          (FirstValue (AggregateAt path index) 0
            (AggregateParent (Frame path index parent)))
      | upper byte || byte == 33 =
          let name = B.take count (B.drop start buffer)
              body = if byte == 33 then B.drop 1 name else name
          in case B.uncons body of
            Just (first, rest) | upper first && B.all nameByte rest ->
              success (TypedOpening (Frame path index parent) (B.copy name))
            _ -> bad "invalid typed parameter name"
      | byte `elem` [35,64,39,34,46,43,45] || digit byte || singleton 36 || singleton 42 =
          emit (Atom path index buffer start count) (Separator path (index+1) parent)
      | otherwise = bad "expected parameter"
    close count' parent = case parent of
      Top -> emit (EndArguments count') Complete
      AggregateParent outer@(Frame path index _) ->
        emit (CloseAggregate path index count') (resume outer)
      TypedParent outer@(Frame path index _) ->
        emit (CloseTyped path index) (resume outer)
    resume (Frame path index parent) = Separator path (index+1) parent
    upper c = c >= 65 && c <= 90 || c == 95
    digit c = c >= 48 && c <= 57
    nameByte c = upper c || digit c
