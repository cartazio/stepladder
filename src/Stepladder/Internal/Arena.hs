{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- A growable flat arena. Mutable ownership remains inside the STE scope;
-- freezing copies exactly the occupied prefix, so subsequent writes cannot
-- mutate a previously returned snapshot.
module Stepladder.Internal.Arena (Arena, new, append, snapshot, at, Bounds (..)) where

import Control.Monad.STE
import Data.Primitive.PrimArray
import Data.Primitive.MutVar

data Bounds = BadIndex !Int !Int deriving (Eq, Show)
data Storage s = Storage !(MutablePrimArray s Int) !Int !Int
newtype Arena s = Arena (MutVar s (Storage s))

new :: STE e s (Arena s)
new = do
  a <- newPrimArray 16
  Arena <$> newMutVar (Storage a 0 16)

append :: Arena s -> Int -> STE e s Int
append (Arena ref) !value = do
  Storage old used capacity <- readMutVar ref
  (a, capacity') <- if used == capacity
    then do
      let capacity' = capacity * 2
      a <- newPrimArray capacity'
      copyMutablePrimArray a 0 old 0 used
      pure (a, capacity')
    else pure (old, capacity)
  writePrimArray a used value
  writeMutVar ref (Storage a (used + 1) capacity')
  pure used

snapshot :: Arena s -> STE e s (PrimArray Int)
snapshot (Arena ref) = do
  Storage a used _ <- readMutVar ref
  freezePrimArray a 0 used

at :: Arena s -> Int -> STE Bounds s Int
at (Arena ref) i = do
  Storage a used _ <- readMutVar ref
  if i < 0 || i >= used
    then throwSTE (BadIndex i used)
    else readPrimArray a i
