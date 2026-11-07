{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Append-only occurrence storage. Persistent random-access-list roots support builder
-- snapshots; equal values are never looked up or merged.
module Stepladder.Internal.Table (Table, CapacityError(..), empty, appendWith, freeze) where

import Control.Monad.ST (runST)
import Data.Int (Int64)
import qualified Data.RAList as RAL
import Data.Primitive.SmallArray

data Table a = Table !Int64 !(RAL.RAList a)

data CapacityError = TableCapacityExceeded deriving (Eq, Show)

empty :: Table a
empty = Table 0 RAL.Nil

appendWith :: a -> Table a -> r -> (Int64 -> Table a -> r) -> r
appendWith !value (Table next entries) exhausted success
  | next == maxBound = exhausted
  | otherwise = success next (Table (next + 1) (RAL.cons value entries))
{-# INLINE appendWith #-}

freeze :: Table a -> SmallArray a
freeze (Table count entries) = runST $ do
  array <- newSmallArray (fromIntegral count) (error "Table.freeze: uninitialized slot")
  -- RAL stores newest first; assigned keys are oldest first.
  _ <- RAL.foldlM' (\ !index value -> writeSmallArray array index value >> pure (index - 1))
    (fromIntegral count - 1) entries
  unsafeFreezeSmallArray array
