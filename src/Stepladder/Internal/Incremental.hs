{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Incremental lexical boundaries for Part 21. Like Scanner, this deliberately
-- leaves token validity to the grammar. Offsets count logical bytes (physical
-- controls removed). Tokens wholly within a chunk are slices: consumers that
-- retain their spelling should copy or intern it. A direct semantic consumer
-- can decode the slice immediately. Unfinished tokens alone span feed calls.
module Stepladder.Internal.Incremental
  ( Lexer, initial, Token, tokenOffset, tokenBytes, feedM, finishM ) where

import qualified Data.ByteString as B
import Data.Word (Word8)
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
feedM consume accumulator lexer bytes
  | B.null bytes = pure (Right (lexer, accumulator))
  | otherwise = drive False consume accumulator lexer (logical bytes)
{-# INLINE feedM #-}

-- EOF is an operation, never an interpretation of an empty feed.
finishM :: Monad m
        => (a -> Token -> m a) -> a -> Lexer -> m (Either ScanError a)
finishM consume accumulator lexer =
  fmap (fmap snd) (drive True consume accumulator lexer B.empty)
{-# INLINE finishM #-}

logical :: B.ByteString -> B.ByteString
logical bytes
  | B.any control bytes = B.filter (not . control) bytes
  | otherwise = bytes
  where control byte = byte < 32 || byte == 127

drive :: Monad m
      => Bool -> (a -> Token -> m a) -> a -> Lexer -> B.ByteString
      -> m (Either ScanError (Lexer, a))
drive eof consume accumulator (Lexer mode base fragments pending) chunk =
  loop mode fragments 0 0 accumulator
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
    emit start pieces begin end acc = do
      let bytes = case pieces of
            [] -> slice begin end
            _ -> B.concat (reverse (slice begin end : pieces))
      updated <- consume acc (Token start bytes)
      loop Between [] end end updated
    failAt err = pure (Left err)
    loop !current !pieces !begin !cursor !acc = case current of
      Between
        | cursor == size -> suspend Between [] cursor cursor acc
        | c == 32 -> loop Between [] (cursor+1) (cursor+1) acc
        | c == 47 ->
            if cursor+1 == size && not eof then suspend Between [] cursor cursor acc
            else if cursor+1 < size && byte (cursor+1) == 42
              then loop (Comment (base+cursor)) [] (cursor+2) (cursor+2) acc
              else failAt (Unexpected (base+cursor) c)
        | c == 92 ->
            if size-cursor < 3 && not eof then suspend Between [] cursor cursor acc
            else if cursor+2 < size && byte (cursor+1) `elem` [78,70] && byte (cursor+2) == 92
              then loop Between [] (cursor+3) (cursor+3) acc
              else failAt (Unexpected (base+cursor) c)
        | c == 39 || c == 34 -> loop (Quoted (base+cursor) c) [] cursor (cursor+1) acc
        | letter c || c `elem` [33,35,64] -> loop (WordRun (base+cursor)) [] cursor (cursor+1) acc
        | digit c || c == 43 || c == 45 -> loop (NumberRun (base+cursor)) [] cursor (cursor+1) acc
        | c == 46 -> loop (Enumeration (base+cursor)) [] cursor (cursor+1) acc
        | c `elem` [40,41,44,59,61,36,42,60,62] -> emit (base+cursor) [] cursor (cursor+1) acc
        | otherwise -> failAt (Unexpected (base+cursor) c)
        where c = byte cursor
      WordRun start -> run word start
      NumberRun start -> run number start
      Enumeration start
        | end == size -> atEnd start end
        | byte end == 46 -> emit start pieces begin (end+1) acc
        | otherwise -> emit start pieces begin end acc
        where end = advance (\c -> letter c || digit c) cursor
      Comment start
        | cursor == size || cursor+1 == size ->
            if eof then failAt (Unterminated start)
            else suspend current [] cursor cursor acc
        | byte cursor == 42 && byte (cursor+1) == 47 ->
            loop Between [] (cursor+2) (cursor+2) acc
        | otherwise -> loop current [] (cursor+1) (cursor+1) acc
      Quoted start delimiter
        | cursor == size ->
            if eof then failAt (Unterminated start)
            else suspend current pieces begin cursor acc
        | delimiter == 39 && byte cursor == 92 ->
            if size-cursor < 4 && not eof then suspend current pieces begin cursor acc
            else loop current pieces begin (cursor + escapeWidth cursor) acc
        | byte cursor == delimiter ->
            if delimiter == 39 && cursor+1 == size && not eof
              then suspend current pieces begin cursor acc
            else if delimiter == 39 && cursor+1 < size && byte (cursor+1) == 39
              then loop current pieces begin (cursor+2) acc
              else emit start pieces begin (cursor+1) acc
        | otherwise -> loop current pieces begin (cursor+1) acc
      where
        atEnd start end
          | eof = emit start pieces begin end acc
          | otherwise = suspend current pieces begin end acc
        run predicate start =
          let end = advance predicate cursor
          in if end == size then atEnd start end
             else emit start pieces begin end acc
    -- Scan a run in a tight pure loop; carry the monadic consumer and token
    -- assembly state only at token/chunk boundaries, never at every byte.
    advance predicate = go
      where
        go !cursor
          | cursor < size && predicate (byte cursor) = go (cursor+1)
          | otherwise = cursor
    escapeWidth cursor
      | cursor+1 < size && byte (cursor+1) == 92 = 2
      | cursor+3 < size && byte (cursor+1) == 83 && byte (cursor+2) == 92 = 4
      | cursor+3 < size && byte (cursor+3) == 92
        && ((byte (cursor+1) == 80 && byte (cursor+2) >= 65 && byte (cursor+2) <= 73)
            || (byte (cursor+1) == 88 && byte (cursor+2) `elem` [48,50,52])) = 4
      | cursor+2 < size && byte (cursor+2) == 92 && byte (cursor+1) `elem` [78,70,88] = 3
      | otherwise = 1

{-# INLINE drive #-}

captures :: Mode -> Bool
captures Between = False
captures (Comment _) = False
captures _ = True

letter, digit, word, number :: Word8 -> Bool
letter c = c >= 65 && c <= 90 || c >= 97 && c <= 122 || c == 95
digit c = c >= 48 && c <= 57
word c = letter c || digit c || c == 45
number c = digit c || c `elem` [46,69,43,45]
