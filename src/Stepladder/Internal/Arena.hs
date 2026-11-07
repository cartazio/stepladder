{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
-- Author: Carter Schonwald
-- Push-only packed construction. Completed chunks never move during append;
-- finalization flattens once for consumers that require contiguous storage.
module Stepladder.Internal.Arena (Arena, Buffer, build, buildWith, new, append, snapshot, at, Bounds (..)) where

import Control.Monad.STE
import Data.Bits ((.&.))
import Data.Primitive.PrimArray
import Data.Primitive.MutVar
import Data.Primitive.Types (Prim)

data Bounds = BadIndex !Int !Int deriving (Eq, Show)
-- Only sealing a chunk allocates a directory node. The counter is unboxed;
-- ordinary appends do not replace a boxed descriptor.
data Chunks s a = End | Chunk !(MutablePrimArray s a) !(Chunks s a)
data Buffer s a = Buffer
  !(MutVar s (MutablePrimArray s a))
  !(MutablePrimArray s Int)
  !(MutVar s (Chunks s a))
type Arena s = Buffer s Int

-- A trial construction granularity, in elements (32 KiB for scanner Ints).
-- Full-reader measurements determine whether this is worth retaining.
chunkSize :: Int
chunkSize = 4096

-- | Finalize an exclusively scoped builder.
-- The callback cannot return the arena or perform writes after finalization.
-- Snapshots taken inside it remain independent copies.
build :: Prim a => (forall s. Buffer s a -> STE e s ()) -> Either e (PrimArray a)
build populate = fst <$> buildWith populate

-- | Return a parser cursor or other immutable result along with the packed
-- output. Neither mutable storage nor its state token can escape the callback.
buildWith :: Prim a => (forall s. Buffer s a -> STE e s b) -> Either e (PrimArray a, b)
buildWith populate = handleSTE id $ do
  arena@(Buffer ref counter _) <- new
  result <- populate arena
  buffer <- readMutVar ref
  used <- readPrimArray counter 0
  frozen <- if used <= chunkSize
    then do
      shrinkMutablePrimArray buffer used
      unsafeFreezePrimArray buffer
    else snapshot arena
  pure (frozen, result)

new :: Prim a => STE e s (Buffer s a)
new = do
  a <- newPrimArray chunkSize
  used <- newPrimArray 1
  writePrimArray used 0 0
  ref <- newMutVar a
  chunks <- newMutVar End
  pure (Buffer ref used chunks)

append :: Prim a => Buffer s a -> a -> STE e s Int
append (Buffer ref counter chunks) !value = do
  old <- readMutVar ref
  used <- readPrimArray counter 0
  let offset = used .&. (chunkSize - 1)
  a <- if offset == 0 && used /= 0
    then do
      completed <- readMutVar chunks
      a <- newPrimArray chunkSize
      writeMutVar chunks (Chunk old completed)
      writeMutVar ref a
      pure a
    else pure old
  writePrimArray a offset value
  writePrimArray counter 0 (used + 1)
  pure used

snapshot :: Prim a => Buffer s a -> STE e s (PrimArray a)
snapshot (Buffer ref counter chunks) = do
  a <- readMutVar ref
  used <- readPrimArray counter 0
  completed <- readMutVar chunks
  result <- newPrimArray used
  let currentSize = if used == 0 then 0 else ((used - 1) .&. (chunkSize - 1)) + 1
      copyChunks !_ End = pure ()
      copyChunks !end (Chunk chunk rest) = do
        let start = end - chunkSize
        copyMutablePrimArray result start chunk 0 chunkSize
        copyChunks start rest
  copyMutablePrimArray result (used - currentSize) a 0 currentSize
  copyChunks (used - currentSize) completed
  unsafeFreezePrimArray result

at :: Prim a => Buffer s a -> Int -> STE Bounds s a
at (Buffer ref counter chunks) i = do
  a <- readMutVar ref
  used <- readPrimArray counter 0
  if i < 0 || i >= used
    then throwSTE (BadIndex i used)
    else do
      completed <- readMutVar chunks
      let currentSize = ((used - 1) .&. (chunkSize - 1)) + 1
          currentStart = used - currentSize
          findChunk !_ End = throwSTE (BadIndex i used)
          findChunk !end (Chunk chunk rest)
            | i >= end - chunkSize = readPrimArray chunk (i - end + chunkSize)
            | otherwise = findChunk (end - chunkSize) rest
      if i >= currentStart
        then readPrimArray a (i - currentStart)
        else findChunk currentStart completed
