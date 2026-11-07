{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
-- Author: Carter Schonwald
-- A growable flat arena. Mutable ownership remains inside the STE scope;
-- freezing copies exactly the occupied prefix, so subsequent writes cannot
-- mutate a previously returned snapshot.
module Stepladder.Internal.Arena (Arena, Buffer, build, buildWith, new, append, snapshot, at, Bounds (..)) where

import Control.Monad.STE
import Data.Primitive.PrimArray
import Data.Primitive.MutVar
import Data.Primitive.Types (Prim)

data Bounds = BadIndex !Int !Int deriving (Eq, Show)
-- The counter is unboxed mutable storage. Appending must not allocate a fresh
-- boxed descriptor for every word; only growth replaces the buffer reference.
data Buffer s a = Buffer !(MutVar s (MutablePrimArray s a)) !(MutablePrimArray s Int)
type Arena s = Buffer s Int

-- | Finalize an exclusively scoped builder without copying its occupied data.
-- The callback cannot return the arena or perform writes after finalization.
-- Snapshots taken inside it remain independent copies.
build :: Prim a => (forall s. Buffer s a -> STE e s ()) -> Either e (PrimArray a)
build populate = fst <$> buildWith populate
{-# INLINE build #-}

-- | Return a parser cursor or other immutable result along with the packed
-- output. Neither mutable storage nor its state token can escape the callback.
buildWith :: Prim a => (forall s. Buffer s a -> STE e s b) -> Either e (PrimArray a, b)
buildWith populate = handleSTE id $ do
  arena@(Buffer ref counter) <- new
  result <- populate arena
  buffer <- readMutVar ref
  used <- readPrimArray counter 0
  shrinkMutablePrimArray buffer used
  frozen <- unsafeFreezePrimArray buffer
  pure (frozen, result)
{-# INLINE buildWith #-}

new :: Prim a => STE e s (Buffer s a)
new = do
  a <- newPrimArray 16
  used <- newPrimArray 1
  writePrimArray used 0 0
  ref <- newMutVar a
  pure (Buffer ref used)
{-# INLINE new #-}

append :: Prim a => Buffer s a -> a -> STE e s Int
append (Buffer ref counter) !value = do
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
{-# INLINE append #-}

snapshot :: Prim a => Buffer s a -> STE e s (PrimArray a)
snapshot (Buffer ref counter) = do
  a <- readMutVar ref
  used <- readPrimArray counter 0
  freezePrimArray a 0 used

at :: Prim a => Buffer s a -> Int -> STE Bounds s a
at (Buffer ref counter) i = do
  a <- readMutVar ref
  used <- readPrimArray counter 0
  if i < 0 || i >= used
    then throwSTE (BadIndex i used)
    else readPrimArray a i
