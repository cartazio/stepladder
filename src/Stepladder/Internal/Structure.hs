{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Incremental parameter structure after a record's opening parenthesis.
-- The document driver owns entity/record framing. Scalar interpretation belongs
-- to the consumer: schema-directed builders need not construct generic Values.
module Stepladder.Internal.Structure
  ( Structure, initial, complete, finish, step
  , Path(..), Event(..), StructureError(..)
  ) where

import qualified Data.ByteString as B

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
data Structure = Reading !Frame | TypedOpening !Frame !B.ByteString | Complete

data StructureError = StructureError !Int !String deriving (Eq, Show)

initial :: Structure
initial = Reading (Frame Root 0 FirstValue Top)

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
step consume !acc structure offset buffer start count
  | start < 0 || count <= 0 || start > B.length buffer - count =
      pure (Left (StructureError offset "invalid token span"))
  | otherwise = case structure of
      Complete -> bad "token after closed record arguments"
      TypedOpening frame@(Frame path index _ _) name
        | singleton 40 -> do
            updated <- consume acc (OpenTyped path index name)
            pure (Right (Reading (Frame (TypedAt path index name) 0 NextValue (TypedParent frame)), updated))
        | otherwise -> bad "expected opening parenthesis after type name"
      Reading frame@(Frame path index expected parent) -> case expected of
        Separator
          | singleton 41 -> close frame
          | singleton 44 -> case parent of
              TypedParent _ -> bad "typed parameter has exactly one argument"
              _ -> pure (Right (Reading (Frame path index NextValue parent), acc))
          | otherwise -> bad "expected comma or closing parenthesis"
        FirstValue
          | singleton 41 -> close frame
          | otherwise -> value frame
        NextValue -> value frame
  where
    byte = B.index buffer start
    singleton wanted = count == 1 && byte == wanted
    bad message = pure (Left (StructureError offset message))
    value frame@(Frame path index _ parent)
      | singleton 40 = do
          updated <- consume acc (OpenAggregate path index)
          pure (Right (Reading (Frame (AggregateAt path index) 0 FirstValue (AggregateParent frame)), updated))
      | upper byte || byte == 33 =
          let name = B.take count (B.drop start buffer)
              body = if byte == 33 then B.drop 1 name else name
          in case B.uncons body of
            Just (first, rest) | upper first && B.all nameByte rest ->
              pure (Right (TypedOpening frame (B.copy name), acc))
            _ -> bad "invalid typed parameter name"
      | byte `elem` [35,64,39,34,46,43,45] || digit byte || singleton 36 || singleton 42 = do
          updated <- consume acc (Atom path index buffer start count)
          pure (Right (Reading (Frame path (index+1) Separator parent), updated))
      | otherwise = bad "expected parameter"
    close (Frame _ count' _ parent) = case parent of
      Top -> do
        updated <- consume acc (EndArguments count')
        pure (Right (Complete, updated))
      AggregateParent outer@(Frame path index _ _) -> do
        updated <- consume acc (CloseAggregate path index count')
        pure (Right (resume outer, updated))
      TypedParent outer@(Frame path index _ _) -> do
        updated <- consume acc (CloseTyped path index)
        pure (Right (resume outer, updated))
    resume (Frame path index _ parent) = Reading (Frame path (index+1) Separator parent)
    upper c = c >= 65 && c <= 90 || c == 95
    digit c = c >= 48 && c <= 57
    nameByte c = upper c || digit c
{-# INLINE step #-}
