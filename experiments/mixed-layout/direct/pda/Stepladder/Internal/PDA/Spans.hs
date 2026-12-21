{-# LANGUAGE BangPatterns, DataKinds, MagicHash, StandaloneKindSignatures #-}
{-# LANGUAGE UnliftedDatatypes, UnliftedNewtypes, UnboxedTuples #-}
module Stepladder.Internal.PDA.Spans
  ( SourceOffset(..), DestinationOffset(..), ByteWidth(..), SpanStack(..)
  , RenderedStrings, TextSpan(..), TextValueSpan(..)
  , reserveCopy, reserveUtf8, materialize, renderText, renderTextValue
  ) where

import Control.Monad.Primitive (stToPrim, touch)
import Control.Monad.STE (STE)
import qualified Data.ByteString as B
import qualified Data.ByteString.Internal as B
import Data.Bits ((.&.), (.|.), shiftL, shiftR)
import qualified Data.Text.Array as A
import qualified Data.Text as T
import Data.Text.Internal (Text(..))
import Foreign.ForeignPtr.Unsafe (unsafeForeignPtrToPtr)
import Foreign.Ptr (plusPtr)
import GHC.Exts
  ( Int(I#), Int#, Word(W#), Word#, RuntimeRep(IntRep), TYPE, UnliftedType, (+#) )
import qualified Stepladder.Model.Types as M

type SourceOffset :: TYPE 'IntRep
newtype SourceOffset = SourceOffset { sourceOffset# :: Int# }

type DestinationOffset :: TYPE 'IntRep
newtype DestinationOffset = DestinationOffset { destinationOffset# :: Int# }

type ByteWidth :: TYPE 'IntRep
newtype ByteWidth = ByteWidth { byteWidth# :: Int# }

-- The destination is assigned when a run is reserved, not when it is copied.
-- The source owner occurs once, in the machine, never in these nodes.
type SpanStack :: UnliftedType
data SpanStack
  = NoSpans
  | CopySpan
      { destination :: DestinationOffset
      , source :: SourceOffset
      , width :: ByteWidth
      , olderSpans :: SpanStack
      }
  | EmitUtf8
      { destination :: DestinationOffset
      , utf8Bytes# :: Word#
      , width :: ByteWidth
      , olderSpans :: SpanStack
      }

-- WIP payloads do not contain Text or an early immutable view of mutable
-- storage. The constructor of RenderedStrings is private; only materialize
-- establishes the boundary at which generated WIP -> rendered code may run.
newtype RenderedStrings = RenderedStrings A.Array

data TextSpan = TextSpan
  { textDestination :: DestinationOffset
  , textWidth :: ByteWidth
  }

data TextValueSpan
  = MissingTextSpan
  | SuppliedTextSpan
      { valueDestination :: DestinationOffset
      , valueWidth :: ByteWidth
      }

-- The caller retains the old destination as the virtual reference. State and
-- counters are passed directly; no mutable root or ordinal-ID table exists.
reserveCopy :: SourceOffset -> ByteWidth -> DestinationOffset -> SpanStack
            -> (# DestinationOffset, SpanStack #)
reserveCopy src len dst spans
  | I# (byteWidth# len) == 0 = (# dst, spans #)
  | otherwise =
      (# DestinationOffset (destinationOffset# dst +# byteWidth# len)
      , CopySpan { destination = dst, source = src, width = len, olderSpans = spans }
      #)

-- Called only after the lexical state has validated a Unicode scalar. Pack
-- UTF-8 once; the materializer only writes these already-decoded bytes.
reserveUtf8 :: Int -> DestinationOffset -> SpanStack
            -> (# DestinationOffset, SpanStack #)
reserveUtf8 scalar dst spans = case encoded scalar of
  (I# count, W# bytes) ->
    (# DestinationOffset (destinationOffset# dst +# count)
    , EmitUtf8 { destination = dst, utf8Bytes# = bytes
               , width = ByteWidth count, olderSpans = spans }
    #)
  where
    encoded :: Int -> (Int, Word)
    encoded cp
      | cp < 0x80 = (1, fromIntegral cp)
      | cp < 0x800 = (2, byte (0xc0 .|. (cp `shiftR` 6)) 0 .|.
                         byte (0x80 .|. (cp .&. 0x3f)) 8)
      | cp < 0x10000 = (3, byte (0xe0 .|. (cp `shiftR` 12)) 0 .|.
                            byte (0x80 .|. ((cp `shiftR` 6) .&. 0x3f)) 8 .|.
                            byte (0x80 .|. (cp .&. 0x3f)) 16)
      | otherwise = (4, byte (0xf0 .|. (cp `shiftR` 18)) 0 .|.
                        byte (0x80 .|. ((cp `shiftR` 12) .&. 0x3f)) 8 .|.
                        byte (0x80 .|. ((cp `shiftR` 6) .&. 0x3f)) 16 .|.
                        byte (0x80 .|. (cp .&. 0x3f)) 24)
    byte cp bit = fromIntegral cp `shiftL` bit

renderText :: RenderedStrings -> TextSpan -> T.Text
renderText (RenderedStrings array) (TextSpan dst len)
  | I# (byteWidth# len) == 0 = T.empty
  | otherwise = Text array (I# (destinationOffset# dst)) (I# (byteWidth# len))

renderTextValue :: RenderedStrings -> TextValueSpan -> M.TextValue
renderTextValue _ MissingTextSpan = M.MissingText
renderTextValue (RenderedStrings array) (SuppliedTextSpan dst len)
  | I# (byteWidth# len) == 0 = M.SuppliedText T.empty
  | otherwise = M.SuppliedText (Text array (I# (destinationOffset# dst)) (I# (byteWidth# len)))
-- Preconditions established by reservation:
--   each destination range is disjoint; their union is [0,total),
--   every CopySpan lies inside source, every EmitUtf8 contains 1..4 bytes.
-- One allocation, one LIFO walk, no reversal, no premature immutable view.
materialize :: B.ByteString -> DestinationOffset -> SpanStack -> STE e s RenderedStrings
materialize bytes total spans = do
  target <- stToPrim (A.new (I# (destinationOffset# total)))
  let (owner, base, _) = B.toForeignPtr bytes
      pointer = unsafeForeignPtrToPtr owner `plusPtr` base
      fill NoSpans = pure ()
      fill CopySpan { destination = dst, source = src, width = len, olderSpans = rest } = do
        stToPrim (A.copyFromPointer target (I# (destinationOffset# dst))
          (pointer `plusPtr` I# (sourceOffset# src)) (I# (byteWidth# len)))
        fill rest
      fill EmitUtf8 { destination = dst, utf8Bytes# = word, width = len, olderSpans = rest } = do
        let emit !offset !remaining !packed
              | remaining == 0 = pure ()
              | otherwise = do
                  stToPrim (A.unsafeWrite target offset (fromIntegral (packed .&. 255)))
                  emit (offset + 1) (remaining - 1) (packed `shiftR` 8)
        emit (I# (destinationOffset# dst)) (I# (byteWidth# len)) (W# word)
        fill rest
  fill spans
  touch bytes
  RenderedStrings <$> stToPrim (A.unsafeFreeze target)
