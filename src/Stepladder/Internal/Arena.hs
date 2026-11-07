{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
{-# LANGUAGE ScopedTypeVariables #-}
-- Author: Carter Schonwald
-- A flat doubling buffer. Snapshots copy; scoped finalization transfers ownership.
module Stepladder.Internal.Arena (Arena, Buffer, build, buildWith, buildPrimWith, new, append, appendPair, snapshot, snapshotPrim, at, Bounds (..)) where

import Control.Monad.STE
import Data.Primitive.PrimArray
import Data.Primitive.MutVar
import Data.Primitive.Types (Prim)
import Control.Concurrent (yield)
import Control.Monad.Primitive (unsafeIOToPrim)
import Foreign.Storable (Storable, sizeOf)
import Foreign.ForeignPtr (withForeignPtr)
import Foreign.Marshal.Utils (copyBytes)
import Foreign.Ptr (plusPtr)
import qualified Data.Vector.Storable as V
import qualified Data.Vector.Storable.Mutable as MV

data Bounds = BadIndex !Int !Int deriving (Eq, Show)

-- Only growth replaces the descriptor; the append counter is unboxed.
data Buffer s a = Buffer !(MutVar s (MV.MVector s a)) !(MutablePrimArray s Int)
type Arena s = Buffer s Int

build :: Storable a => (forall s. Buffer s a -> STE e s ()) -> Either e (V.Vector a)
build populate = fst <$> buildWith populate

-- | Transfer the occupied prefix out of its exclusive scope without copying.
-- The vector retains spare capacity; ordinary snapshots remain independent.
buildWith :: Storable a => (forall s. Buffer s a -> STE e s b) -> Either e (V.Vector a, b)
buildWith populate = handleSTE id $ do
  arena@(Buffer ref counter) <- new
  result <- populate arena
  buffer <- readMutVar ref
  used <- readPrimArray counter 0
  frozen <- V.unsafeFreeze (MV.slice 0 used buffer)
  pure (frozen, result)

-- | Finalize directly to the numeric model's primitive representation.
-- The supported element types must have matching Prim and Storable layouts.
-- No intermediate flattened storable vector or element list is constructed.
buildPrimWith :: (Prim a, Storable a) => (forall s. Buffer s a -> STE e s b) -> Either e (PrimArray a, b)
buildPrimWith populate = handleSTE id $ do
  arena <- new
  result <- populate arena
  frozen <- snapshotPrim arena
  pure (frozen, result)

-- | Copy the occupied prefix into packed domain storage without an intermediate
-- flattened vector. Prim and Storable layouts must agree for the element type.
snapshotPrim :: (Prim a, Storable a) => Buffer s a -> STE e s (PrimArray a)
snapshotPrim (Buffer ref counter) = do
  buffer <- readMutVar ref
  used <- readPrimArray counter 0
  -- This temporary view never escapes and is only read during the copy.
  source <- V.unsafeFreeze (MV.slice 0 used buffer)
  unsafeIOToPrim $ do
    target <- newPrimArray used
    V.unsafeWith source $ \pointer -> copyPtrToMutablePrimArray target 0 pointer used
    unsafeFreezePrimArray target

new :: Storable a => STE e s (Buffer s a)
new = do
  -- Coordinates and directions commonly fit here; larger aggregates double.
  buffer <- MV.unsafeNew 4
  buffers <- newMutVar buffer
  used <- newPrimArray 1
  writePrimArray used 0 0
  pure (Buffer buffers used)

append :: Storable a => Buffer s a -> a -> STE e s Int
append (Buffer ref counter) !value = do
  old <- readMutVar ref
  used <- readPrimArray counter 0
  buffer <- if used == MV.length old
    then do
      grown <- MV.unsafeNew (2 * MV.length old)
      source <- V.unsafeFreeze old
      copyPacked (MV.slice 0 used grown) source
      writeMutVar ref grown
      pure grown
    else pure old
  MV.write buffer used value
  writePrimArray counter 0 (used + 1)
  pure used

-- | Publish a token span with one descriptor/counter read and update. The
-- scanner stores machine Int offsets; keeping that type concrete lets writes
-- compile directly instead of boxing pointers and indices for Storable calls.
-- This also supports an odd occupied prefix, with only one free slot remaining.
appendPair :: Arena s -> Int -> Int -> STE e s ()
appendPair (Buffer ref counter) !first !second = do
  old <- readMutVar ref
  used <- readPrimArray counter 0
  buffer <- if MV.length old - used < 2
    then do
      grown <- MV.unsafeNew (2 * MV.length old)
      source <- V.unsafeFreeze (MV.slice 0 used old)
      copyPacked (MV.slice 0 used grown) source
      writeMutVar ref grown
      pure grown
    else pure old
  MV.write buffer used first
  MV.write buffer (used + 1) second
  writePrimArray counter 0 (used + 2)

-- | Immutable snapshots remain valid after subsequent appends.
snapshot :: Storable a => Buffer s a -> STE e s (V.Vector a)
snapshot (Buffer ref counter) = do
  buffer <- readMutVar ref
  used <- readPrimArray counter 0
  result <- MV.unsafeNew used
  source <- V.unsafeFreeze (MV.slice 0 used buffer)
  copyPacked result source
  V.unsafeFreeze result

at :: Storable a => Buffer s a -> Int -> STE Bounds s a
at (Buffer ref counter) i = do
  used <- readPrimArray counter 0
  if i < 0 || i >= used
    then throwSTE (BadIndex i used)
    else do
      buffer <- readMutVar ref
      MV.read buffer i

-- Bound uninterrupted foreign-copy work. Yield only between large-copy chunks;
-- small buffers use a single bulk copy. This is a byte budget, not a time bound.
copyPacked :: forall a e s. Storable a => MV.MVector s a -> V.Vector a -> STE e s ()
copyPacked target source = unsafeIOToPrim $
  withForeignPtr targetRef $ \destination ->
  V.unsafeWith source $ \origin ->
    let go !offset
          | offset == bytes = pure ()
          | otherwise = do
              let width = min 32768 (bytes - offset)
                  next = offset + width
              copyBytes (destination `plusPtr` offset) (origin `plusPtr` offset) width
              if next < bytes then yield >> go next else pure ()
    in go 0
  where
    (targetRef, _) = MV.unsafeToForeignPtr0 target
    !bytes = V.length source * sizeOf (undefined :: a)
