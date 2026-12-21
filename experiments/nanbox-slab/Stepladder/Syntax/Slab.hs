{-# LANGUAGE BangPatterns, MagicHash, OverloadedStrings, StandaloneKindSignatures #-}
{-# LANGUAGE UnboxedSums, UnliftedDatatypes #-}

-- | STEP parameters, records and exchange files, independent of schema. Offsets in
-- references count words; offsets in the two-word atom descriptors count bytes.
module Stepladder.Syntax.Slab
  ( Slab(..), loadValue, renderValue, loadRecord, renderRecord
  , loadFile, encodeFile, renderFile ) where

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
import Data.Word (Word8, Word64)
import Foreign.ForeignPtr.Unsafe (unsafeForeignPtrToPtr)
import Foreign.Ptr (Ptr, plusPtr)
import GHC.Exts (Int(I#), Int#, UnliftedType, Word64#)
import GHC.Word (Word64(W64#))
import Stepladder.Internal.Label (decimalLabel#)
import Stepladder.Numeric (decodeReal, encodeReal)
import Stepladder.Syntax.Slot
import StructuralIndex (comment, quoted)

data Slab = Slab
  { objectWords :: !ByteArray, bytePool :: !ByteArray, rootSlot :: !SlotWord }

-- A plan is a reversed spine of positional slots. Numeric words are final;
-- only references still need placement. Atom spans borrow no source owner.
type Children :: UnliftedType
data Children = Nil
  | Immediate { bits# :: Word64#, rest :: Children }
  | Box { kind# :: Int#, payload# :: Word64#, rest :: Children }
  | Atom { kind# :: Int#, start# :: Int#, width# :: Int#, rest :: Children }
  | Parent { kind# :: Int#, arity# :: Int#, nested :: Children, rest :: Children }

data Scan = Scan
  { cursor :: !Int, totalWords :: !Int, totalBytes :: !Int, entities :: !Int
  , arity :: !Int, children :: Children }

data BuildState s = BuildState
  { buffer :: !(MutableByteArray s), wordFrontier :: !Int
  , poolBuffer :: !(MutableByteArray s), byteFrontier :: !Int }

type Build s = StateT (BuildState s) (STE String s)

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

-- The cursor always points to the first non-trivia byte, or EOF. Physical
-- controls may occur inside tokens; no normalized document copy is made.
peek :: B.ByteString -> Scan -> Word8
peek src st
  | cursor st == B.length src = 0
  | otherwise = B.index src (cursor st)

following :: B.ByteString -> Scan -> Int -> Either String Scan
following src st end = do
  i <- skip src (B.length src) end
  pure $! st { cursor = i }

punct :: B.ByteString -> Word8 -> Scan -> Either String Scan
punct src c st
  | peek src st == c = following src st (cursor st + 1)
  | otherwise = Left (problem (cursor st) ("expected " ++ [toEnum (fromIntegral c)]))

tokenEnd :: B.ByteString -> Scan -> Either String Int
tokenEnd src st
  | start == size = Left (problem start "unexpected end of input")
  | c == 39 || c == 34 = case quoted src size c start (start+1) of
      (# err | #) -> Left (show err)
      (# | j #) -> Right (I# j)
  | stop == start = Left (problem start "expected token")
  | otherwise = Right stop
  where
    start = cursor st
    size = B.length src
    c = B.index src start
    stop = plain start start
    plain !i !end
      | i == size = end
      | physical b = plain (i+1) end
      | b == 32 || b == 47 || b == 92 || b == 40 || b == 41 || b == 44 ||
        b == 59 || b == 61 = end
      | otherwise = plain (i+1) (i+1)
      where b = B.index src i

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

-- A child charges the words for its own object. Its positional slot is
-- charged exactly once, when the containing parent closes. The root has no
-- containing parent: its slot lives in Slab rather than the word array.
inside :: Scan -> Scan
inside st = st { arity = 0, children = Nil }

parent :: Int -> Scan -> Scan -> Either String Scan
parent (I# k) outer inner = do
  let !(I# n) = arity inner
  total <- advance (totalWords inner) (1 + arity inner)
  pure $! inner { totalWords = total, arity = arity outer + 1
                , children = Parent k n (children inner) (children outer) }

immediate :: SlotWord -> Scan -> Scan
immediate (SlotWord (W64# bits)) st =
  st { arity = arity st + 1, children = Immediate bits (children st) }

box :: Int -> Word64 -> Scan -> Either String Scan
box (I# k) (W64# bits) st = do
  total <- advance (totalWords st) 2
  pure $! st { totalWords = total, arity = arity st + 1
             , children = Box k bits (children st) }

atom :: Int -> Int -> Scan -> Either String Scan
atom (I# k) end st = do
  let !(I# start) = cursor st
      !width@(I# len) = end - cursor st
  when (width < 0 || width > maxBound - totalBytes st) (Left "pool offset overflow")
  total <- advance (totalWords st) 3
  pure $! st { totalWords = total, totalBytes = totalBytes st + width
             , arity = arity st + 1, children = Atom k start len (children st) }

scalar :: B.ByteString -> Scan -> Either String Scan
scalar src st = do
  end <- tokenEnd src st
  let start = cursor st
      bs = logical src start end
      bad message = Left (problem start message)
  next <- case B.index src start of
    36 | B.length bs == 1 -> Right (immediate missingSlot st)
    42 | B.length bs == 1 -> Right (immediate derivedSlot st)
    -- Input literals are assumed valid. The lexical scan has already found
    -- their extent; preserve the bytes without decoding their contents.
    39 -> atom 3 end st
    34 -> atom 7 end st
    46 | B.length bs >= 3 && B.last bs == 46 && identifier (B.init (B.tail bs)) ->
      atom 4 end st
    35 -> do
      n <- magnitude (B.tail bs)
      if n == 0 then bad "expected positive STEP id" else box 6 n st
    _ | B.elem 46 bs -> case decodeReal bs of
          Left err -> bad (show err)
          Right x -> do
            slot <- realSlot x
            pure $! immediate slot st
      | otherwise -> do
          i <- integer bs
          case smallIntSlot i of
            Just s -> pure $! immediate s st
            Nothing -> box 5 (fromIntegral i) st
  following src next end

valueAt :: B.ByteString -> Scan -> Either String Scan
valueAt src st
  | c == 40 = argumentsAt src (inside st) >>= parent 0 st
  | c == 33 || c == 95 || (65 <= c && c <= 90) = do
      result <- namedAt src st
      case children result of
        Parent { arity# = 2# } -> Right result
        _ -> Left (problem (cursor st) "typed value needs one argument")
  | otherwise = scalar src st
  where c = peek src st

argumentsAt :: B.ByteString -> Scan -> Either String Scan
argumentsAt src st = do
  first <- punct src 40 st
  if peek src first == 41 then punct src 41 first else loop first
  where
    loop current = do
      next <- valueAt src current
      if peek src next == 44 then punct src 44 next >>= loop else punct src 41 next

namedAt :: B.ByteString -> Scan -> Either String Scan
namedAt src st = do
  end <- tokenEnd src st
  let bs = logical src (cursor st) end
      body = if B.head bs == 33 then B.tail bs else bs
  unless (identifier body) (Left (problem (cursor st) "expected constructor name"))
  -- Name is the first pushed slot, hence the final write in the reversed spine.
  label <- atom 2 end (inside st)
  open <- following src label end
  argumentsAt src open >>= parent 1 st

recordAt :: B.ByteString -> Scan -> Either String Scan
recordAt src st
  | peek src st == 40 = punct src 40 (inside st) >>= components
  | otherwise = namedAt src st
  where
    components current = do
      next <- namedAt src current
      if peek src next == 41
        then punct src 41 next >>= parent 8 st
        else components next

-- 9 exchange [header aggregate, DATA sections ...]
-- 10 DATA [parameters aggregate or $, assignments ...]
-- 11 assignment [positive external id box, simple or complex record]
exchangeAt :: B.ByteString -> Scan -> Either String Scan
exchangeAt src start = do
  h <- keyword "ISO-10303-21" start >>= semi >>= keyword "HEADER" >>= semi
  hs <- headers (inside h)
  doc <- parent 0 h hs
  sections doc
  where
    semi = punct src 59
    keyword expected st = do
      end <- tokenEnd src st
      unless (logical src (cursor st) end == expected)
        (Left (problem (cursor st) ("expected " ++ show expected)))
      following src st end
    headers st = do
      end <- tokenEnd src st
      after <- following src st end
      if logical src (cursor st) end == "ENDSEC" && peek src after == 59
        then semi after
        else namedAt src st >>= semi >>= headers
    sections st = do
      end <- tokenEnd src st
      after <- following src st end
      case logical src (cursor st) end of
        "DATA" -> do
          let initial = inside after
          params <- if peek src initial == 40
            then argumentsAt src (inside initial) >>= parent 0 initial
            else pure (immediate missingSlot initial)
          finished <- semi params >>= assignments
          parent 10 st finished >>= sections
        "END-ISO-10303-21" | arity st > 1 -> semi after >>= parent 9 start
                           | otherwise -> Left (problem (cursor st) "missing DATA section")
        section -> Left (problem (cursor st) ("unsupported exchange section " ++ show section))
    assignments st
      | peek src st == 35 = do
          label <- scalar src (inside st)
          body <- punct src 61 label >>= recordAt src >>= semi
          next <- parent 11 st body
          assignments $! next { entities = entities next + 1 }
      | otherwise = keyword "ENDSEC" st >>= semi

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

-- Reservation precedes emission of every child, including slot zero. The
-- source owner is held once by build; no plan node or frozen object owns it.
emit :: Ptr Word8 -> Int -> Children -> Build s SlotWord
emit _ _ Nil = failure "expected planned slot"
emit _ _ Immediate { bits# = w } = pure (SlotWord (W64# w))
emit _ _ Box { kind# = k, payload# = payload } = do
  let kind = fromIntegral (I# k)
  base <- reserve kind 1
  write (base+1) (W64# payload)
  if kind == 5 then checked (intBoxSlot (WordOffset base)) else reference base
emit src size Atom { kind# = k, start# = start, width# = width } = do
  base <- reserve (fromIntegral (I# k)) 2
  st <- get
  let !dst = byteFrontier st
      !begin = I# start
      !len = I# width
  capacity <- lift (getSizeofMutableByteArray (poolBuffer st))
  unless (len >= 0 && begin >= 0 && begin <= size-len && dst <= capacity-len)
    (failure "copy outside source or pool")
  lift (copyPtrToMutableByteArray (poolBuffer st) dst (plusPtr src begin :: Ptr Word8) len)
  put $! st { byteFrontier = dst + len }
  write (base+1) (fromIntegral dst)
  write (base+2) (fromIntegral len)
  reference base
emit src size Parent { kind# = k, arity# = n, nested = entries } = do
  base <- reserve (fromIntegral (I# k)) (I# n)
  let fill !i Nil = unless (i == base) (failure "short child spine")
      fill !i child = do
        when (i <= base) (failure "long child spine")
        slot <- emit src size child
        write i (slotBits slot)
        fill (i-1) (rest child)
  fill (base + I# n) entries
  reference base

build :: B.ByteString -> Scan -> Either String Slab
build src plan = do
  unless (cursor plan == B.length src) (Left (problem (cursor plan) "unexpected token"))
  unless (arity plan == 1) (Left "expected exactly one root")
  let !capacity = totalWords plan
      !bytes = totalBytes plan
      (owner,start,size) = BI.toForeignPtr src
  handleSTE id $ do
    -- advance caps capacity at 2^48 words; the byte product fits a 64-bit Int.
    target <- newByteArray (capacity*8)
    pool <- newByteArray bytes
    let initial = BuildState target 0 pool 0
    (root, final) <- runStateT (emit (plusPtr (unsafeForeignPtrToPtr owner) start)
                                  size (children plan)) initial
    touch owner
    unless (wordFrontier final == capacity && byteFrontier final == bytes)
      (throwSTE "slab frontier mismatch")
    frozen <- unsafeFreezeByteArray target
    copied <- unsafeFreezeByteArray pool
    pure $! Slab frozen copied root

initialScan :: B.ByteString -> Either String Scan
initialScan src = following src (Scan 0 0 0 0 0 Nil) 0

loadValue, loadRecord :: B.ByteString -> Either String Slab
loadValue src = initialScan src >>= valueAt src >>= build src
loadRecord src = initialScan src >>= recordAt src >>= build src

loadFile :: B.ByteString -> Either String (Slab, Int)
loadFile src = do
  plan <- initialScan src >>= exchangeAt src
  let !count = entities plan
  slab <- build src plan
  pure (slab,count)

-- Follow slots in syntactic order. Objects may be shared or placed anywhere
-- in the slab. As for the builder, references must form an acyclic graph.
render :: Word8 -> Slab -> Either String Out.Builder
render mode (Slab heap bytes root) = do
  unless (sizeofByteArray heap `rem` 8 == 0) (Left "misaligned slab length")
  case mode of
    9 -> exchange root
    1 -> record True root
    _ -> value root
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
