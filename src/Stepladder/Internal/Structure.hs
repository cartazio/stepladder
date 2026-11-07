{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE Strict #-}
{-# LANGUAGE RankNTypes #-}
-- Author: Carter Schonwald
-- Incremental parameter structure after a record's opening parenthesis.
-- The document driver owns entity/record framing. Scalar interpretation belongs
-- to the consumer: schema-directed builders need not construct generic Values.
module Stepladder.Internal.Structure
  ( Structure, initial, complete, finish, step, stepWith, stepC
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

data Expect = FirstValue | NextValue | Separator
data Frame = Frame !Path !Int !Expect !Parent
data Parent = Top | AggregateParent !Frame | TypedParent !Frame
-- Keep active fields directly in the state. Frame objects are saved only when
-- descending, never reconstructed merely to pass an active state to a helper.
data Structure = Reading !Path !Int !Expect !Parent | TypedOpening !Frame !B.ByteString | Complete

data StructureError = StructureError !Int !String deriving (Eq, Show)

initial :: Structure
initial = Reading Root 0 FirstValue Top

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
stepC failure success consume !acc structure offset buffer start count
  | start < 0 || count <= 0 || start > B.length buffer - count =
      failure (StructureError offset "invalid token span")
  | otherwise = stepValid failure success consume acc structure offset buffer start count (B.index buffer start)

-- The entry point checks the span before this strict byte argument is evaluated.
stepValid :: (StructureError -> m r) -> (Structure -> a -> m r)
          -> (forall q. a -> Event -> (a -> m q) -> m q) -> a -> Structure
          -> Int -> B.ByteString -> Int -> Int -> Word8 -> m r
stepValid failure success consume acc structure offset buffer start count byte = case structure of
      Complete -> bad "token after closed record arguments"
      TypedOpening frame@(Frame path index _ _) name
        | singleton 40 -> consume acc (OpenTyped path index name) $
            success (Reading (TypedAt path index name) 0 NextValue (TypedParent frame))
        | otherwise -> bad "expected opening parenthesis after type name"
      Reading path index expected parent -> case expected of
        Separator
          | singleton 41 -> close index parent
          | singleton 44 -> case parent of
              TypedParent _ -> bad "typed parameter has exactly one argument"
              _ -> success (Reading path index NextValue parent) acc
          | otherwise -> bad "expected comma or closing parenthesis"
        FirstValue
          | singleton 41 -> close index parent
          | otherwise -> value path index expected parent
        NextValue -> value path index expected parent
  where
    singleton wanted = count == 1 && byte == wanted
    bad message = failure (StructureError offset message)
    value path index expected parent
      | singleton 40 = consume acc (OpenAggregate path index) $
          success (Reading (AggregateAt path index) 0 FirstValue
            (AggregateParent (Frame path index expected parent)))
      | upper byte || byte == 33 =
          let name = B.take count (B.drop start buffer)
              body = if byte == 33 then B.drop 1 name else name
          in case B.uncons body of
            Just (first, rest) | upper first && B.all nameByte rest ->
              success (TypedOpening (Frame path index expected parent) (B.copy name)) acc
            _ -> bad "invalid typed parameter name"
      | byte `elem` [35,64,39,34,46,43,45] || digit byte || singleton 36 || singleton 42 =
          consume acc (Atom path index buffer start count) (success (Reading path (index+1) Separator parent))
      | otherwise = bad "expected parameter"
    close count' parent = case parent of
      Top -> consume acc (EndArguments count') (success Complete)
      AggregateParent outer@(Frame path index _ _) ->
        consume acc (CloseAggregate path index count') (success (resume outer))
      TypedParent outer@(Frame path index _ _) ->
        consume acc (CloseTyped path index) (success (resume outer))
    resume (Frame path index _ parent) = Reading path (index+1) Separator parent
    upper c = c >= 65 && c <= 90 || c == 95
    digit c = c >= 48 && c <= 57
    nameByte c = upper c || digit c
