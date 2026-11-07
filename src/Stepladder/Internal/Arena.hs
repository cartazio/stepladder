{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
-- Author: Carter Schonwald
-- Packed skew-binary buffers, newest first. Each buffer preserves append order.
-- An insertion merges only the first two buffers, and only when sizes agree.
module Stepladder.Internal.Arena (Arena, Buffer, build, buildWith, new, append, snapshot, at, Bounds (..)) where

import Control.Monad.STE
import Data.Primitive.PrimArray
import Data.Primitive.MutVar
import Data.Primitive.Types (Prim)

data Bounds = BadIndex !Int !Int deriving (Eq, Show)

-- Sizes are 2^k - 1, nondecreasing from the front. Only the first two
-- buffers may have equal size. Completed arrays are never mutated.
data Buffers a = End | Packed !Int !(PrimArray a) !(Buffers a)
data Buffer s a = Buffer !(MutVar s (Buffers a)) !(MutablePrimArray s Int)
type Arena s = Buffer s Int

build :: Prim a => (forall s. Buffer s a -> STE e s ()) -> Either e (PrimArray a)
build populate = fst <$> buildWith populate

-- | Finalize into append order. A sole packed buffer needs no copy.
buildWith :: Prim a => (forall s. Buffer s a -> STE e s b) -> Either e (PrimArray a, b)
buildWith populate = handleSTE id $ do
  arena <- new
  result <- populate arena
  frozen <- snapshot arena
  pure (frozen, result)

new :: Prim a => STE e s (Buffer s a)
new = do
  buffers <- newMutVar End
  used <- newPrimArray 1
  writePrimArray used 0 0
  pure (Buffer buffers used)

append :: Prim a => Buffer s a -> a -> STE e s Int
append (Buffer ref counter) !value = do
  buffers <- readMutVar ref
  used <- readPrimArray counter 0
  next <- case buffers of
    Packed width newer (Packed otherWidth older rest)
      | width == otherWidth -> do
          let size = 2 * width + 1
          merged <- newPrimArray size
          copyPrimArray merged 0 older 0 width
          copyPrimArray merged width newer 0 width
          writePrimArray merged (size - 1) value
          frozen <- unsafeFreezePrimArray merged
          pure (Packed size frozen rest)
    _ -> do
      single <- newPrimArray 1
      writePrimArray single 0 value
      frozen <- unsafeFreezePrimArray single
      pure (Packed 1 frozen buffers)
  writeMutVar ref next
  writePrimArray counter 0 (used + 1)
  pure used

-- | Immutable snapshots remain valid after subsequent appends.
snapshot :: Prim a => Buffer s a -> STE e s (PrimArray a)
snapshot (Buffer ref counter) = do
  buffers <- readMutVar ref
  case buffers of
    Packed _ array End -> pure array
    _ -> do
      used <- readPrimArray counter 0
      result <- newPrimArray used
      let copyBuffers !_ End = pure ()
          copyBuffers !end (Packed size array rest) = do
            let start = end - size
            copyPrimArray result start array 0 size
            copyBuffers start rest
      copyBuffers used buffers
      unsafeFreezePrimArray result

at :: Prim a => Buffer s a -> Int -> STE Bounds s a
at (Buffer ref counter) i = do
  used <- readPrimArray counter 0
  if i < 0 || i >= used
    then throwSTE (BadIndex i used)
    else do
      buffers <- readMutVar ref
      let findBuffer !_ End = throwSTE (BadIndex i used)
          findBuffer !end (Packed size array rest)
            | i >= end - size = pure (indexPrimArray array (i - end + size))
            | otherwise = findBuffer (end - size) rest
      findBuffer used buffers
