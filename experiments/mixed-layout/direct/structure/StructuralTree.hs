{-# LANGUAGE BangPatterns, DataKinds, MagicHash, StandaloneKindSignatures #-}
{-# LANGUAGE UnboxedTuples, UnboxedSums, UnliftedDatatypes, UnliftedNewtypes #-}
module StructuralTree
  ( Offset(..), Count(..), Positions(..), Groups(..), Tree(..), ScanError(..)
  , scan, fingerprint, fieldBounds
  ) where

import Control.Monad.STE (STE, handleSTE, throwSTE)
import Control.Monad.Trans.State.Strict (StateT(..), execStateT)
import qualified Data.ByteString as B
import qualified Data.ByteString.Unsafe as B
import Data.Word (Word8)
import GHC.Exts (Int(I#), Int#, RuntimeRep(IntRep), TYPE, UnliftedType)
import StructuralIndex (ScanError(..), quoted, comment)

type Offset :: TYPE 'IntRep
newtype Offset = Offset { offset# :: Int# }

type Count :: TYPE 'IntRep
newtype Count = Count { count# :: Int# }

type Positions :: UnliftedType
data Positions
  = NoPositions
  | Position { at :: Offset, previousPosition :: Positions }

-- Both sibling and comma spines are in reverse encounter order. Nesting is
-- direct: children belongs to this group, never a separate lookup table.
type Groups :: UnliftedType
data Groups
  = NoGroups
  | Group
      { opening :: Offset, closing :: Offset, fieldCount :: Count
      , commas :: Positions, children :: Groups, previousSibling :: Groups }

type Parents :: UnliftedType
data Parents
  = AtFile
  | InsideGroup
      { groupStart :: Offset
      , parentCommas :: Positions, parentCommaCount :: Count
      , parentChildren :: Groups
      , parent :: Parents }

data ScanState = ScanState
  { source :: !B.ByteString, cursor :: Offset
  , currentCommas :: Positions, currentCommaCount :: Count
  , currentChildren :: Groups, currentHasContent :: !Bool
  , parents :: Parents
  , depth :: Count, peakDepth :: Count
  , totalGroups :: Count, totalSeparators :: Count, checksum :: !Int
  }

data Tree = Tree
  { rootGroups :: Groups
  , groupCount :: !Int, separatorCount :: !Int, maximumDepth :: !Int
  , positionChecksum :: !Int }

scan :: B.ByteString -> Either ScanError Tree
scan bytes = handleSTE id $ do
  final <- execStateT walk ScanState
    { source = bytes, cursor = Offset 0#
    , currentCommas = NoPositions, currentCommaCount = Count 0#
    , currentChildren = NoGroups, currentHasContent = False, parents = AtFile
    , depth = Count 0#, peakDepth = Count 0#, totalGroups = Count 0#
    , totalSeparators = Count 0#, checksum = 0 }
  pure Tree { rootGroups = currentChildren final
            , groupCount = I# (count# (totalGroups final))
            , separatorCount = I# (count# (totalSeparators final))
            , maximumDepth = I# (count# (peakDepth final))
            , positionChecksum = checksum final }

-- The public machine state remains the named strict record in StateT. Unpack
-- it once at the boundary: the known worker carries these same fields directly
-- and reconstructs ScanState only on successful exit, never per transition.
walk :: StateT ScanState (STE ScanError s) ()
walk = StateT $ \ScanState
  { source = bytes, cursor = initialCursor
  , currentCommas = initialCommas, currentCommaCount = initialCommaCount
  , currentChildren = initialChildren, currentHasContent = initialHasContent
  , parents = initialParents, depth = initialDepth, peakDepth = initialPeakDepth
  , totalGroups = initialTotalGroups, totalSeparators = initialTotalSeparators
  , checksum = initialChecksum } ->
  let !size = B.length bytes
      byte = B.unsafeIndex bytes
      next !i | i < size && physical (byte i) = next (i + 1)
              | otherwise = i
      go :: Offset -> Positions -> Count -> Groups -> Bool -> Parents
         -> Count -> Count -> Count -> Count -> Int -> STE ScanError s ((), ScanState)
      go position separators commaCount nestedGroups !hasContent parentStack
         nesting peak groupsTotal separatorsTotal !positionSum =
        let !p = I# (offset# position)
            advance !following !seen = case following of
              I# p# -> go (Offset p#) separators commaCount nestedGroups seen parentStack
                nesting peak groupsTotal separatorsTotal positionSum
        in if p == size then case parentStack of
             AtFile ->
               let !final = ScanState
                     { source = bytes, cursor = position
                     , currentCommas = separators, currentCommaCount = commaCount
                     , currentChildren = nestedGroups, currentHasContent = hasContent
                     , parents = parentStack, depth = nesting, peakDepth = peak
                     , totalGroups = groupsTotal, totalSeparators = separatorsTotal
                     , checksum = positionSum }
               in pure ((), final)
             InsideGroup {} -> throwSTE (ScanError p "unclosed parenthesis")
           else case byte p of
             39 -> case quoted bytes size 39 p (p + 1) of
               (# err | #) -> throwSTE err
               (# | following #) -> advance (I# following) True
             34 -> case quoted bytes size 34 p (p + 1) of
               (# err | #) -> throwSTE err
               (# | following #) -> advance (I# following) True
             47 | let q = next (p + 1), q < size && byte q == 42 ->
               case comment bytes size p (next (p + 1) + 1) of
                 (# err | #) -> throwSTE err
                 (# | following #) -> advance (I# following) hasContent
             92 | let q = next (p + 1), q < size && (byte q == 78 || byte q == 70)
                , let r = next (q + 1), r < size && byte r == 92 ->
                  advance (r + 1) hasContent
             40 -> case (p + 1, I# (count# nesting) + 1, I# (count# groupsTotal) + 1) of
               (I# following, I# deeper, I# total) -> case max (I# deeper) (I# (count# peak)) of
                 I# maximumNesting -> go (Offset following) NoPositions (Count 0#) NoGroups False
                   (InsideGroup
                     { groupStart = position, parentCommas = separators
                     , parentCommaCount = commaCount, parentChildren = nestedGroups
                     , parent = parentStack })
                   (Count deeper) (Count maximumNesting) (Count total) separatorsTotal (positionSum + p)
             41 -> case parentStack of
               AtFile -> throwSTE (ScanError p "unmatched closing parenthesis")
               InsideGroup start savedCommas savedCount savedChildren outer ->
                 case (p + 1, I# (count# nesting) - 1,
                       if hasContent then I# (count# commaCount) + 1 else 0) of
                   (I# following, I# shallower, I# fields) -> go (Offset following) savedCommas savedCount
                     (Group
                       { opening = start, closing = position, fieldCount = Count fields
                       , commas = separators, children = nestedGroups, previousSibling = savedChildren })
                     True outer (Count shallower) peak groupsTotal separatorsTotal (positionSum + 3*p)
             44 -> case parentStack of
               AtFile -> throwSTE (ScanError p "separator outside a group")
               InsideGroup {} -> case (p + 1, I# (count# commaCount) + 1,
                                       I# (count# separatorsTotal) + 1) of
                 (I# following, I# current, I# total) -> go (Offset following)
                   (Position { at = position, previousPosition = separators }) (Count current)
                   nestedGroups True parentStack nesting peak groupsTotal (Count total) (positionSum + 7*p)
             _ -> case plainEnd bytes size (p + 1) (hasContent || content (byte p)) of
               (# following, seen #) -> advance (I# following) seen
  in go initialCursor initialCommas initialCommaCount initialChildren initialHasContent initialParents
       initialDepth initialPeakDepth initialTotalGroups initialTotalSeparators initialChecksum

physical :: Word8 -> Bool
physical c = c < 32 || c == 127

content :: Word8 -> Bool
content c = c > 32 && c /= 127

-- Stop before anything that can change the structural or lexical state.
plainEnd :: B.ByteString -> Int -> Int -> Bool -> (# Int#, Bool #)
plainEnd bytes !size = go
  where
    go !p !seen
      | p == size = case p of I# n -> (# n, seen #)
      | c == 40 || c == 41 || c == 44 || c == 39 || c == 34 || c == 47 || c == 92 =
          case p of I# n -> (# n, seen #)
      | otherwise = go (p + 1) (seen || content c)
      where c = B.unsafeIndex bytes p

fingerprint :: Tree -> Int
fingerprint tree = groupsChecksum 0 (rootGroups tree)
  where
    groupsChecksum !acc NoGroups = acc
    groupsChecksum !acc (Group open close _ separators nested rest) =
      groupsChecksum (groupsChecksum
        (positionsChecksum (acc + I# (offset# open) + 3 * I# (offset# close)) separators) nested) rest
    positionsChecksum !acc NoPositions = acc
    positionsChecksum !acc (Position position rest) =
      positionsChecksum (acc + 7 * I# (offset# position)) rest

-- A generated fixed-arity record can select an argument without a map. The
-- array builder will traverse/materialize boundaries once, not call this in
-- a quadratic variable-length loop. End coordinates are exclusive.
fieldBounds :: Int -> Groups -> (# Int#, Int# #)
fieldBounds wanted (Group open close fields separators _ _)
  | wanted < 0 || wanted >= I# (count# fields) = error "fieldBounds: field outside group"
  | otherwise = seek (I# (count# fields) - 1) (I# (offset# close)) separators
  where
    seek !_ !end NoPositions = case I# (offset# open) + 1 of
      I# begin -> case end of I# stop -> (# begin, stop #)
    seek !index !end (Position position rest)
      | index == wanted = case I# (offset# position) + 1 of
          I# begin -> case end of I# stop -> (# begin, stop #)
      | otherwise = seek (index - 1) (I# (offset# position)) rest
fieldBounds _ NoGroups = error "fieldBounds: no group"
