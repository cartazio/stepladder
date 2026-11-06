{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
-- Author: Carter Schonwald
-- A growable flat arena. Mutable ownership remains inside the STE scope;
-- freezing copies exactly the occupied prefix, so subsequent writes cannot
-- mutate a previously returned snapshot.
module Stepladder.Internal.Arena (Arena, build, new, append, snapshot, at, Bounds (..)) where

import Control.Monad.STE
import Data.Primitive.PrimArray
import Data.Primitive.MutVar

data Bounds = BadIndex !Int !Int deriving (Eq, Show)
-- The counter is unboxed mutable storage. Appending must not allocate a fresh
-- boxed descriptor for every word; only growth replaces the buffer reference.
data Arena s = Arena !(MutVar s (MutablePrimArray s Int)) !(MutablePrimArray s Int)

-- | Finalize an exclusively scoped builder without copying its occupied data.
-- The callback cannot return the arena or perform writes after finalization.
-- Snapshots taken inside it remain independent copies.
build :: (forall s. Arena s -> STE e s ()) -> Either e (PrimArray Int)
build populate = handleSTE id $ do
  arena@(Arena ref counter) <- new
  populate arena
  buffer <- readMutVar ref
  used <- readPrimArray counter 0
  shrinkMutablePrimArray buffer used
  unsafeFreezePrimArray buffer

new :: STE e s (Arena s)
new = do
  a <- newPrimArray 16
  used <- newPrimArray 1
  writePrimArray used 0 0
  ref <- newMutVar a
  pure (Arena ref used)

append :: Arena s -> Int -> STE e s Int
append (Arena ref counter) !value = do
  old <- readMutVar ref
  used <- readPrimArray counter 0
  capacity <- getSizeofMutablePrimArray old
  a <- if used == capacity
    then do
      let capacity' = capacity * 2
      a <- newPrimArray capacity'
      copyMutablePrimArray a 0 old 0 used
      writeMutVar ref a
      pure a
    else pure old
  writePrimArray a used value
  writePrimArray counter 0 (used + 1)
  pure used

snapshot :: Arena s -> STE e s (PrimArray Int)
snapshot (Arena ref counter) = do
  a <- readMutVar ref
  used <- readPrimArray counter 0
  freezePrimArray a 0 used

at :: Arena s -> Int -> STE Bounds s Int
at (Arena ref counter) i = do
  a <- readMutVar ref
  used <- readPrimArray counter 0
  if i < 0 || i >= used
    then throwSTE (BadIndex i used)
    else readPrimArray a i
