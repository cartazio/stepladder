{-# LANGUAGE BangPatterns, MagicHash, OverloadedStrings #-}
{-# LANGUAGE EmptyCase, UnboxedSums, UnboxedTuples #-}

-- | STEP parameters, records and exchange files, independent of schema.
-- References count words. Atom headers count inline bytes; other headers count
-- payload words. Every object starts at a word-aligned position in one arena.
module Stepladder.Syntax.Slab
  ( Slab(..), Roots(..), Sections(..), loadValue, renderValue, loadRecord, renderRecord
  , loadFile, encodeFile, renderFile ) where

import Control.Monad (unless, when)
import Control.Monad.Primitive (touch)
import Control.Monad.STE (STE, handleSTE, throwSTE)
import Control.Monad.STE.Internal (STE(STE), unSTE)
import Control.Monad.Trans.State.Strict (StateT(..))
import qualified Data.ByteString as B
import qualified Data.ByteString.Builder as Out
import qualified Data.ByteString.Internal as BI
import qualified Data.ByteString.Lazy as L
import qualified Data.ByteString.Short.Internal as Short
import Data.Bits ((.&.), complement, unsafeShiftR, xor)
import Data.Int (Int64)
import Data.Primitive.ByteArray
  ( ByteArray, MutableByteArray(..), copyPtrToMutableByteArray, indexByteArray
  , newByteArray, sizeofByteArray, getSizeofMutableByteArray, freezeByteArray
  , copyMutableByteArray, writeByteArray, setByteArray, cloneByteArray )
import Data.Word (Word8, Word64)
import Foreign.ForeignPtr.Unsafe (unsafeForeignPtrToPtr)
import Foreign.Ptr (Ptr, plusPtr)
import GHC.Exts (Int(I#), Int#, MutableByteArray#, State#, (+#))
import Stepladder.Internal.Label (decimalLabel#)
import Stepladder.Numeric (decodeReal, encodeReal)
import Stepladder.Syntax.Slot
import StructuralIndex (comment, quoted)

-- Distinguished coordinates of completed root objects, newest first.
data Roots = NoRoots | RootCons
  { rootCoordinate :: !WordOffset, remainingRoots :: !Roots }

-- File-envelope metadata only: no entity-reference collection. The writer
-- consumes sectionEntityCount coordinates from the shared root list.
data Sections = NoSections | SectionInfo
  { sectionParameters :: !SlotWord, sectionEntityCount :: !Int
  , earlierSections :: !Sections }

data Slab = Slab
  { objectWords :: !ByteArray, rootSlot :: !SlotWord
  , rootCoordinates :: !Roots, fileSections :: !Sections }

-- These are grammar states, not allocated DATA/exchange objects.
data Frame = Aggregate | Typed | Named | Complex | Header | Exchange | Section | Assignment

data Slots = NoSlots | SlotCons
  { pendingSlot :: !SlotWord, remainingSlots :: !Slots }

data Frames = NoFrames | FrameCons
  { production :: !Frame, parentCount :: !Int, parentSlots :: !Slots
  , entitiesAtOpen :: !Int, parentFrames :: !Frames }

-- The arena contains only completed objects. Open arguments and enclosing
-- productions live in ordinary strict data stacks, never in its spare bytes.
data BuildState s = BuildState
  { cursor :: !Int, entities :: !Int
  , buffer :: !(MutableByteArray s), wordFrontier :: !Int
  , pendingCount :: !Int, pendingSlots :: !Slots, frames :: !Frames
  , completedRoots :: !Roots, completedSections :: !Sections }

-- Calling convention only: the same BuildState fields, without a heap result
-- record between parser workers. The state token stays ordered with the fields.
type BuildHandoff# s =
  (# State# s, Int#, Int#, MutableByteArray# s, Int#, Int#
   , Slots, Frames, Roots, Sections #)

unpackBuildHandoff :: (# State# s, BuildState s #) -> BuildHandoff# s
unpackBuildHandoff (# token, BuildState
  { cursor = I# position, entities = I# count
  , buffer = MutableByteArray arena, wordFrontier = I# frontier
  , pendingCount = I# pending, pendingSlots = slots, frames = stack
  , completedRoots = roots, completedSections = sections } #) =
  (# token, position, count, arena, frontier, pending, slots, stack, roots, sections #)

packBuildHandoff :: BuildHandoff# s -> (# State# s, BuildState s #)
packBuildHandoff (# token, position, count, arena, frontier, pending, slots, stack, roots, sections #) =
  (# token, BuildState
    { cursor = I# position, entities = I# count
    , buffer = MutableByteArray arena, wordFrontier = I# frontier
    , pendingCount = I# pending, pendingSlots = slots, frames = stack
    , completedRoots = roots, completedSections = sections } #)

problem :: Int -> String -> String
problem pos message = "byte " ++ show pos ++ ": " ++ message

-- Gray-code bit folding: CR maps to 11, LF to 15. Clearing bit 2
-- merges exactly those two byte values; no table or short-circuit OR.
isLineBreak :: Word8 -> Bool
isLineBreak c =
  let w = fromIntegral c :: Word64
  in ((w `xor` (w `unsafeShiftR` 1)) .&. 0xfb) == 0x0b

-- Broadcast one input byte and compare it with the eight delimiter bytes.
-- Low-to-high lanes: space ( ) , / ; = backslash. The zero-byte identity
-- is used only as an existential predicate, not as an exact lane mask.
isTokenDelimiter :: Word8 -> Bool
isTokenDelimiter c =
  let w = fromIntegral c :: Word64
      byteOnes = 0x0101010101010101 :: Word64
      byteHighBits = 0x8080808080808080 :: Word64
      differences = (w * byteOnes) `xor` 0x5c3d3b2f2c292820
  in ((differences - byteOnes) .&. complement differences .&. byteHighBits) /= 0

-- Skip CR/LF and ordinary space at syntax boundaries. The shared quote/comment
-- boundary scanners are unchanged; quoted payload bytes are copied raw.
skip :: B.ByteString -> Int -> Int -> STE String s Int
skip src end = go
  where
    byte = B.index src
    next !i | i < end && isLineBreak (byte i) = next (i + 1)
            | otherwise = i
    go !i
      | p == end = pure p
      | byte p == 32 = go (p+1)
      | byte p == 47 =
          let !q = next (p+1)
          in if q < end && byte q == 42 then
               case comment src end p (q+1) of
                 (# err | #) -> throwSTE (show err)
                 (# | j #) -> go (I# j)
             else pure p
      | byte p == 92 =
          let !q = next (p+1)
          in if q < end && (byte q == 78 || byte q == 70) then
               let !r = next (q+1)
               in if r < end && byte r == 92 then go (r+1) else pure p
             else pure p
      | otherwise = pure p
      where !p = next i

-- The cursor points to the first non-trivia byte, or EOF. No normalized
-- document or token copy is made.
peek :: B.ByteString -> BuildState s -> Word8
peek src st
  | cursor st == B.length src = 0
  | otherwise = B.index src (cursor st)

checked :: Either String a -> STE String s a
checked (Left err) = throwSTE err
checked (Right x) = pure x

following :: B.ByteString -> BuildState s -> Int -> STE String s (BuildState s)
following src st end = do
  i <- skip src (B.length src) end
  pure $! st { cursor = i }

punct :: B.ByteString -> Word8 -> BuildState s -> STE String s (BuildState s)
punct src c st
  | peek src st == c = following src st (cursor st + 1)
  | otherwise = throwSTE (problem (cursor st) ("expected " ++ [toEnum (fromIntegral c)]))

tokenEnd :: B.ByteString -> BuildState s -> STE String s Int
tokenEnd src st
  | start == size = throwSTE (problem start "unexpected end of input")
  | c == 39 || c == 34 = case quoted src size c start (start+1) of
      (# err | #) -> throwSTE (show err)
      (# | j #) -> pure (I# j)
  | stop == start = throwSTE (problem start "expected token")
  | otherwise = pure stop
  where
    start = cursor st
    size = B.length src
    c = B.index src start
    stop = plain start start
    plain !i !end
      | i == size = end
      | isLineBreak b = plain (i+1) end
      | isTokenDelimiter b = end
      | otherwise = plain (i+1) (i+1)
      where b = B.index src i

-- A raw view of the original span: no rescan, filtering, or copying.
rawTokenSlice :: B.ByteString -> Int -> Int -> B.ByteString
rawTokenSlice src start end =
  B.take (end - start) (B.drop start src)

identifier :: B.ByteString -> Bool
identifier bs = case B.uncons bs of
  Just (c,rest) -> initial c && B.all (\b -> initial b || (48 <= b && b <= 57)) rest
  Nothing -> False
  where initial c = (65 <= c && c <= 90) || c == 95

-- The label helper may promote to Integer. Bound significant digits first;
-- long zero padding is legal and never forces bignum accumulation.
magnitude :: B.ByteString -> STE String s Word64
magnitude digits
  | B.null digits = throwSTE "missing decimal digits"
  | B.null significant = pure 0
  | B.length significant > 20 = throwSTE "decimal magnitude exceeds Word64"
  | otherwise = case decimalLabel# significant of
      (# (# #) | | #) -> throwSTE "expected decimal digits"
      (# | i | #) -> pure (fromIntegral i)
      (# | | i #) | i <= toInteger (maxBound :: Word64) -> pure (fromInteger i)
                   | otherwise -> throwSTE "decimal magnitude exceeds Word64"
  where significant = B.dropWhile (== 48) digits

integer :: B.ByteString -> STE String s Int64
integer bs = do
  let negative = B.head bs == 45
  n <- magnitude (if negative || B.head bs == 43 then B.tail bs else bs)
  let limit = if negative then 0x8000000000000000 else 0x7fffffffffffffff
  when (n > limit) (throwSTE "INTEGER outside Int64")
  pure (if negative then fromIntegral (negate n) else fromIntegral n)

-- The total can equal 2^48: the final addressed word then has offset 2^48-1.
advance :: Int -> Int -> STE String s Int
advance !used !count
  | count < 0 || count > 0x1000000000000 - used = throwSTE "slab exceeds 48-bit word offsets"
  | otherwise = pure (used + count)

-- Grow the sole arena, preserving only its completed-object prefix.
-- The requested extent counts words.
ensure :: Int -> BuildHandoff# s -> BuildHandoff# s
ensure !needed (# token, position, count, arena, frontier, pending, slots, stack, roots, sections #) =
  case unSTE action token of
    (# nextToken, MutableByteArray nextArena #) ->
      (# nextToken, position, count, nextArena, frontier, pending, slots, stack, roots, sections #)
  where
    action = do
      capacityBytes <- getSizeofMutableByteArray (MutableByteArray arena)
      let !capacity = capacityBytes `quot` 8
      when (needed < 0 || needed > maxBound `quot` 8) (throwSTE "arena size overflow")
      if needed <= capacity then pure (MutableByteArray arena) else do
        let grow !n
              | n >= needed = pure n
              | n > maxBound `quot` 16 = throwSTE "arena doubling overflow"
              | otherwise = grow (n*2)
        size <- grow capacity
        new <- newByteArray (8*size)
        copyMutableByteArray new 0 (MutableByteArray arena) 0 (8 * I# frontier)
        pure new

push :: SlotWord -> BuildState s -> STE String s (BuildState s)
push slot st = pure $! st
  { pendingCount = pendingCount st + 1
  , pendingSlots = SlotCons slot (pendingSlots st) }

open :: Frame -> BuildState s -> STE String s (BuildState s)
open tag st = pure $! st
  { pendingCount = 0, pendingSlots = NoSlots
  , frames = FrameCons tag (pendingCount st) (pendingSlots st)
                       (entities st) (frames st) }

-- Publish a finished assignment, removing its temporary argument-stack entry.
publish :: BuildState s -> STE String s (BuildState s)
publish st = case pendingSlots st of
  SlotCons slot rest | Just coordinate <- asRef slot -> pure $! st
    { pendingCount = pendingCount st - 1, pendingSlots = rest
    , completedRoots = RootCons coordinate (completedRoots st) }
  _ -> throwSTE "expected a completed object coordinate"

reserve :: Word8 -> Int -> BuildHandoff# s -> BuildHandoff# s
reserve kind count (# token, position, entities, arena, base, pending, slots, stack, roots, sections #) =
  case unSTE (checked (packHeader kind count)) token of
    (# headerToken, header #) ->
      case unSTE (advance (I# base) (count+1)) headerToken of
        (# extentToken, end@(I# frontier) #) ->
          case ensure end (# extentToken, position, entities, arena, base, pending, slots, stack, roots, sections #) of
            (# capacityToken, nextPosition, nextEntities, nextArena, _, nextPending, nextSlots, nextStack, nextRoots, nextSections #) ->
              case unSTE (writeByteArray (MutableByteArray nextArena) (I# base) header) capacityToken of
                (# writtenToken, () #) ->
                  (# writtenToken, nextPosition, nextEntities, nextArena, frontier, nextPending, nextSlots, nextStack, nextRoots, nextSections #)

-- Reverse cons order is consumed directly into descending positional slots.
-- No intermediate reversal and no packed scratch storage.
close :: BuildHandoff# s -> BuildHandoff# s
close (# token, position, entities, arena, base, pending, slots, stack, roots, sections #) =
  case stack of
    NoFrames -> case unSTE (throwSTE "empty grammar stack") token of {}
    FrameCons tag (I# oldCount) oldSlots mark parents ->
      case tag of
        Section -> case slots of
          SlotCons parameters NoSlots ->
            let !nextRoots = case asRef parameters of
                  Just coordinate -> RootCons coordinate roots
                  Nothing -> roots
                !nextSections = SectionInfo parameters (I# entities - mark) sections
            in (# token, position, entities, arena, base, oldCount, oldSlots, parents, nextRoots, nextSections #)
          _ -> case unSTE (throwSTE "expected DATA parameters only on section stack") token of {}
        Exchange -> case slots of
          SlotCons header NoSlots ->
            let !nextSlots = SlotCons header oldSlots
            in (# token, position, entities, arena, base, oldCount +# 1#, nextSlots, parents, roots, sections #)
          _ -> case unSTE (throwSTE "expected completed HEADER") token of {}
        _ ->
          let kind = case tag of
                Aggregate -> pure 0
                Typed | I# pending /= 2 -> throwSTE (problem (I# position) "typed value needs one argument")
                      | otherwise -> pure 1
                Named -> pure 1
                Complex -> pure 8
                Header -> pure 0
                Assignment -> pure 11
          in case unSTE kind token of
            (# kindToken, objectKind #) ->
              case reserve objectKind (I# pending) (# kindToken, position, entities, arena, base, pending, slots, stack, roots, sections #) of
                (# reservedToken, nextPosition, nextEntities, nextArena, frontier, _, _, _, _, _ #) ->
                  let fill !i NoSlots
                        | i == I# base = pure ()
                        | otherwise = throwSTE "pending slot count mismatch"
                      fill !i (SlotCons slot rest) = do
                        writeByteArray (MutableByteArray nextArena) i (slotBits slot)
                        fill (i-1) rest
                      finish = do
                        fill (I# base + I# pending) slots
                        checked (refSlot (WordOffset (I# base)))
                  in case unSTE finish reservedToken of
                    (# finishedToken, slot #) ->
                      let !nextRoots = case tag of
                            Header -> RootCons (WordOffset (I# base)) roots
                            _ -> roots
                          !nextSlots = SlotCons slot oldSlots
                      in (# finishedToken, nextPosition, nextEntities, nextArena, frontier, oldCount +# 1#, nextSlots, parents, nextRoots, sections #)

box :: Word8 -> Word64 -> BuildHandoff# s -> BuildHandoff# s
box kind payload handoff@(# _, _, _, _, base, _, _, _, _, _ #) =
  case reserve kind 1 handoff of
    (# token, position, count, arena, frontier, pending, slots, stack, roots, sections #) ->
      let action = do
            writeByteArray (MutableByteArray arena) (I# base + 1) payload
            checked (if kind == 5 then intBoxSlot (WordOffset (I# base)) else refSlot (WordOffset (I# base)))
      in case unSTE action token of
        (# writtenToken, slot #) ->
          let !nextSlots = SlotCons slot slots
          in (# writtenToken, position, count, arena, frontier, pending +# 1#, nextSlots, stack, roots, sections #)

atom :: Ptr Word8 -> Word8 -> Int -> Int -> BuildHandoff# s -> BuildHandoff# s
atom src kind start end (# token, position, count, arena, base, pending, slots, stack, roots, sections #) =
  let !len = end-start
      prepare = do
        when (len < 0 || len > maxBound-7) (throwSTE "atom size overflow")
        checked (packHeader kind len)
      !wordsNeeded = (len+7) `quot` 8
      !dst = 8*(I# base+1)
  in case unSTE prepare token of
    (# headerToken, header #) ->
      case unSTE (advance (I# base) (wordsNeeded+1)) headerToken of
        (# extentToken, endOffset@(I# frontier) #) ->
          case ensure endOffset (# extentToken, position, count, arena, base, pending, slots, stack, roots, sections #) of
            (# capacityToken, nextPosition, nextCount, nextArena, _, nextPending, nextSlots, nextStack, nextRoots, nextSections #) ->
              let action = do
                    writeByteArray (MutableByteArray nextArena) (I# base) header
                    copyPtrToMutableByteArray (MutableByteArray nextArena) dst (plusPtr src start :: Ptr Word8) len
                    setByteArray (MutableByteArray nextArena) (dst+len) (8*wordsNeeded-len) (0 :: Word8)
                    checked (refSlot (WordOffset (I# base)))
              in case unSTE action capacityToken of
                (# writtenToken, slot #) ->
                  let !pushedSlots = SlotCons slot nextSlots
                  in (# writtenToken, nextPosition, nextCount, nextArena, frontier, nextPending +# 1#, pushedSlots, nextStack, nextRoots, nextSections #)

-- The strict StateT boundary exposes the machine as one named record. Every
-- grammar transition below is a saturated tail call. Only the strict data
-- stack remembers enclosing productions; a child never returns to its parent
-- via a suspended Haskell parser.
walk :: Word8 -> B.ByteString -> Ptr Word8 -> StateT (BuildState s) (STE String s) ()
walk entry src ptr = StateT $ \initial -> do
  first <- following src initial 0
  case entry of
    9 -> exchange first
    1 -> record first
    _ -> value first
  where
    scalar handoff = case packBuildHandoff handoff of
      (# token, st #) -> unpackBuildHandoff (unSTE (action st) token)
      where
        action st = do
          end <- tokenEnd src st
          let !start = cursor st
              bs = rawTokenSlice src start end
          next <- following src st end
          case B.index src start of
            36 | B.length bs == 1 -> push missingSlot next
            42 | B.length bs == 1 -> push derivedSlot next
            -- Input is assumed valid. Preserve raw literal bytes; no decoding.
            39 -> STE $ \token -> packBuildHandoff (atom ptr 3 start end (unpackBuildHandoff (# token, next #)))
            34 -> STE $ \token -> packBuildHandoff (atom ptr 7 start end (unpackBuildHandoff (# token, next #)))
            46 | B.length bs >= 3 && B.last bs == 46 && identifier (B.init (B.tail bs)) ->
              STE $ \token -> packBuildHandoff (atom ptr 4 start end (unpackBuildHandoff (# token, next #)))
            35 -> do
              n <- magnitude (B.tail bs)
              when (n == 0) (throwSTE (problem start "expected positive STEP id"))
              STE $ \token -> packBuildHandoff (box 6 n (unpackBuildHandoff (# token, next #)))
            _ | B.elem 46 bs -> case decodeReal bs of
                  Left err -> throwSTE (problem start (show err))
                  Right x -> do
                    slot <- checked (realSlot x)
                    push slot next
              | otherwise -> do
                  i <- integer bs
                  case smallIntSlot i of
                    Just slot -> push slot next
                    Nothing -> STE $ \token -> packBuildHandoff (box 5 (fromIntegral i) (unpackBuildHandoff (# token, next #)))

    value st
      | c == 40 = do
          next <- open Aggregate st
          arguments next
      | c == 33 || c == 95 || (65 <= c && c <= 90) = named Typed st
      | otherwise = do
          next <- STE $ \token -> packBuildHandoff (scalar (unpackBuildHandoff (# token, st #)))
          after next
      where c = peek src st

    record st
      | peek src st == 40 = do
          next <- punct src 40 st
          first <- open Complex next
          named Named first
      | otherwise = named Named st

    named tag st = do
      end <- tokenEnd src st
      next <- following src st end
      namedBody tag (cursor st) end next

    namedBody tag begin end st = do
      let bs = rawTokenSlice src begin end
          body = if B.head bs == 33 then B.tail bs else bs
      unless (identifier body) (throwSTE (problem begin "expected constructor name"))
      frame <- open tag st
      -- The name becomes positional slot zero when the strict argument stack closes.
      next <- STE $ \token -> packBuildHandoff (atom ptr 2 begin end (unpackBuildHandoff (# token, frame #)))
      arguments next

    arguments st = do
      first <- punct src 40 st
      if peek src first == 41 then endGroup first else value first

    endGroup st = do
      next <- punct src 41 st
      result <- STE $ \token -> packBuildHandoff (close (unpackBuildHandoff (# token, next #)))
      after result

    separator st
      | peek src st == 44 = do
          next <- punct src 44 st
          value next
      | otherwise = endGroup st

    -- A slot just became available. The enclosing grammar tag determines
    -- what token must follow it, not the representation of the slot itself.
    after st = case frames st of
      NoFrames -> pure ((),st)
      FrameCons tag _ _ _ _ -> case tag of
        Aggregate -> separator st
        Typed -> separator st
        Named -> separator st
        Complex | peek src st == 41 -> endGroup st
                | otherwise -> named Named st
        Header -> do
          next <- punct src 59 st
          headers next
        Exchange -> sections st
        Section -> do
          next <- punct src 59 st
          assignments next
        Assignment -> do
          next <- punct src 59 st
          row <- STE $ \token -> packBuildHandoff (close (unpackBuildHandoff (# token, next #)))
          rooted <- publish row
          assignments $! rooted { entities = entities rooted + 1 }

    -- Assignment kind 11 retains the existing STEP-id/record representation.
    -- HEADER and section grammar states do not collect entity references.
    keyword expected st = do
      end <- tokenEnd src st
      unless (rawTokenSlice src (cursor st) end == expected)
        (throwSTE (problem (cursor st) ("expected " ++ show expected)))
      next <- following src st end
      punct src 59 next

    exchange st = do
      first <- keyword "ISO-10303-21" st
      next <- keyword "HEADER" first
      file <- open Exchange next
      hs <- open Header file
      headers hs

    headers st = do
      end <- tokenEnd src st
      next <- following src st end
      if rawTokenSlice src (cursor st) end == "ENDSEC" && peek src next == 59
        then do
          done <- punct src 59 next
          header <- STE $ \token -> packBuildHandoff (close (unpackBuildHandoff (# token, done #)))
          sections header
        else namedBody Named (cursor st) end next

    sections st = do
      end <- tokenEnd src st
      next <- following src st end
      case rawTokenSlice src (cursor st) end of
        "DATA" -> do
          section <- open Section next
          if peek src section == 40 then do
            params <- open Aggregate section
            arguments params
          else do
            omitted <- push missingSlot section
            first <- punct src 59 omitted
            assignments first
        "END-ISO-10303-21" -> do
          lastToken <- punct src 59 next
          done <- STE $ \token -> packBuildHandoff (close (unpackBuildHandoff (# token, lastToken #)))
          pure ((),done)
        section -> throwSTE (problem (cursor st) ("unsupported exchange section " ++ show section))

    assignments st
      | peek src st == 35 = do
          row <- open Assignment st
          label <- STE $ \token -> packBuildHandoff (scalar (unpackBuildHandoff (# token, row #)))
          body <- punct src 61 label
          record body
      | otherwise = do
          end <- keyword "ENDSEC" st
          section <- STE $ \token -> packBuildHandoff (close (unpackBuildHandoff (# token, end #)))
          sections section

load :: Word8 -> B.ByteString -> Either String (Slab,Int)
load entry src = handleSTE id $ do
  arena <- newByteArray 4096
  let initial = BuildState 0 0 arena 0 0 NoSlots NoFrames NoRoots NoSections
      (owner,start,_) = BI.toForeignPtr src
      ptr = plusPtr (unsafeForeignPtrToPtr owner) start
  ((), final) <- runStateT (walk entry src ptr) initial
  touch owner
  unless (cursor final == B.length src) (throwSTE (problem (cursor final) "unexpected token"))
  root <- case (frames final, pendingSlots final) of
    (NoFrames, SlotCons slot NoSlots) -> pure slot
    _ -> throwSTE "expected completed parse with empty frame stack"
  -- freezeByteArray copies exactly the completed prefix, with no scratch tail.
  heap <- freezeByteArray (buffer final) 0 (8 * wordFrontier final)
  let !roots = if entry == 9 then completedRoots final else
        case asRef root of
          Just coordinate -> RootCons coordinate NoRoots
          Nothing -> case asIntBox root of
            Just coordinate -> RootCons coordinate NoRoots
            Nothing -> NoRoots
      !slab = Slab heap root roots (completedSections final)
      !count = entities final
  pure (slab,count)

loadValue, loadRecord :: B.ByteString -> Either String Slab
loadValue src = fst <$> load 0 src
loadRecord src = fst <$> load 1 src

loadFile :: B.ByteString -> Either String (Slab, Int)
loadFile = load 9

-- Follow slots in syntactic order. Objects may be shared or placed anywhere
-- in the slab. As for the builder, references must form an acyclic graph.
render :: Word8 -> Slab -> Either String Out.Builder
render mode (Slab heap root roots fileLayout) = do
  unless (sizeofByteArray heap `rem` 8 == 0) (Left "misaligned slab length")
  case mode of
    9 -> exchange root
    1 -> record True root
    _ -> value root
  where
    size = sizeofByteArray heap `quot` 8
    raw :: Int -> Word64
    raw = indexByteArray heap
    slot = SlotWord . raw
    target (WordOffset i) = do
      unless (i >= 0 && i < size) (Left "invalid slab reference")
      let (!kind,!n) = unpackHeader (raw i)
          !extent = if kind == 2 || kind == 3 || kind == 4 || kind == 7
                      then (n+7) `quot` 8 else n
      when (extent > size-i-1) (Left "truncated slab object")
      pure (kind,n,i+1)
    object s = case asRef s of
      Just ref -> target ref
      Nothing -> Left "expected object reference"
    text !payload n = do
      let !start = 8*payload
      unless (n >= 0 && start <= sizeofByteArray heap && n <= sizeofByteArray heap-start)
        (Left "atom outside slab")
      pure (Out.shortByteString (Short.ShortByteString (cloneByteArray heap start n)))
    value s
      | s == missingSlot = Right "$"
      | s == derivedSlot = Right "*"
      | Just i <- asSmallInt s = Right (Out.int64Dec i)
      | Just x <- asReal s = Right (real x)
      | Just ref <- asIntBox s = do
          (kind,n,p) <- target ref
          unless (kind == 5 && n == 1) (Left "invalid integer box")
          pure (Out.int64Dec (fromIntegral (raw p)))
      | otherwise = do
          (kind,n,p) <- object s
          case kind of
            0 -> arguments p n
            1 | n == 2 -> named p n
            3 -> text p n
            4 -> text p n
            6 | n == 1 && raw p /= 0 -> Right ("#" <> Out.word64Dec (raw p))
            7 -> text p n
            _ -> Left "invalid value kind or arity"
    real x
      | isInfinite x = if x < 0 then "-1.E9999" else "1.E9999"
      | otherwise = encodeReal x
    record allowComplex s = do
      (kind,n,p) <- object s
      case kind of
        1 | n > 0 -> named p n
        8 | allowComplex && n > 0 -> components p (p+n) "("
        _ -> Left "invalid record kind or arity"
    named !p !n = do
      (kind,width,desc) <- object (slot p)
      unless (kind == 2) (Left "invalid constructor name")
      label <- text desc width
      args <- arguments (p+1) (n-1)
      pure (label <> args)
    arguments !p !n = go p "("
      where
        go !i !prefix
          | i == p+n = Right (prefix <> ")")
          | otherwise = do
              field <- value (slot i)
              let comma = if i == p then mempty else ","
              go (i+1) (prefix <> comma <> field)
    exchange header = do
      (hk,hn,hp) <- object header
      unless (hk == 0) (Left "invalid HEADER")
      hs <- headers hp (hp+hn) "ISO-10303-21;\nHEADER;\n"
      ds <- sections fileLayout roots "END-ISO-10303-21;\n"
      pure (hs <> "ENDSEC;\n" <> ds)
    headers !i !end !prefix
      | i == end = Right prefix
      | otherwise = do
          header <- record False (slot i)
          headers (i+1) end (prefix <> header <> ";\n")
    sections NoSections _ suffix = Right suffix
    sections (SectionInfo parameters count previous) coordinates suffix = do
      (params, entityRoots) <- if parameters == missingSlot
        then Right (mempty,coordinates)
        else do
          (pk,pn,pp) <- object parameters
          unless (pk == 0) (Left "invalid DATA parameters")
          rendered <- arguments pp pn
          case coordinates of
            RootCons coordinate rest | asRef parameters == Just coordinate ->
              Right (rendered,rest)
            _ -> Left "missing DATA parameter root"
      (rows,rest) <- assignments count entityRoots mempty
      sections previous rest ("DATA" <> params <> ";\n" <> rows <> "ENDSEC;\n" <> suffix)
    assignments 0 coordinates prefix = Right (prefix,coordinates)
    assignments !n (RootCons coordinate rest) prefix = do
      (kind,width,p) <- target coordinate
      unless (kind == 11 && width == 2) (Left "invalid assignment")
      (ik,idWidth,idAt) <- object (slot p)
      unless (ik == 6 && idWidth == 1 && raw idAt /= 0) (Left "invalid entity id")
      rhs <- record True (slot (p+1))
      let row = "#" <> Out.word64Dec (raw idAt) <> "=" <> rhs <> ";\n"
      assignments (n-1) rest (row <> prefix)
    assignments _ NoRoots _ = Left "missing entity root"
    components !i !end !prefix
      | i == end = Right (prefix <> ")")
      | otherwise = do
          component <- record False (slot i)
          components (i+1) end (prefix <> component)

encodeFile :: Slab -> Either String Out.Builder
encodeFile = render 9

renderValue, renderRecord, renderFile :: Slab -> Either String B.ByteString
renderValue = fmap (L.toStrict . Out.toLazyByteString) . render 0
renderRecord = fmap (L.toStrict . Out.toLazyByteString) . render 1
renderFile = fmap (L.toStrict . Out.toLazyByteString) . encodeFile
