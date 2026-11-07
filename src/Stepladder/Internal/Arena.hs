{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
{-# LANGUAGE ScopedTypeVariables #-}
-- Author: Carter Schonwald
-- Packed skew-binary buffers, newest first. Each buffer preserves append order.
-- An insertion merges only the first two buffers, and only when sizes agree.
module Stepladder.Internal.Arena (Arena, Buffer, build, buildWith, buildPrimWith, new, append, snapshot, snapshotPrim, at, Bounds (..)) where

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

-- Sizes are 2^k - 1, nondecreasing from the front. Only the first two
-- buffers may have equal size. Completed arrays are never mutated.
data Buffers a = End | Packed !Int !(V.Vector a) !(Buffers a)
data Buffer s a = Buffer !(MutVar s (Buffers a)) !(MutablePrimArray s Int)
type Arena s = Buffer s Int

build :: Storable a => (forall s. Buffer s a -> STE e s ()) -> Either e (V.Vector a)
build populate = fst <$> buildWith populate

-- | Finalize into append order. A sole packed buffer needs no copy.
buildWith :: Storable a => (forall s. Buffer s a -> STE e s b) -> Either e (V.Vector a, b)
buildWith populate = handleSTE id $ do
  arena <- new
  result <- populate arena
  frozen <- snapshot arena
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

-- | Copy completed buffers into packed domain storage without an intermediate
-- flattened vector. Prim and Storable layouts must agree for the element type.
snapshotPrim :: (Prim a, Storable a) => Buffer s a -> STE e s (PrimArray a)
snapshotPrim (Buffer ref counter) = do
  buffers <- readMutVar ref
  used <- readPrimArray counter 0
  unsafeIOToPrim $ do
    target <- newPrimArray used
    let copyBuffers !_ End = pure ()
        copyBuffers !end (Packed size array rest) = do
          let start = end - size
          V.unsafeWith array $ \pointer -> copyPtrToMutablePrimArray target start pointer size
          copyBuffers start rest
    copyBuffers used buffers
    unsafeFreezePrimArray target

new :: STE e s (Buffer s a)
new = do
  buffers <- newMutVar End
  used <- newPrimArray 1
  writePrimArray used 0 0
  pure (Buffer buffers used)

append :: Storable a => Buffer s a -> a -> STE e s Int
append (Buffer ref counter) !value = do
  buffers <- readMutVar ref
  used <- readPrimArray counter 0
  next <- case buffers of
    Packed width newer (Packed otherWidth older rest)
      | width == otherWidth -> do
          let size = 2 * width + 1
          -- Both copied ranges and the final value initialize the whole buffer.
          merged <- MV.unsafeNew size
          copyPacked (MV.slice 0 width merged) older
          copyPacked (MV.slice width width merged) newer
          MV.write merged (size - 1) value
          frozen <- V.unsafeFreeze merged
          pure (Packed size frozen rest)
    _ -> do
      single <- MV.unsafeNew 1
      MV.write single 0 value
      frozen <- V.unsafeFreeze single
      pure (Packed 1 frozen buffers)
  writeMutVar ref next
  writePrimArray counter 0 (used + 1)
  pure used

-- | Immutable snapshots remain valid after subsequent appends.
snapshot :: Storable a => Buffer s a -> STE e s (V.Vector a)
snapshot (Buffer ref counter) = do
  buffers <- readMutVar ref
  case buffers of
    Packed _ array End -> pure array
    _ -> do
      used <- readPrimArray counter 0
      -- The packed ranges partition [0, used); no uninitialized element escapes.
      result <- MV.unsafeNew used
      let copyBuffers !_ End = pure ()
          copyBuffers !end (Packed size array rest) = do
            let start = end - size
            copyPacked (MV.slice start size result) array
            copyBuffers start rest
      copyBuffers used buffers
      V.unsafeFreeze result

at :: Storable a => Buffer s a -> Int -> STE Bounds s a
at (Buffer ref counter) i = do
  used <- readPrimArray counter 0
  if i < 0 || i >= used
    then throwSTE (BadIndex i used)
    else do
      buffers <- readMutVar ref
      let findBuffer !_ End = throwSTE (BadIndex i used)
          findBuffer !end (Packed size array rest)
            | i >= end - size = pure (V.unsafeIndex array (i - end + size))
            | otherwise = findBuffer (end - size) rest
      findBuffer used buffers

-- Bound uninterrupted foreign-copy work. Yield only between large-copy chunks;
-- small carries use a single bulk copy. This is a byte budget, not a time bound.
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
