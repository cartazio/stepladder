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

-- An existing key short-circuits alterF without rebuilding the search path.
-- A new key rebuilds that path once, with no second lookup for insertion.
data Insertion a = Existing !Int64 | Exhausted | Inserted a
  deriving Functor

intern :: Ord key => key -> Pool key -> Either CapacityError (Int64, Pool key)
intern key pool@(Pool capacity next identifiers entries) =
  case Map.alterF choose key identifiers of
    Existing identifier -> Right (identifier, pool)
    Exhausted -> Left TableCapacityExceeded
    Inserted updated -> Right (next, Pool capacity (next + 1) updated (key:entries))
  where
    choose (Just identifier) = Existing identifier
    choose Nothing
      | next >= capacity = Exhausted
      | otherwise = Inserted (Just next)
{-# INLINE intern #-}

poolEntries :: Pool key -> [key]
poolEntries (Pool _ _ _ entries) = reverse entries
