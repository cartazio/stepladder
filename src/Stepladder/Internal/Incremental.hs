{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE CPP #-}
{-# LANGUAGE MagicHash #-}
{-# LANGUAGE RankNTypes #-}
-- Author: Carter Schonwald
-- Incremental lexical boundaries for Part 21. Like Scanner, this deliberately
-- leaves token validity to the grammar. Offsets count logical bytes (physical
-- controls removed). Tokens wholly within a chunk are slices: consumers that
-- retain their spelling should copy or intern it. A direct semantic consumer
-- can decode the slice immediately. Unfinished tokens alone span feed calls.
module Stepladder.Internal.Incremental
  ( Lexer, initial, Token, tokenOffset, tokenBytes, feedM, finishM
  , feedSpansM, finishSpansM, feedSpansWith, finishSpansWith
  , feedSpansWith#, finishSpansWith#, logicalChunk ) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Internal as BI
import qualified Data.ByteString.Unsafe as BU
import Control.Monad.STE (STE)
import Data.Word (Word8)
import Foreign.Storable (peekByteOff, pokeByteOff)
#ifdef UNBOX_BYTE_CURSOR
import GHC.Exts ((+#), (>=#), isTrue#)
#endif
import GHC.Exts (Int(I#), Int#)
import Stepladder.Internal.Scanner (ScanError (..))

data Token = Token { tokenOffset :: !Int, tokenBytes :: !B.ByteString }
  deriving (Eq, Show)

data Mode
  = Between | WordRun !Int | NumberRun !Int | Enumeration !Int
  | Quoted !Int !Word8 | Comment !Int

-- Fragments are stored once per chunk, never once per byte. The pending suffix
-- is at most three logical bytes: enough to disambiguate a string directive.
data Lexer = Lexer !Mode !Int ![B.ByteString] !B.ByteString

initial :: Lexer
initial = Lexer Between 0 [] B.empty

feedM :: Monad m
      => (a -> Token -> m a) -> a -> Lexer -> B.ByteString
      -> m (Either ScanError (Lexer, a))
feedM consume = feedSpansM (\acc offset buffer start length' ->
  consume acc (Token offset (B.take length' (B.drop start buffer))))

-- | Deliver logical offset, buffer, start and length. The buffer belongs to
-- this immutable chunk; retain a copy only when retaining a token spelling.
feedSpansM :: Monad m
           => (a -> Int -> B.ByteString -> Int -> Int -> m a)
           -> a -> Lexer -> B.ByteString -> m (Either ScanError (Lexer, a))
feedSpansM consume = feedSpansWith (\acc offset bytes start count next ->
  consume acc offset bytes start count >>= next)

-- | Hand the next lexical step to the consumer, avoiding a monadic result
-- transport at every token when the consumer already has a CPS eliminator.
feedSpansWith :: Monad m
              => (forall r. a -> Int -> B.ByteString -> Int -> Int -> (a -> m r) -> m r)
              -> a -> Lexer -> B.ByteString -> m (Either ScanError (Lexer, a))
feedSpansWith consume = feedSpansWith# (\acc offset bytes begin count next ->
  consume acc offset bytes (I# begin) (I# count) next)

-- | The same scanner with unboxed local span coordinates at the consumer boundary.
-- Keep the state argument visible through both entry points and the driver.
-- Otherwise a typed consumer can build a partial application at every token.
{-# SPECIALIZE feedSpansWith# ::
              (forall r. a -> Int -> B.ByteString -> Int# -> Int# -> (a -> STE e s r) -> STE e s r)
              -> a -> Lexer -> B.ByteString -> STE e s (Either ScanError (Lexer, a)) #-}
feedSpansWith# :: Monad m
              => (forall r. a -> Int -> B.ByteString -> Int# -> Int# -> (a -> m r) -> m r)
              -> a -> Lexer -> B.ByteString -> m (Either ScanError (Lexer, a))
feedSpansWith# consume accumulator lexer bytes
  | B.null bytes = pure (Right (lexer, accumulator))
  | otherwise = drive False consume accumulator lexer (logicalChunk bytes)

-- EOF is an operation, never an interpretation of an empty feed.
finishM :: Monad m
        => (a -> Token -> m a) -> a -> Lexer -> m (Either ScanError a)
finishM consume = finishSpansM (\acc offset buffer start length' ->
  consume acc (Token offset (B.take length' (B.drop start buffer))))

finishSpansM :: Monad m
             => (a -> Int -> B.ByteString -> Int -> Int -> m a)
             -> a -> Lexer -> m (Either ScanError a)
finishSpansM consume = finishSpansWith (\acc offset bytes start count next ->
  consume acc offset bytes start count >>= next)

finishSpansWith :: Monad m
                => (forall r. a -> Int -> B.ByteString -> Int -> Int -> (a -> m r) -> m r)
                -> a -> Lexer -> m (Either ScanError a)
finishSpansWith consume = finishSpansWith# (\acc offset bytes begin count next ->
  consume acc offset bytes (I# begin) (I# count) next)

{-# SPECIALIZE finishSpansWith# ::
                (forall r. a -> Int -> B.ByteString -> Int# -> Int# -> (a -> STE e s r) -> STE e s r)
                -> a -> Lexer -> STE e s (Either ScanError a) #-}
finishSpansWith# :: Monad m
                => (forall r. a -> Int -> B.ByteString -> Int# -> Int# -> (a -> m r) -> m r)
                -> a -> Lexer -> m (Either ScanError a)
finishSpansWith# consume accumulator lexer =
  fmap (fmap snd) (drive True consume accumulator lexer B.empty)

-- | Remove physical controls with one output allocation. The returned slice
-- keeps unused capacity in this bounded input chunk rather than copying it
-- into a second allocation merely to trim that capacity.
logicalChunk :: B.ByteString -> B.ByteString
logicalChunk bytes
  | B.any control bytes = BI.unsafeCreateUptoN size $ \target ->
      BU.unsafeUseAsCString bytes $ \source ->
        let copy !input !output
              | input == size = pure output
              | otherwise = do
                  current <- peekByteOff source input :: IO Word8
                  if control current then copy (input+1) output
                  else do
                    -- output <= input < size; input is read-only and remains
                    -- alive for this copy. Every exposed output byte is written.
                    pokeByteOff target output current
                    copy (input+1) (output+1)
        in copy 0 0
  | otherwise = bytes
  where
    size = B.length bytes
    control byte = byte < 32 || byte == 127

{-# SPECIALIZE drive ::
      Bool -> (forall r. a -> Int -> B.ByteString -> Int# -> Int# -> (a -> STE e s r) -> STE e s r) -> a -> Lexer -> B.ByteString
      -> STE e s (Either ScanError (Lexer, a)) #-}
drive :: Monad m
      => Bool -> (forall r. a -> Int -> B.ByteString -> Int# -> Int# -> (a -> m r) -> m r) -> a -> Lexer -> B.ByteString
      -> m (Either ScanError (Lexer, a))
drive eof consume accumulator (Lexer mode base fragments pending) chunk =
  case mode of
    Between -> between 0 accumulator
    WordRun start -> scanRun WordRun word start fragments 0 0 accumulator
    NumberRun start -> scanRun NumberRun number start fragments 0 0 accumulator
    Enumeration start -> enumeration start fragments 0 0 accumulator
    Quoted start delimiter -> quoted start delimiter fragments 0 0 accumulator
    Comment start -> comment start 0 accumulator
  where
    source | B.null pending = chunk
           | otherwise = pending <> chunk
    !size = B.length source
    byte = B.index source
    slice start end = B.take (end-start) (B.drop start source)
    save pieces start end
      | start == end = pieces
      | otherwise = B.copy (slice start end) : pieces
    suspend current pieces start cursor acc =
      pure (Right (Lexer current (base+cursor)
        (if captures current then save pieces start cursor else [])
        (B.copy (B.drop cursor source)), acc))
    emit start pieces begin end acc =
      case pieces of
        [] -> deliver source begin (end-begin)
        _ -> let bytes = B.concat (reverse (slice begin end : pieces))
             in deliver bytes 0 (B.length bytes)
      where deliver bytes (I# begin#) (I# count#) =
              consume acc start bytes begin# count# (between end)
    failAt err = pure (Left err)
    between !cursor !acc
        | cursor == size = suspend Between [] cursor cursor acc
        | c == 32 = between (advance (== 32) (cursor+1)) acc
        | c == 47 =
            if cursor+1 == size && not eof then suspend Between [] cursor cursor acc
            else if cursor+1 < size && byte (cursor+1) == 42
              then comment (base+cursor) (cursor+2) acc
              else failAt (Unexpected (base+cursor) c)
        | c == 92 =
            if size-cursor < 3 && not eof then suspend Between [] cursor cursor acc
            else if cursor+2 < size && byte (cursor+1) `elem` [78,70] && byte (cursor+2) == 92
              then between (cursor+3) acc
              else failAt (Unexpected (base+cursor) c)
        | c == 39 || c == 34 = quoted (base+cursor) c [] cursor (cursor+1) acc
        | letter c || c `elem` [33,35,64] = scanRun WordRun word (base+cursor) [] cursor (cursor+1) acc
        | digit c || c == 43 || c == 45 = scanRun NumberRun number (base+cursor) [] cursor (cursor+1) acc
        | c == 46 = enumeration (base+cursor) [] cursor (cursor+1) acc
        | c `elem` [40,41,44,59,61,36,42,60,62] = emit (base+cursor) [] cursor (cursor+1) acc
        | otherwise = failAt (Unexpected (base+cursor) c)
        where c = byte cursor
    enumeration !start !pieces !begin !cursor !acc
        | end == size && not eof = suspend (Enumeration start) pieces begin end acc
        | end == size = emit start pieces begin end acc
        | byte end == 46 = emit start pieces begin (end+1) acc
        | otherwise = emit start pieces begin end acc
        where end = advance (\c -> letter c || digit c) cursor
    comment !start !cursor !acc
        | cursor == size || cursor+1 == size =
            if eof then failAt (Unterminated start)
            else suspend (Comment start) [] cursor cursor acc
        | byte cursor == 42 && byte (cursor+1) == 47 =
            between (cursor+2) acc
        | otherwise = comment start (cursor+1) acc
    quoted !start !delimiter !pieces !begin !cursor !acc
        | cursor == size =
            if eof then failAt (Unterminated start)
            else suspend (Quoted start delimiter) pieces begin cursor acc
        | delimiter == 39 && byte cursor == 92 =
            if size-cursor < 4 && not eof then suspend (Quoted start delimiter) pieces begin cursor acc
            else quoted start delimiter pieces begin (cursor + escapeWidth cursor) acc
        | byte cursor == delimiter =
            if delimiter == 39 && cursor+1 == size && not eof
              then suspend (Quoted start delimiter) pieces begin cursor acc
            else if delimiter == 39 && cursor+1 < size && byte (cursor+1) == 39
              then quoted start delimiter pieces begin (cursor+2) acc
              else emit start pieces begin (cursor+1) acc
        | otherwise = quoted start delimiter pieces begin (cursor+1) acc
    scanRun suspended predicate !start !pieces !begin !cursor !acc =
      let end = advance predicate cursor
      in if end == size && not eof
         then suspend (suspended start) pieces begin end acc
         else emit start pieces begin end acc
#ifdef SPECIALIZE_BYTE_SCANS
#endif
    -- Scan a run in a tight pure loop; carry the monadic consumer and token
    -- assembly state only at token/chunk boundaries, never at every byte.
#ifdef UNBOX_BYTE_CURSOR
    advance predicate (I# start#) = case size of
      I# limit# ->
        let go cursor#
              | isTrue# (cursor# >=# limit#) = cursor#
              | otherwise =
                  let !currentByte = byte (I# cursor#)
                  in if predicate currentByte then go (cursor# +# 1#) else cursor#
        in I# (go start#)
#else
    advance predicate = go
      where
        go !cursor
          | cursor >= size = cursor
          | otherwise =
              -- The predicate may remain an indirect call after specialization.
              -- Force the byte here so that call cannot allocate a lookup thunk
              -- for each character. Keep the bounds guard before the lookup.
              let !currentByte = byte cursor
              in if predicate currentByte then go (cursor+1) else cursor
#endif
#ifdef SPECIALIZE_BYTE_SCANS
#endif
    escapeWidth cursor
      | cursor+1 < size && byte (cursor+1) == 92 = 2
      | cursor+3 < size && byte (cursor+1) == 83 && byte (cursor+2) == 92 = 4
      | cursor+3 < size && byte (cursor+3) == 92
        && ((byte (cursor+1) == 80 && byte (cursor+2) >= 65 && byte (cursor+2) <= 73)
            || (byte (cursor+1) == 88 && byte (cursor+2) `elem` [48,50,52])) = 4
      | cursor+2 < size && byte (cursor+2) == 92 && byte (cursor+1) `elem` [78,70,88] = 3
      | otherwise = 1


captures :: Mode -> Bool
captures Between = False
captures (Comment _) = False
captures _ = True

letter, digit, word, number :: Word8 -> Bool
letter c = c >= 65 && c <= 90 || c >= 97 && c <= 122 || c == 95
digit c = c >= 48 && c <= 57
word c = letter c || digit c || c == 45
number c = digit c || c `elem` [46,69,43,45]
