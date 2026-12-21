{-# LANGUAGE BangPatterns #-}
-- Private, write-once string storage for constructor-only model loading.
module Stepladder.Internal.StringPool
  ( Pool, new, newSized, stage, finish, statistics ) where

import Control.Monad (foldM, unless, when)
import Control.Monad.Primitive (stToPrim, touch)
import Control.Monad.STE
import qualified Data.ByteString as B
import qualified Data.ByteString.Internal as BI
import Data.Primitive.MutVar
import Data.Primitive.PrimArray
import Data.Primitive.SmallArray
import qualified Data.Text as T
import qualified Data.Text.Array as A
import Data.Text.Internal (Text(..))
import Foreign.ForeignPtr.Unsafe (unsafeForeignPtrToPtr)
import Foreign.Ptr (plusPtr)
import Stepladder.Internal.Scalar.Decode (decodeStringWith)

-- Three unboxed Ints per nonempty range: source owner, byte offset, byte
-- length. Destination offsets are prefix sums. ASCII retains an input owner;
-- escaped/Unicode strings are decoded once, at their original error position,
-- then retain the decoded backing array until the copy pass. No second parser.
data Source = Bytes !B.ByteString | Decoded !A.Array
data Segment s = Segment !(A.MArray s) !A.Array !Int
  !(MutablePrimArray s Int) !(MutVar s (MutablePrimArray s Int))
data Pool s = Pool !Int !(MutVar s (Segment s)) !(MutVar s [Segment s])
  !(MutVar s (SmallMutableArray s Source))
  !(MutVar s B.ByteString) !(MutablePrimArray s Int)

new :: STE e s (Pool s)
new = newSized (10 * 1024 * 1024)

-- Small capacities exercise slab boundaries in tests, not a loader option.
newSized :: Int -> STE e s (Pool s)
newSized capacity
  | capacity <= 0 = error "StringPool.newSized: nonpositive capacity"
  | otherwise = do
      first <- segment 0
      current <- newMutVar first
      segments <- newMutVar []
      owners <- newSmallArray 8 (Bytes B.empty) >>= newMutVar
      previous <- newMutVar B.empty
      counters <- newPrimArray 3
      setPrimArray counters 0 3 0
      pure (Pool capacity current segments owners previous counters)

segment :: Int -> STE e s (Segment s)
segment capacity = do
  target <- stToPrim (A.new capacity)
  -- Trusted early view, not publication. Only constructor assembly may use
  -- these slices before finish; no character read, equality, encoder or user
  -- callback may observe them. The extent never changes, every exposed byte
  -- is written once, and finish precedes escape from the loader's STE scope.
  view <- stToPrim (A.unsafeFreeze target)
  counters <- newPrimArray 2
  setPrimArray counters 0 2 0
  rows <- newPrimArray 0 >>= newMutVar
  pure (Segment target view capacity counters rows)

-- This is intentionally internal: the returned Text is not readable until
-- finish. Empty strings use the ordinary shared empty Text and need no row.
-- Law: finish followed by observation equals decodeStringWith on the span.
stage :: Pool s -> B.ByteString -> Int -> Int -> STE e s (Either String Text)
stage pool@(Pool _ _ _ _ _ status) bytes start count = do
  sealed <- readPrimArray status 2
  when (sealed /= 0) (error "StringPool.stage: sealed pool")
  if start < 0 || count < 0 || start > B.length bytes - count then
    error "StringPool.stage: span outside source"
  else if count < 2 || B.index bytes start /= 39 || B.index bytes (start + count - 1) /= 39 then
    pure (Left "expected STRING")
  else if B.all ascii body then
    if count == 2 then pure (Right T.empty) else do
      source <- owner pool bytes
      Right <$> reserve pool source (start + 1) (count - 2)
  else case decodeStringWith Left Right spelling of
    Left diagnostic -> pure (Left diagnostic)
    Right (Text array offset width)
      | width == 0 -> pure (Right T.empty)
      | otherwise -> do
          source <- retain pool (Decoded array)
          Right <$> reserve pool source offset width
  where
    spelling = B.take count (B.drop start bytes)
    body = B.take (count - 2) (B.drop (start + 1) bytes)
    ascii c = c >= 32 && c <= 126 && c /= 39 && c /= 92

reserve :: Pool s -> Int -> Int -> Int -> STE e s Text
reserve (Pool capacity current segments _ _ _) source start width = do
  old@(Segment _ _ limit counters _) <- readMutVar current
  used <- readPrimArray counters 0
  target <- if width <= limit - used then pure old else do
    fresh <- segment (max capacity width)
    modifyMutVar' segments (fresh :)
    writeMutVar current fresh
    pure fresh
  let Segment _ view _ counts rowRoot = target
  offset <- readPrimArray counts 0
  count <- readPrimArray counts 1
  rows <- readMutVar rowRoot
  slots <- getSizeofMutablePrimArray rows
  storage <- if count < slots `quot` 3 then pure rows else do
    grown <- newPrimArray (max 192 (2 * slots))
    copyMutablePrimArray grown 0 rows 0 (3 * count)
    writeMutVar rowRoot grown
    pure grown
  writePrimArray storage (3 * count) source
  writePrimArray storage (3 * count + 1) start
  writePrimArray storage (3 * count + 2) width
  writePrimArray counts 0 (offset + width)
  writePrimArray counts 1 (count + 1)
  pure (Text view offset width)

owner :: Pool s -> B.ByteString -> STE e s Int
owner pool@(Pool _ _ _ _ previous counters) !bytes = do
  lastBytes <- readMutVar previous
  count <- readPrimArray counters 0
  -- Compare stable ForeignPtr ranges, not ByteString header identity: GHC may
  -- rebox a header. The retained owner prevents address reuse until replay.
  let (fp, offset, size) = BI.toForeignPtr bytes
      (lastFP, lastOffset, lastSize) = BI.toForeignPtr lastBytes
      same = size == lastSize && unsafeForeignPtrToPtr fp `plusPtr` offset
                               == unsafeForeignPtrToPtr lastFP `plusPtr` lastOffset
  if count /= 0 && same
    then readPrimArray counters 1
    else do
      index <- retain pool (Bytes bytes)
      writeMutVar previous bytes
      writePrimArray counters 1 index
      pure index

retain :: Pool s -> Source -> STE e s Int
retain (Pool _ _ _ roots _ counters) source = do
  count <- readPrimArray counters 0
  old <- readMutVar roots
  capacity <- getSizeofSmallMutableArray old
  buffer <- if count < capacity then pure old else do
    grown <- newSmallArray (2 * capacity) (Bytes B.empty)
    copySmallMutableArray grown 0 old 0 count
    writeMutVar roots grown
    pure grown
  writeSmallArray buffer count source
  writePrimArray counters 0 (count + 1)
  pure count

finish :: Pool s -> STE e s ()
finish (Pool _ _ segments roots _ status) = do
  sealed <- readPrimArray status 2
  when (sealed == 0) $ do
    sources <- readMutVar roots
    slabs <- reverse <$> readMutVar segments
    mapM_ (materialize sources) slabs
    writePrimArray status 2 1

materialize :: SmallMutableArray s Source -> Segment s -> STE e s ()
materialize sources (Segment target _ _ counters rowRoot) = do
  rows <- readMutVar rowRoot
  count <- readPrimArray counters 1
  total <- readPrimArray counters 0
  let fill !index !offset
        | index == count = unless (offset == total) (error "StringPool: extent mismatch")
        | otherwise = do
            source <- readPrimArray rows (3 * index) >>= readSmallArray sources
            start <- readPrimArray rows (3 * index + 1)
            width <- readPrimArray rows (3 * index + 2)
            case source of
              Bytes bytes -> do
                let (fp, base, _) = BI.toForeignPtr bytes
                stToPrim (A.copyFromPointer target offset
                  (unsafeForeignPtrToPtr fp `plusPtr` (base + start)) width)
                touch bytes
              Decoded array -> stToPrim (A.copyI width target offset array start)
            fill (index + 1) (offset + width)
  fill 0 0
  -- Re-establish the ordinary immutable boundary after all writes. No mutable
  -- array, source-owner registry or range log is retained by the final Texts.
  _ <- stToPrim (A.unsafeFreeze target)
  pure ()

-- (source owners, nonempty ranges, used bytes, allocated pooled bytes).
statistics :: Pool s -> STE e s (Int, Int, Int, Int)
statistics (Pool _ _ root _ _ counters) = do
  owners <- readPrimArray counters 0
  slabs <- readMutVar root
  let add (!ranges, !bytes, !capacity) (Segment _ _ size counts _) = do
        used <- readPrimArray counts 0
        count <- readPrimArray counts 1
        pure (ranges + count, bytes + used, capacity + size)
  (ranges, bytes, capacity) <- foldM add (0,0,0) slabs
  pure (owners, ranges, bytes, capacity)
