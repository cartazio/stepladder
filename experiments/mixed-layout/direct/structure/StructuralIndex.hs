{-# LANGUAGE BangPatterns, CPP, DataKinds, MagicHash, StandaloneKindSignatures #-}
{-# LANGUAGE UnboxedTuples, UnboxedSums, UnliftedDatatypes, UnliftedNewtypes #-}
module StructuralIndex
  ( Index(..), Groups(..), Separators(..), Offset(..), ScanError(..)
  , scan, fingerprint, rows, Keyed(..), Entry(..), toKeyed, keyedFingerprint
  , quoted, comment
  ) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Unsafe as B
import qualified Data.IntMap.Strict as Map
import Data.Word (Word8)
import GHC.Exts (Int(I#), Int#, RuntimeRep(IntRep), TYPE, UnliftedType)

type Offset :: TYPE 'IntRep
newtype Offset = Offset { offset# :: Int# }

type Separators :: UnliftedType
data Separators
  = NoSeparators
  | Separator { separatorPosition :: Offset, olderSeparators :: Separators }

type Groups :: UnliftedType
data Groups
  = NoGroups
  | Group
      { groupOpening :: Offset, groupClosing :: Offset
      , groupSeparators :: Separators, olderGroups :: Groups }

type Frames :: UnliftedType
data Frames
  = Root
  | Frame
      { frameOpening :: Offset, frameSeparators :: Separators, parentFrame :: Frames }

data Index = Index
  { groupCount :: !Int, separatorCount :: !Int, maximumDepth :: !Int
  , positionChecksum :: !Int, groups :: Groups }

data ScanError = ScanError { errorOffset :: !Int, errorReason :: !String }
  deriving (Eq, Show)

-- This is a structural pass, not a scalar/schema validator. Positions refer to
-- the original bytes. Quoted strings, binary literals and comments hide their
-- punctuation. Physical controls are ignored without making a normalized copy.
-- Empty parentheses and a single field both have no commas; leaf recognition
-- distinguishes them from the bounded source interval when constructing a tree.
scan :: B.ByteString -> Either ScanError Index
#ifdef STRUCTURE_COUNT
scan bytes = go 0 0 0 0 0 0
#else
scan bytes = go 0 0 0 0 0 0 Root NoGroups
#endif
  where
    !size = B.length bytes
    byte = B.unsafeIndex bytes
    next !p | p < size && physical (byte p) = next (p + 1)
            | otherwise = p
#ifdef STRUCTURE_COUNT
    go !p !depth !opens !commas !peak !checksum
#else
    go !p !depth !opens !commas !peak !checksum stack output
#endif
      | p == size =
          if depth == 0 then Right Index
            { groupCount = opens, separatorCount = commas, maximumDepth = peak
            , positionChecksum = checksum
#ifdef STRUCTURE_COUNT
            , groups = NoGroups }
#else
            , groups = output }
#endif
          else Left (ScanError p "unclosed parenthesis")
      | c == 39 || c == 34 = case quoted bytes size c p (p + 1) of
          (# err | #) -> Left err
#ifdef STRUCTURE_COUNT
          (# | following #) -> go (I# following) depth opens commas peak checksum
#else
          (# | following #) -> go (I# following) depth opens commas peak checksum stack output
#endif
      | c == 47 && q < size && byte q == 42 = case comment bytes size p (q + 1) of
          (# err | #) -> Left err
#ifdef STRUCTURE_COUNT
          (# | following #) -> go (I# following) depth opens commas peak checksum
#else
          (# | following #) -> go (I# following) depth opens commas peak checksum stack output
#endif
      | c == 40 =
          let !d = depth + 1
#ifdef STRUCTURE_COUNT
          in go (p + 1) d (opens + 1) commas (max peak d) (checksum + p)
#else
          in case p of
               I# p# -> go (p + 1) d (opens + 1) commas (max peak d) (checksum + p)
                 (Frame { frameOpening = Offset p#, frameSeparators = NoSeparators, parentFrame = stack }) output
#endif
      | c == 41 =
#ifdef STRUCTURE_COUNT
          if depth == 0 then Left (ScanError p "unmatched closing parenthesis")
          else go (p + 1) (depth - 1) opens commas peak (checksum + 3*p)
#else
          case stack of
            Root -> Left (ScanError p "unmatched closing parenthesis")
            Frame opening seps parent -> case p of
              I# p# -> go (p + 1) (depth - 1) opens commas peak (checksum + 3*p) parent
                  (Group { groupOpening = opening, groupClosing = Offset p#
                         , groupSeparators = seps, olderGroups = output })
#endif
      | c == 44 =
#ifdef STRUCTURE_COUNT
          if depth == 0 then Left (ScanError p "separator outside a group")
          else go (p + 1) depth opens (commas + 1) peak (checksum + 7*p)
#else
          case stack of
            Root -> Left (ScanError p "separator outside a group")
            Frame opening seps parent -> case p of
              I# p# -> go (p + 1) depth opens (commas + 1) peak (checksum + 7*p)
                  (Frame { frameOpening = opening
                         , frameSeparators = Separator { separatorPosition = Offset p#, olderSeparators = seps }
                         , parentFrame = parent }) output
#endif
#ifdef STRUCTURE_COUNT
      | otherwise = go (p + 1) depth opens commas peak checksum
#else
      | otherwise = go (p + 1) depth opens commas peak checksum stack output
#endif
      where c = byte p; q = next (p + 1)

physical :: Word8 -> Bool
physical c = c < 32 || c == 127

comment :: B.ByteString -> Int -> Int -> Int -> (# ScanError | Int# #)
comment bytes !size !begin = loop
  where
    byte = B.unsafeIndex bytes
    next !p | p < size && physical (byte p) = next (p + 1)
            | otherwise = p
    loop !position
      | p == size = (# ScanError begin "unterminated comment" | #)
      | byte p == 42 && q < size && byte q == 47 = case q + 1 of I# n -> (# | n #)
      | otherwise = loop (p + 1)
      where !p = next position; q = next (p + 1)

quoted :: B.ByteString -> Int -> Word8 -> Int -> Int -> (# ScanError | Int# #)
quoted bytes !size !delimiter !begin = loop
  where
    byte = B.unsafeIndex bytes
    next !p | p < size && physical (byte p) = next (p + 1)
            | otherwise = p
    loop !position
      | p >= size = (# ScanError begin "unterminated quoted literal" | #)
      | delimiter == 39 && byte p == 92 = loop (skipLogical (escapeWidth p) p)
      | byte p == delimiter =
          if delimiter == 39 && q < size && byte q == 39
          then loop (q + 1)
          else case p + 1 of I# n -> (# | n #)
      | otherwise = loop (p + 1)
      where !p = next position; q = next (p + 1)
    skipLogical :: Int -> Int -> Int
    skipLogical !count !position
      | count == 0 = position
      | p == size = size
      | otherwise = skipLogical (count - 1) (p + 1)
      where !p = next position
    -- In particular, \S\' consumes its quote as a code-page payload, not a
    -- string terminator. The literal decoder will validate escape semantics.
    escapeWidth :: Int -> Int
    escapeWidth p
      | q < size && byte q == 92 = 2
      | s < size && byte q == 83 && byte r == 92 = 4
      | s < size && byte s == 92 &&
          ((byte q == 80 && byte r >= 65 && byte r <= 73) ||
           (byte q == 88 && (byte r == 48 || byte r == 50 || byte r == 52))) = 4
      | r < size && byte r == 92 && (byte q == 78 || byte q == 70 || byte q == 88) = 3
      | otherwise = 1
      where q = next (p + 1); r = next (q + 1); s = next (r + 1)

-- Observation is deliberately separate from construction. The timed driver
-- observes it after the phase and accounting GC, retaining the complete index.
fingerprint :: Index -> Int
#ifdef STRUCTURE_COUNT
fingerprint = positionChecksum
#else
fingerprint result = walk 0 (groups result)
  where
    walk !acc NoGroups = acc
    walk !acc (Group opening closing seps rest) =
      walk (separatorsChecksum (acc + I# (offset# opening) + 3 * I# (offset# closing)) seps) rest
#endif

separatorsChecksum :: Int -> Separators -> Int
separatorsChecksum !acc NoSeparators = acc
separatorsChecksum !acc (Separator p rest) = separatorsChecksum (acc + 7 * I# (offset# p)) rest

-- Debug/test observation; never used by the timed construction pass.
rows :: Index -> [(Int, Int, [Int])]
rows result = walk (groups result)
  where
    walk NoGroups = []
    walk (Group opening closing seps rest) =
      (I# (offset# opening), I# (offset# closing), offsets seps) : walk rest
    offsets NoSeparators = []
    offsets (Separator p rest) = I# (offset# p) : offsets rest

data Entry = Entry { entryClosing :: Offset, entrySeparators :: Separators }
data Keyed = Keyed
  { keyedGroups :: !Int, keyedSeparators :: !Int, keyedDepth :: !Int
  , keyedChecksum :: !Int, entries :: !(Map.IntMap Entry) }

toKeyed :: Index -> Keyed
toKeyed result = Keyed (groupCount result) (separatorCount result)
  (maximumDepth result) (positionChecksum result) (walk Map.empty (groups result))
  where
    walk !table NoGroups = table
    walk !table (Group opening closing seps rest) =
      walk (Map.insert (I# (offset# opening)) (Entry closing seps) table) rest

keyedFingerprint :: Keyed -> Int
keyedFingerprint result = Map.foldlWithKey' add 0 (entries result)
  where add !acc opening (Entry closing seps) =
          separatorsChecksum (acc + opening + 3 * I# (offset# closing)) seps
