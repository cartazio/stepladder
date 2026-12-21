{-# LANGUAGE BangPatterns, MagicHash, OverloadedStrings #-}
{-# LANGUAGE UnboxedSums #-}

-- | STEP parameters, records and exchange files, independent of schema.
-- References count words. Atom headers count inline bytes; other headers count
-- payload words. Every object starts at a word-aligned position in one arena.
module Stepladder.Syntax.Slab
  ( Slab(..), loadValue, renderValue, loadRecord, renderRecord
  , loadFile, SlabSizing(..), sizeFile, loadFileSized, encodeFile, renderFile ) where

import Control.Monad (unless, when)
import Control.Monad.Primitive (touch)
import Control.Monad.STE (STE, handleSTE, throwSTE)
import Control.Monad.Trans.State.Strict (StateT(..))
import qualified Data.ByteString as B
import qualified Data.ByteString.Builder as Out
import qualified Data.ByteString.Internal as BI
import qualified Data.ByteString.Lazy as L
import qualified Data.ByteString.Short.Internal as Short
import Data.Bits ((.&.), unsafeShiftR)
import Data.Int (Int64)
import Data.Primitive.ByteArray
  ( ByteArray, MutableByteArray, copyPtrToMutableByteArray, indexByteArray
  , newByteArray, sizeofByteArray, getSizeofMutableByteArray, freezeByteArray
  , copyMutableByteArray, readByteArray, writeByteArray, setByteArray, cloneByteArray )
import Data.Primitive.PrimArray (PrimArray, primArrayFromList, indexPrimArray)
import Data.Word (Word8, Word64)
import Foreign.ForeignPtr.Unsafe (unsafeForeignPtrToPtr)
import Foreign.Ptr (Ptr, plusPtr)
import GHC.Exts (Int(I#))
import Stepladder.Internal.Label (decimalLabel#)
import Stepladder.Numeric (decodeReal, encodeReal)
import Stepladder.Syntax.Slot
import StructuralIndex (comment, quoted)

data Slab = Slab
  { objectWords :: !ByteArray, rootSlot :: !SlotWord }

-- A frame is exactly two Int words: the grammar tag and previous frame depth.
-- Typed and Named share object kind 1; Header and
-- Aggregate share kind 0. A tag is live only while the production is open.
data Frame = Aggregate | Typed | Named | Complex | Header | Exchange | Section | Assignment
  deriving (Enum)

-- One arena: completed objects occupy the low prefix; a single stack of
-- frames and pending slots occupies the high suffix. All coordinates count
-- words. Stack depths are measured from the end, so they survive relocation.
-- Invariant: wordFrontier + stackDepth <= arena capacity in words.
data BuildState s = BuildState
  { cursor :: !Int, entities :: !Int
  , buffer :: !(MutableByteArray s), wordFrontier :: !Int
  , stackDepth :: !Int, frameDepth :: !Int }

data SlabSizing = SlabSizing
  { finalSlabWords :: !Int, peakArenaWords :: !Int }

data SizingFrames
  = SizingRoot
  | SizingFrame
      { sizingTag :: !Frame, sizingDepth :: !Int
      , sizingParent :: !SizingFrames }

problem :: Int -> String -> String
problem pos message = "byte " ++ show pos ++ ": " ++ message

-- Four words cover the complete Word8 domain. The word index is in [0,3]
-- and the shift count in [0,63]; neither operation needs a range branch.
byteMember :: PrimArray Word64 -> Word8 -> Bool
byteMember bits c =
  let !i = fromIntegral c :: Int
      !word = indexPrimArray bits (i `unsafeShiftR` 6)
  in (word `unsafeShiftR` (i .&. 63)) .&. 1 /= 0

-- Token delimiters: space / backslash ( ) , ; =.
tokenDelimiterBits :: PrimArray Word64
tokenDelimiterBits = primArrayFromList [0x2800930100000000, 0x0000000010000000, 0, 0]

isLineBreak :: Word8 -> Bool
isLineBreak c = c == 10 || c == 13

isTokenDelimiter :: Word8 -> Bool
isTokenDelimiter = byteMember tokenDelimiterBits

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
tokenEnd src st = tokenEndAt src (cursor st)

tokenEndAt :: B.ByteString -> Int -> STE String s Int
tokenEndAt src start
  | start == size = throwSTE (problem start "unexpected end of input")
  | c == 39 || c == 34 = case quoted src size c start (start+1) of
      (# err | #) -> throwSTE (show err)
      (# | j #) -> pure (I# j)
  | stop == start = throwSTE (problem start "expected token")
  | otherwise = pure stop
  where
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

-- Grow the sole arena, preserving its live prefix and suffix. No absolute
-- stack address escapes this operation. The requested extent counts words.
ensure :: Int -> BuildState s -> STE String s (BuildState s)
ensure !needed st = do
  capacityBytes <- getSizeofMutableByteArray (buffer st)
  let !capacity = capacityBytes `quot` 8
  when (needed < 0 || needed > maxBound `quot` 8) (throwSTE "arena size overflow")
  if needed <= capacity then pure st else do
    let grow !n
          | n >= needed = pure n
          | n > maxBound `quot` 16 = throwSTE "arena doubling overflow"
          | otherwise = grow (n*2)
    size <- grow capacity
    new <- newByteArray (8*size)
    copyMutableByteArray new 0 (buffer st) 0 (8 * wordFrontier st)
    let !depth = stackDepth st
    copyMutableByteArray new (8*(size-depth)) (buffer st) (8*(capacity-depth)) (8*depth)
    pure $! st { buffer = new }

push :: SlotWord -> BuildState s -> STE String s (BuildState s)
push slot st = do
  let !i = stackDepth st
  end <- advance i 1
  next <- ensure (wordFrontier st + end) st
  size <- getSizeofMutableByteArray (buffer next)
  writeByteArray (buffer next) (size `quot` 8 - end) (slotBits slot)
  pure $! next { stackDepth = end }

open :: Frame -> BuildState s -> STE String s (BuildState s)
open tag st = do
  end <- advance (stackDepth st) 2
  next <- ensure (wordFrontier st + end) st
  size <- getSizeofMutableByteArray (buffer next)
  let !at = size `quot` 8 - end
  writeByteArray (buffer next) (at+1) (fromEnum tag)
  writeByteArray (buffer next) at (frameDepth st)
  pure $! next { stackDepth = end, frameDepth = end }

reserve :: Word8 -> Int -> BuildState s -> STE String s (BuildState s)
reserve kind count st = do
  let !base = wordFrontier st
  header <- checked (packHeader kind count)
  end <- advance base (count+1)
  next <- ensure (end + stackDepth st) st
  writeByteArray (buffer next) base header
  pure $! next { wordFrontier = end }

-- Fold the pending suffix into the object's positional slots, in source order.
-- Children were pushed toward lower addresses; reading by increasing depth
-- recovers their original order. There is no intermediate list or result tree.
close :: BuildState s -> STE String s (BuildState s)
close st = do
  let !depth = frameDepth st
      !base = wordFrontier st
  when (depth < 2) (throwSTE "empty grammar stack")
  oldSize <- getSizeofMutableByteArray (buffer st)
  let !at = oldSize `quot` 8 - depth
  tag <- readByteArray (buffer st) (at+1)
  previous <- readByteArray (buffer st) at
  let !n = stackDepth st - depth
  when (n < 0) (throwSTE "invalid pending slot base")
  kind <- case toEnum tag of
    Aggregate -> pure 0
    Typed | n /= 2 -> throwSTE (problem (cursor st) "typed value needs one argument")
          | otherwise -> pure 1
    Named -> pure 1
    Complex -> pure 8
    Header -> pure 0
    Exchange | n < 2 -> throwSTE (problem (cursor st) "missing DATA section")
             | otherwise -> pure 9
    Section -> pure 10
    Assignment -> pure 11
  next <- reserve kind n st
  size <- getSizeofMutableByteArray (buffer next)
  let !first = size `quot` 8 - depth - 1
      fill !i
        | i == n = pure ()
        | otherwise = do
            word <- readByteArray (buffer next) (first-i)
            writeByteArray (buffer next) (base+1+i) (word :: Word64)
            fill (i+1)
  fill 0
  slot <- checked (refSlot (WordOffset base))
  push slot next { stackDepth = depth-2, frameDepth = previous }

box :: Word8 -> Word64 -> BuildState s -> STE String s (BuildState s)
box kind payload st = do
  let !base = wordFrontier st
  next <- reserve kind 1 st
  writeByteArray (buffer next) (base+1) payload
  slot <- checked (if kind == 5 then intBoxSlot (WordOffset base) else refSlot (WordOffset base))
  push slot next

atom :: Ptr Word8 -> Word8 -> Int -> Int -> BuildState s -> STE String s (BuildState s)
atom src kind start end st = do
  let !base = wordFrontier st
      !len = end-start
  when (len < 0 || len > maxBound-7) (throwSTE "atom size overflow")
  let !wordsNeeded = (len+7) `quot` 8
      !dst = 8*(base+1)
  header <- checked (packHeader kind len)
  frontier <- advance base (wordsNeeded+1)
  next <- ensure (frontier + stackDepth st) st
  writeByteArray (buffer next) base header
  copyPtrToMutableByteArray (buffer next) dst (plusPtr src start :: Ptr Word8) len
  setByteArray (buffer next) (dst+len) (8*wordsNeeded-len) (0 :: Word8)
  slot <- checked (refSlot (WordOffset base))
  push slot next { wordFrontier = frontier }

-- The strict StateT boundary exposes the machine as one named record. Every
-- grammar transition below is a saturated tail call. Only the packed rear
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
    scalar st = do
      end <- tokenEnd src st
      let !start = cursor st
          bs = rawTokenSlice src start end
      next <- following src st end
      case B.index src start of
        36 | B.length bs == 1 -> push missingSlot next
        42 | B.length bs == 1 -> push derivedSlot next
        -- Input is assumed valid. Preserve raw literal bytes; no decoding.
        39 -> atom ptr 3 start end next
        34 -> atom ptr 7 start end next
        46 | B.length bs >= 3 && B.last bs == 46 && identifier (B.init (B.tail bs)) ->
          atom ptr 4 start end next
        35 -> do
          n <- magnitude (B.tail bs)
          when (n == 0) (throwSTE (problem start "expected positive STEP id"))
          box 6 n next
        _ | B.elem 46 bs -> case decodeReal bs of
              Left err -> throwSTE (problem start (show err))
              Right x -> do
                slot <- checked (realSlot x)
                push slot next
          | otherwise -> do
              i <- integer bs
              case smallIntSlot i of
                Just slot -> push slot next
                Nothing -> box 5 (fromIntegral i) next

    value st
      | c == 40 = do
          next <- open Aggregate st
          arguments next
      | c == 33 || c == 95 || (65 <= c && c <= 90) = named Typed st
      | otherwise = do
          next <- scalar st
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
      -- The name occupies slot zero of the pending suffix.
      next <- atom ptr 2 begin end frame
      arguments next

    arguments st = do
      first <- punct src 40 st
      if peek src first == 41 then endGroup first else value first

    endGroup st = do
      next <- punct src 41 st
      result <- close next
      after result

    separator st
      | peek src st == 44 = do
          next <- punct src 44 st
          value next
      | otherwise = endGroup st

    -- A slot just became available. The enclosing grammar tag determines
    -- what token must follow it, not the representation of the slot itself.
    after st
      | frameDepth st == 0 = pure ((),st)
      | otherwise = do
          size <- getSizeofMutableByteArray (buffer st)
          tag <- readByteArray (buffer st) (size `quot` 8 - frameDepth st + 1)
          case toEnum tag of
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
              row <- close next
              assignments $! row { entities = entities row + 1 }

    -- 9 exchange [header aggregate, DATA sections ...]
    -- 10 DATA [parameters aggregate or $, assignments ...]
    -- 11 assignment [positive external id box, simple or complex record]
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
          header <- close done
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
          done <- close lastToken
          pure ((),done)
        section -> throwSTE (problem (cursor st) ("unsupported exchange section " ++ show section))

    assignments st
      | peek src st == 35 = do
          row <- open Assignment st
          label <- scalar row
          body <- punct src 61 label
          record body
      | otherwise = do
          end <- keyword "ENDSEC" st
          section <- close end
          sections section

-- Find the numeric token end and its storage class together. No numeric value
-- is accumulated. Signed 48-bit integers fit iff their significant decimal
-- digits are shorter than, or lexically within, the corresponding bound.
-- A decimal point makes this a real slot regardless of its magnitude.
sizingNumberEnd :: B.ByteString -> Int -> STE String s (Int, Bool)
sizingNumberEnd src start
  | start == size = throwSTE (problem start "unexpected end of input")
  | otherwise = pure (go first first 0 EQ False)
  where
    !size = B.length src
    c = B.index src start
    first = if c == 43 || c == 45 then start + 1 else start
    bound = if c == 45 then "140737488355328" else "140737488355327"
    finish !end !digits !order !real =
      (end, not real && (digits > 15 || (digits == 15 && order == GT)))
    go !i !end !digits !order !real
      | i == size = finish end digits order real
      | isLineBreak b = go (i+1) end digits order real
      | isTokenDelimiter b = finish end digits order real
      | b == 46 = go (i+1) (i+1) digits order True
      | not real && 48 <= b && b <= 57 && (digits /= 0 || b /= 48) =
          let !nextDigits = min 16 (digits + 1)
              !nextOrder = if digits < 15 && order == EQ
                           then compare b (B.index bound digits) else order
          in go (i+1) (i+1) nextDigits nextOrder real
      | otherwise = go (i+1) (i+1) digits order real
      where b = B.index src i

-- Count the same allocation events as walk without constructing slab values.
-- f = object prefix, d = packed suffix, h = maximum simultaneous f+d.
-- The strict frame stack contains only grammar tags and saved suffix depths.
scanSizing :: Word8 -> B.ByteString -> Either String SlabSizing
scanSizing entry src = handleSTE id (scanSizingSTE entry src)

scanSizingSTE :: Word8 -> B.ByteString -> STE String s SlabSizing
scanSizingSTE entry src = do
  p <- next 0
  case entry of
    9 -> do
      q <- keyword "ISO-10303-21" p
      r <- keyword "HEADER" q
      headers r 0 4 4 (SizingFrame Header 4 (SizingFrame Exchange 2 SizingRoot))
    1 -> record p 0 0 0 SizingRoot
    _ -> value p 0 0 0 SizingRoot
  where
    !size = B.length src
    next = skip src size
    byte !p = if p == size then 0 else B.index src p
    punctAt c !p
      | byte p == c = next (p+1)
      | otherwise = throwSTE (problem p ("expected " ++ [toEnum (fromIntegral c)]))
    keyword expected !p = do
      end <- tokenEndAt src p
      unless (rawTokenSlice src p end == expected)
        (throwSTE (problem p ("expected " ++ show expected)))
      q <- next end
      punctAt 59 q
    finish !p !f !d !h = do
      unless (p == size && d == 1) (throwSTE (problem p "incomplete sizing scan"))
      pure $! SlabSizing f h

    scalar !p !f !d !h !frames = do
      let !c = byte p
      (end, wordsNeeded) <- case c of
        36 -> do e <- tokenEndAt src p; pure (e, 0)
        42 -> do e <- tokenEndAt src p; pure (e, 0)
        35 -> do e <- tokenEndAt src p; pure (e, 2)
        46 -> do
          e <- tokenEndAt src p
          -- A leading-dot real is inline; a delimited enumeration is an atom.
          pure (e, if e-p >= 3 && B.index src (e-1) == 46
                   then 1 + (e-p+7) `quot` 8 else 0)
        _ | c == 39 || c == 34 -> do
              e <- tokenEndAt src p
              pure (e, 1 + (e-p+7) `quot` 8)
          | otherwise -> do
              (e, boxed) <- sizingNumberEnd src p
              pure (e, if boxed then 2 else 0)
      q <- next end
      f' <- advance f wordsNeeded
      d' <- advance d 1
      after q f' d' (max h (f'+d')) frames

    value !p !f !d !h !frames
      | c == 40 = do
          d' <- advance d 2
          q <- punctAt 40 p
          arguments q f d' (max h (f+d')) (SizingFrame Aggregate d' frames)
      | c == 33 || c == 95 || (65 <= c && c <= 90) = named Typed p f d h frames
      | otherwise = scalar p f d h frames
      where !c = byte p

    record !p !f !d !h !frames
      | byte p == 40 = do
          q <- punctAt 40 p
          d' <- advance d 2
          named Named q f d' (max h (f+d')) (SizingFrame Complex d' frames)
      | otherwise = named Named p f d h frames

    named tag !p !f !d !h !frames = do
      end <- tokenEndAt src p
      q <- next end
      namedBody tag p end q f d h frames

    namedBody tag !begin !end !p !f !d !h !frames = do
      -- Two frame words, then the constructor-name atom and its slot zero.
      depth <- advance d 2
      d' <- advance depth 1
      f' <- advance f (1 + (end-begin+7) `quot` 8)
      q <- punctAt 40 p
      arguments q f' d' (max h (f'+d')) (SizingFrame tag depth frames)

    arguments !p !f !d !h !frames
      | byte p == 41 = endGroup p f d h frames
      | otherwise = value p f d h frames

    endGroup !p !f !d !h !frames = do
      q <- punctAt 41 p
      closeFrame q f d h frames

    closeFrame !p !f !d !h !frames = case frames of
      SizingRoot -> throwSTE (problem p "empty sizing stack")
      SizingFrame { sizingTag = tag, sizingDepth = depth, sizingParent = parent } -> do
        let !n = d-depth
        when (n < 0) (throwSTE "invalid sizing depth")
        case tag of
          Typed | n /= 2 -> throwSTE (problem p "typed value needs one argument")
          Exchange | n < 2 -> throwSTE (problem p "missing DATA section")
          _ -> pure ()
        f' <- advance f (1+n)
        -- reserve happens while all child slots and both frame words are live.
        let !h' = max h (f'+d)
            !d' = depth-1
        case tag of
          Assignment -> assignments p f' d' h' parent
          Exchange -> finish p f' d' h'
          _ -> after p f' d' h' parent

    after !p !f !d !h !frames = case frames of
      SizingRoot -> finish p f d h
      SizingFrame { sizingTag = tag } -> case tag of
        Aggregate -> separator p f d h frames
        Typed -> separator p f d h frames
        Named -> separator p f d h frames
        Complex | byte p == 41 -> endGroup p f d h frames
                | otherwise -> named Named p f d h frames
        Header -> do q <- punctAt 59 p; headers q f d h frames
        Exchange -> sections p f d h frames
        Section -> do q <- punctAt 59 p; assignments q f d h frames
        Assignment -> do q <- punctAt 59 p; closeFrame q f d h frames

    separator !p !f !d !h !frames
      | byte p == 44 = do q <- punctAt 44 p; value q f d h frames
      | otherwise = endGroup p f d h frames

    headers !p !f !d !h !frames = do
      end <- tokenEndAt src p
      q <- next end
      if rawTokenSlice src p end == "ENDSEC" && byte q == 59
        then do r <- punctAt 59 q; closeFrame r f d h frames
        else namedBody Named p end q f d h frames

    sections !p !f !d !h !frames = do
      end <- tokenEndAt src p
      q <- next end
      case rawTokenSlice src p end of
        "DATA" -> do
          depth <- advance d 2
          let !section = SizingFrame Section depth frames
          if byte q == 40 then do
            depth' <- advance depth 2
            r <- punctAt 40 q
            arguments r f depth' (max h (f+depth')) (SizingFrame Aggregate depth' section)
          else do
            d' <- advance depth 1
            r <- punctAt 59 q
            assignments r f d' (max h (f+d')) section
        "END-ISO-10303-21" -> do r <- punctAt 59 q; closeFrame r f d h frames
        section -> throwSTE (problem p ("unsupported exchange section " ++ show section))

    assignments !p !f !d !h !frames
      | byte p == 35 = do
          -- The assignment ID always occupies a two-word box: no decoding.
          end <- tokenEndAt src p
          q <- next end
          r <- punctAt 61 q
          depth <- advance d 2
          d' <- advance depth 1
          f' <- advance f 2
          record r f' d' (max h (f'+d')) (SizingFrame Assignment depth frames)
      | otherwise = do q <- keyword "ENDSEC" p; closeFrame q f d h frames

sizeFile :: B.ByteString -> Either String SlabSizing
sizeFile = scanSizing 9

load :: Word8 -> B.ByteString -> Either String (Slab,Int)
load entry src = do
  sizing <- scanSizing entry src
  loadSized entry sizing src

loadSized :: Word8 -> SlabSizing -> B.ByteString -> Either String (Slab,Int)
loadSized entry sizing src = handleSTE id $ do
  let !capacityWords = peakArenaWords sizing
  when (capacityWords <= 0 || capacityWords > maxBound `quot` 8)
    (throwSTE "sized arena byte count exceeds Int range")
  arena <- newByteArray (8 * capacityWords)
  let initial = BuildState 0 0 arena 0 0 0
      (owner,start,_) = BI.toForeignPtr src
      ptr = plusPtr (unsafeForeignPtrToPtr owner) start
  ((), final) <- runStateT (walk entry src ptr) initial
  touch owner
  unless (cursor final == B.length src) (throwSTE (problem (cursor final) "unexpected token"))
  unless (frameDepth final == 0 && stackDepth final == 1) (throwSTE "expected one complete root")
  capacity <- getSizeofMutableByteArray (buffer final)
  unless (wordFrontier final == finalSlabWords sizing && capacity == 8 * capacityWords)
    (throwSTE "sizing scan disagrees with builder")
  root <- readByteArray (buffer final) (capacity `quot` 8 - 1)
  -- freezeByteArray copies exactly this prefix into a fresh immutable array.
  heap <- freezeByteArray (buffer final) 0 (8 * wordFrontier final)
  let !slab = Slab heap (SlotWord root)
      !count = entities final
  pure (slab,count)

loadValue, loadRecord :: B.ByteString -> Either String Slab
loadValue src = fst <$> load 0 src
loadRecord src = fst <$> load 1 src

loadFile :: B.ByteString -> Either String (Slab, Int)
loadFile = load 9

loadFileSized :: SlabSizing -> B.ByteString -> Either String (Slab, Int)
loadFileSized = loadSized 9

-- Follow slots in syntactic order. Objects may be shared or placed anywhere
-- in the slab. As for the builder, references must form an acyclic graph.
render :: Word8 -> Slab -> Either String Out.Builder
render mode (Slab heap root) = do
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
    exchange s = do
      (kind,n,p) <- object s
      unless (kind == 9 && n >= 2) (Left "invalid exchange")
      (hk,hn,hp) <- object (slot p)
      unless (hk == 0) (Left "invalid HEADER")
      hs <- headers hp (hp+hn) "ISO-10303-21;\nHEADER;\n"
      ds <- sections (p+1) (p+n) (hs <> "ENDSEC;\n")
      pure (ds <> "END-ISO-10303-21;\n")
    headers !i !end !prefix
      | i == end = Right prefix
      | otherwise = do
          header <- record False (slot i)
          headers (i+1) end (prefix <> header <> ";\n")
    sections !i !end !prefix
      | i == end = Right prefix
      | otherwise = do
          (kind,n,p) <- object (slot i)
          unless (kind == 10 && n >= 1) (Left "invalid DATA section")
          params <- if slot p == missingSlot then Right mempty else do
            (pk,pn,pp) <- object (slot p)
            unless (pk == 0) (Left "invalid DATA parameters")
            arguments pp pn
          rows <- assignments (p+1) (p+n) (prefix <> "DATA" <> params <> ";\n")
          sections (i+1) end (rows <> "ENDSEC;\n")
    assignments !i !end !prefix
      | i == end = Right prefix
      | otherwise = do
          (kind,n,p) <- object (slot i)
          unless (kind == 11 && n == 2) (Left "invalid assignment")
          (ik,width,idAt) <- object (slot p)
          unless (ik == 6 && width == 1 && raw idAt /= 0) (Left "invalid entity id")
          rhs <- record True (slot (p+1))
          assignments (i+1) end (prefix <> "#" <> Out.word64Dec (raw idAt) <> "=" <> rhs <> ";\n")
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
