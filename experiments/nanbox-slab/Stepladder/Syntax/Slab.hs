{-# LANGUAGE BangPatterns, MagicHash, OverloadedStrings, StandaloneKindSignatures #-}
{-# LANGUAGE UnboxedSums, UnliftedDatatypes #-}

-- | A single STEP parameter or record, independent of schema. Offsets in
-- references count words; offsets in the two-word atom descriptors count bytes.
module Stepladder.Syntax.Slab
  ( Slab(..), loadValue, renderValue, loadRecord, renderRecord ) where

import Control.Monad (unless, when)
import Control.Monad.Primitive (touch)
import Control.Monad.STE (STE, handleSTE, throwSTE)
import Control.Monad.Trans.Class (lift)
import Control.Monad.Trans.State.Strict (StateT, get, put, runStateT)
import qualified Data.ByteString as B
import qualified Data.ByteString.Builder as Out
import qualified Data.ByteString.Internal as BI
import qualified Data.ByteString.Lazy as L
import qualified Data.ByteString.Short.Internal as Short
import Data.Int (Int64)
import Data.Primitive.ByteArray
  ( ByteArray, MutableByteArray, copyPtrToMutableByteArray, indexByteArray
  , newByteArray, sizeofByteArray, getSizeofMutableByteArray, unsafeFreezeByteArray
  , writeByteArray )
import qualified Data.Text.Encoding as Text
import Data.Word (Word8, Word64)
import Foreign.ForeignPtr.Unsafe (unsafeForeignPtrToPtr)
import Foreign.Ptr (Ptr, plusPtr)
import GHC.Exts (Int(I#), Int#, UnliftedType)
import Stepladder.Codec (parseStepValue)
import Stepladder.Internal.Label (decimalLabel#)
import Stepladder.Numeric (decodeReal, encodeReal)
import Stepladder.Syntax.Slot
import StructuralIndex (comment, quoted)
import qualified StructuralTree as T

data Slab = Slab
  { objectWords :: !ByteArray, bytePool :: !ByteArray, rootSlot :: !SlotWord }

-- The span stack is in decreasing destination order. Subtracting byteWidth#
-- from the running end recovers each destination without a third offset.
type CopyStack :: UnliftedType
data CopyStack = Done
  | Copy { sourceBegin# :: Int#, byteWidth# :: Int#, olderSpans :: CopyStack }

data BuildState s = BuildState
  { buffer :: !(MutableByteArray s), wordFrontier :: !Int
  , byteFrontier :: !Int, spans :: CopyStack }

type Build s = StateT (BuildState s) (STE String s)

offset :: T.Offset -> Int
offset x = I# (T.offset# x)

arity :: T.Count -> Int
arity x = I# (T.count# x)

problem :: Int -> String -> String
problem pos message = "byte " ++ show pos ++ ": " ++ message

physical :: Word8 -> Bool
physical c = c < 32 || c == 127

-- Physical controls disappear even inside a token. Comments and print
-- controls are trivia only at token boundaries (or inside quoted literals).
skip :: B.ByteString -> Int -> Int -> Either String Int
skip src end = go
  where
    byte = B.index src
    next !i | i < end && physical (byte i) = next (i + 1)
            | otherwise = i
    go !i
      | p == end = Right p
      | byte p == 32 = go (p+1)
      | byte p == 47 && q < end && byte q == 42 =
          case comment src end p (q+1) of
            (# err | #) -> Left (show err)
            (# | j #) -> go (I# j)
      | byte p == 92 && q < end && (byte q == 78 || byte q == 70)
        && r < end && byte r == 92 = go (r+1)
      | otherwise = Right p
      where p = next i; q = next (p+1); r = next (q+1)

onlyTrivia :: B.ByteString -> Int -> Int -> Either String ()
onlyTrivia src start end = do
  after <- skip src end start
  unless (after == end) (Left (problem after "unexpected token"))

-- Return the physical half-open span. No token copies on the common path.
token :: B.ByteString -> Int -> Int -> Either String (Int, Int)
token src lo hi = do
  start <- skip src hi lo
  when (start == hi) (Left (problem start "expected token"))
  let c = B.index src start
      plain !i !stop
        | i == hi = stop
        | physical b = plain (i+1) stop
        | b == 32 || b == 47 || b == 92 = stop
        | otherwise = plain (i+1) (i+1)
        where b = B.index src i
  end <- if c == 39 || c == 34
    then case quoted src hi c start (start+1) of
      (# err | #) -> Left (show err)
      (# | j #) -> Right (I# j)
    else Right (plain start start)
  when (end == start) (Left (problem start "invalid token"))
  onlyTrivia src end hi
  pure (start,end)

logical :: B.ByteString -> Int -> Int -> B.ByteString
logical src start end =
  let raw = B.take (end-start) (B.drop start src)
  in if B.any physical raw then B.filter (not . physical) raw else raw

identifier :: B.ByteString -> Bool
identifier bs = case B.uncons bs of
  Just (c,rest) -> initial c && B.all (\b -> initial b || (48 <= b && b <= 57)) rest
  Nothing -> False
  where initial c = (65 <= c && c <= 90) || c == 95

-- The label helper may promote to Integer. Bound significant digits first;
-- long zero padding is legal and never forces bignum accumulation.
magnitude :: B.ByteString -> Either String Word64
magnitude digits
  | B.null digits = Left "missing decimal digits"
  | B.null significant = Right 0
  | B.length significant > 20 = Left "decimal magnitude exceeds Word64"
  | otherwise = case decimalLabel# significant of
      (# (# #) | | #) -> Left "expected decimal digits"
      (# | i | #) -> Right (fromIntegral i)
      (# | | i #) | i <= toInteger (maxBound :: Word64) -> Right (fromInteger i)
                   | otherwise -> Left "decimal magnitude exceeds Word64"
  where significant = B.dropWhile (== 48) digits

integer :: B.ByteString -> Either String Int64
integer bs = do
  let negative = B.head bs == 45
  n <- magnitude (if negative || B.head bs == 43 then B.tail bs else bs)
  let limit = if negative then 0x8000000000000000 else 0x7fffffffffffffff
  when (n > limit) (Left "INTEGER outside Int64")
  pure (if negative then fromIntegral (negate n) else fromIntegral n)

-- The total can equal 2^48: the final addressed word then has offset 2^48-1.
advance :: Int -> Int -> Either String Int
advance !used !count
  | count < 0 || count > 0x1000000000000 - used = Left "slab exceeds 48-bit word offsets"
  | otherwise = Right (used + count)

-- Sizing traverses the existing spines, not a second delimiter scan.
-- INTEGER needs a range decision here and is converted again at emission.
-- REAL, external labels and escaped literals are decoded only at emission.
sizeScalar :: B.ByteString -> Int -> Int -> Int -> Either String Int
sizeScalar src lo hi !used = do
  (start,end) <- token src lo hi
  case B.index src start of
    36 -> pure used
    42 -> pure used
    35 -> advance used 2
    39 -> advance used 3
    34 -> advance used 3
    46 -> advance used 3
    _ | B.elem 46 spelling -> pure used
      | otherwise -> do
          i <- integer (logical src start end)
          if fitsSmall i then pure used else advance used 2
      where spelling = B.take (end-start) (B.drop start src)

-- Each value field has at most one immediate group. At a comma, consume
-- exactly that head if it falls in the field; the tail belongs to the left.
sizeGroup :: B.ByteString -> Int -> Int -> T.Groups -> Int -> Either String Int
sizeGroup src lo hi T.NoGroups !used = sizeScalar src lo hi used
sizeGroup src lo hi (T.Group open close count commas children _) !used = do
  when (offset open < lo || offset close >= hi) (Left (problem lo "group outside field"))
  start <- skip src (offset open) lo
  n <- advance used (arity count + if start == offset open then 1 else 5)
  if arity count == 0 then pure n else fields (offset close) commas children n
  where
    fields !end separators groups !n =
      let !begin = case separators of
            T.NoPositions -> offset open + 1
            T.Position comma _ -> offset comma + 1
          more !total remaining = case separators of
            T.NoPositions -> case remaining of
              T.NoGroups -> pure total
              _ -> Left (problem begin "multiple groups in field")
            T.Position comma rest -> fields (offset comma) rest remaining total
      in case groups of
        g@(T.Group start _ _ _ _ rest) | offset start >= begin ->
          sizeGroup src begin end g n >>= \total -> more total rest
        _ -> sizeScalar src begin end n >>= \total -> more total groups

failure :: String -> Build s a
failure = lift . throwSTE

checked :: Either String a -> Build s a
checked = either failure pure

write :: Int -> Word64 -> Build s ()
write !i !w = do
  st <- get
  unless (i >= 0 && i < wordFrontier st) (failure "write outside reserved slab")
  lift (writeByteArray (buffer st) i w)

reserve :: Word8 -> Int -> Build s Int
reserve kind count = do
  st <- get
  let !base = wordFrontier st
  header <- checked (packHeader kind count)
  end <- checked (advance base (1+count))
  bytes <- lift (getSizeofMutableByteArray (buffer st))
  when (end > bytes `quot` 8) (failure "slab capacity exceeded")
  put $! st { wordFrontier = end }
  write base header
  pure base

reference :: Int -> Build s SlotWord
reference = checked . refSlot . WordOffset

atom :: Word8 -> Int -> Int -> Build s SlotWord
atom kind start end = do
  base <- reserve kind 2
  st <- get
  let !dst = byteFrontier st
      !width = end-start
  when (width < 0 || width > maxBound-dst) (failure "pool offset overflow")
  case (start,width) of
    (I# src, I# bytes) -> put $! st
      { byteFrontier = dst + width
      , spans = Copy { sourceBegin# = src, byteWidth# = bytes, olderSpans = spans st } }
  write (base+1) (fromIntegral dst)
  write (base+2) (fromIntegral width)
  reference base

name :: B.ByteString -> Int -> Int -> Build s SlotWord
name src lo hi = do
  (start,end) <- checked (token src lo hi)
  let bs = logical src start end
      body = if B.head bs == 33 then B.tail bs else bs
  unless (identifier body) (failure (problem start "expected constructor name"))
  atom 2 start end

scalar :: B.ByteString -> Int -> Int -> Build s SlotWord
scalar src lo hi = do
  (start,end) <- checked (token src lo hi)
  let bs = logical src start end
      bad message = failure (problem start message)
      literal kind = do
        -- Validate only this individual quoted lexeme, never the enclosing tree.
        case Text.decodeUtf8' bs of
          Left err -> bad (show err)
          Right txt -> case parseStepValue "literal" txt of
            Left err -> bad (show err)
            Right _ -> atom kind start end
  case B.head bs of
    36 | B.length bs == 1 -> pure missingSlot
    42 | B.length bs == 1 -> pure derivedSlot
    39 -> literal 3
    34 -> literal 7
    46 | B.length bs >= 3 && B.last bs == 46 && identifier (B.init (B.tail bs)) ->
      atom 4 start end
    35 -> do
      n <- checked (magnitude (B.tail bs))
      when (n == 0) (failure (problem start "expected positive STEP id"))
      base <- reserve 6 1
      write (base+1) n
      reference base
    _ | B.elem 46 bs -> case decodeReal bs of
          Left err -> bad (show err)
          Right x -> checked (realSlot x)
      | otherwise -> do
          i <- checked (integer bs)
          case smallIntSlot i of
            Just s -> pure s
            Nothing -> do
              base <- reserve 5 1
              write (base+1) (fromIntegral i)
              checked (intBoxSlot (WordOffset base))

-- A named value has exactly one argument. A record permits any arity.
-- Stage the constructor name last: it occupies slot zero, so this preserves
-- strictly descending positional writes even for the name reference.
group :: Bool -> B.ByteString -> Int -> Int -> T.Groups -> Build s SlotWord
group isRecord src lo hi T.NoGroups
  | isRecord = failure (problem lo "expected record")
  | otherwise = scalar src lo hi
group isRecord src lo hi (T.Group open close count commas children _) = do
  let !left = offset open
      !right = offset close
      !n = arity count
  when (left < lo || right >= hi) (failure (problem lo "group outside field"))
  checked (onlyTrivia src (right+1) hi)
  start <- checked (skip src left lo)
  let named = start /= left
  when (isRecord && not named) (failure (problem lo "expected named record"))
  when (not isRecord && named && n /= 1) (failure (problem lo "typed value needs one argument"))
  base <- reserve (if named then 1 else 0) (n + fromEnum named)
  when (n > 0) (fields (base+n+fromEnum named) right commas children)
  when named (name src start left >>= write (base+1) . slotBits)
  reference base
  where
    fields !index !end separators groups =
      let !begin = case separators of
            T.NoPositions -> offset open + 1
            T.Position comma _ -> offset comma + 1
          more !slot remaining = do
            write index (slotBits slot)
            case separators of
              T.NoPositions -> case remaining of
                T.NoGroups -> pure ()
                _ -> failure (problem begin "multiple groups in field")
              T.Position comma rest -> fields (index-1) (offset comma) rest remaining
      in case groups of
        g@(T.Group start _ _ _ _ rest) | offset start >= begin ->
          group False src begin end g >>= \slot -> more slot rest
        _ -> scalar src begin end >>= \slot -> more slot groups

-- Complex records contain juxtaposed named records, not comma-separated
-- fields. A component name starts after its left sibling's closing delimiter.
componentStart :: Int -> T.Groups -> Int
componentStart !first T.NoGroups = first
componentStart _ (T.Group _ close _ _ _ _) = offset close + 1

sizeComplex :: B.ByteString -> Int -> Int -> T.Groups -> Either String (Int,Int)
sizeComplex src first limit = go 0 1 limit
  where
    go !n !used !_ T.NoGroups
      | n == 0 = Left (problem first "empty complex record")
      | otherwise = Right (used,n)
    go !n !used !end g@(T.Group _ close _ _ _ rest) = do
      onlyTrivia src (offset close+1) end
      let !start = componentStart first rest
      withSlot <- advance used 1
      total <- sizeGroup src start (offset close+1) g withSlot
      go (n+1) total start rest

complex :: B.ByteString -> Int -> Int -> T.Groups -> Build s SlotWord
complex src first n children = do
  base <- reserve 8 n
  let go !i T.NoGroups = unless (i == 0) (failure "complex record count mismatch")
      go !i g@(T.Group _ close _ _ _ rest) = do
        slot <- group True src (componentStart first rest) (offset close+1) g
        write (base+i) (slotBits slot)
        go (i-1) rest
  go n children
  reference base

materialize :: B.ByteString -> Int -> CopyStack -> STE String s ByteArray
materialize src total copies = do
  target <- newByteArray total
  let (owner, start, size) = BI.toForeignPtr src
      ptr = unsafeForeignPtrToPtr owner `plusPtr` start
      fill !end Done = unless (end == 0) (throwSTE "pool frontier mismatch")
      fill !end Copy { sourceBegin# = begin#, byteWidth# = width#, olderSpans = rest } = do
        let !begin = I# begin#
            !width = I# width#
        unless (width >= 0 && width <= end && begin >= 0 && begin <= size-width)
          (throwSTE "copy outside source or pool")
        let !dst = end-width
        copyPtrToMutableByteArray target dst (ptr `plusPtr` begin :: Ptr Word8) width
        fill dst rest
  fill total copies
  touch src
  unsafeFreezeByteArray target

-- The scan owns input coordinates, but nothing in the frozen slab does.
load :: Bool -> B.ByteString -> Either String Slab
load isRecord src = do
  tree <- either (Left . show) Right (T.scan src)
  let roots = T.rootGroups tree
      !end = B.length src
  (capacity,components) <- case roots of
    T.NoGroups | isRecord -> Left "expected record"
               | otherwise -> (,0) <$> sizeScalar src 0 end 0
    g@(T.Group open close _ commas children T.NoGroups) -> do
      first <- skip src (offset open) 0
      if isRecord && first == offset open
        then do
          onlyTrivia src (offset close+1) end
          case commas of
            T.NoPositions -> sizeComplex src (first+1) (offset close) children
            _ -> Left "complex record components cannot have commas"
        else (,0) <$> sizeGroup src 0 end g 0
    _ -> Left "expected one top-level group"
  handleSTE id $ do
    -- advance caps capacity at 2^48 words; the byte product fits a 64-bit Int.
    target <- newByteArray (capacity*8)
    let initial = BuildState target 0 0 Done
        action = case roots of
          T.Group open _ _ _ children _ | components > 0 ->
            complex src (offset open+1) components children
          _ -> group isRecord src 0 end roots
    (root, final) <- runStateT action initial
    unless (wordFrontier final == capacity) (throwSTE "slab frontier mismatch")
    pool <- materialize src (byteFrontier final) (spans final)
    frozen <- unsafeFreezeByteArray target
    pure $! Slab frozen pool root

loadValue, loadRecord :: B.ByteString -> Either String Slab
loadValue = load False
loadRecord = load True

-- Follow slots in syntactic order. Objects may be shared or placed anywhere
-- in the slab. As for the builder, references must form an acyclic graph.
render :: Bool -> Slab -> Either String B.ByteString
render isRecord (Slab heap bytes root) = do
  unless (sizeofByteArray heap `rem` 8 == 0) (Left "misaligned slab length")
  out <- if isRecord then record True root else value root
  pure (L.toStrict (Out.toLazyByteString out))
  where
    size = sizeofByteArray heap `quot` 8
    pool = Short.fromShort (Short.ShortByteString bytes)
    raw :: Int -> Word64
    raw = indexByteArray heap
    slot = SlotWord . raw
    target (WordOffset i) = do
      unless (i >= 0 && i < size) (Left "invalid slab reference")
      let (!kind,!n) = unpackHeader (raw i)
      when (n > size-i-1) (Left "truncated slab object")
      pure (kind,n,i+1)
    object s = case asRef s of
      Just ref -> target ref
      Nothing -> Left "expected object reference"
    text !payload n = do
      unless (n == 2) (Left "invalid atom descriptor")
      let !start = raw payload
          !width = raw (payload+1)
          !limit = fromIntegral (B.length pool)
      unless (start <= limit && width <= limit-start) (Left "atom outside byte pool")
      pure (Out.byteString (B.take (fromIntegral width) (B.drop (fromIntegral start) pool)))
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
    components !i !end !prefix
      | i == end = Right (prefix <> ")")
      | otherwise = do
          component <- record False (slot i)
          components (i+1) end (prefix <> component)

renderValue, renderRecord :: Slab -> Either String B.ByteString
renderValue = render False
renderRecord = render True
