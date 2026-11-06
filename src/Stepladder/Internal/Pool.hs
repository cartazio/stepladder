-- Author: Carter Schonwald
-- Persistent canonicalisation with dense Int64 handles. Capacity is a count,
-- not the last valid handle; a full pool may still reuse existing entries.
module Stepladder.Internal.Pool
  ( Pool, CapacityError (..), emptyPool, emptyPoolWithCapacity, intern, poolEntries ) where

import Data.Int (Int64)
import qualified Data.Map.Strict as Map

data Pool key = Pool !Int64 !Int64 !(Map.Map key Int64) [key]
data CapacityError = TableCapacityExceeded deriving (Eq, Show)

emptyPool :: Pool key
emptyPool = emptyPoolWithCapacity maxBound

-- | A nonpositive capacity permits no new entries. This private constructor
-- also lets tests exercise exhaustion without allocating a huge table.
emptyPoolWithCapacity :: Int64 -> Pool key
emptyPoolWithCapacity capacity = Pool capacity 0 Map.empty []

intern :: Ord key => key -> Pool key -> Either CapacityError (Int64, Pool key)
intern key pool@(Pool capacity next identifiers entries) = case Map.lookup key identifiers of
  Just identifier -> Right (identifier, pool)
  Nothing
    | next >= capacity -> Left TableCapacityExceeded
    | otherwise -> Right (next, Pool capacity (next + 1) (Map.insert key next identifiers) (key:entries))

poolEntries :: Pool key -> [key]
poolEntries (Pool _ _ _ entries) = reverse entries
