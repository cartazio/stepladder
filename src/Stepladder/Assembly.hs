{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Unfinished design draft: not exposed by the library. Endpoint semantics and
-- independent assembly conformance tests still require review.
-- | Explicit assembly usage, without expanding reused subassemblies into trees.
-- Endpoints are source references: resolving product occurrences, external
-- references, shapes and placements is a separate semantic operation.
module Stepladder.Assembly
  ( AssemblyUsage(..), AssemblyGraph, AssemblyError(..), fromUsages
  , usageCount, foldUsages, foldChildren, foldUses, assemblyRoots
  ) where

import Control.Monad (forM_)
import Control.Monad.ST (runST)
import Data.Foldable (foldlM)
import Data.Int (Int64)
import qualified Data.Map.Strict as M
import qualified Data.Vector as V
import qualified Data.Vector.Mutable as MV
import qualified Data.Vector.Unboxed as U
import qualified Data.Vector.Unboxed.Mutable as MU
import Stepladder.Types (EntityId)

-- | A usage relationship has its own identity. Two links between the same
-- endpoints remain two usages. A link within a reused subassembly can be
-- instantiated along several paths; it is not a globally located occurrence.
data AssemblyUsage = AssemblyUsage
  { usageIdentity :: !EntityId
  , assemblyEndpoint :: !EntityId
  , componentEndpoint :: !EntityId
  } deriving (Eq, Show)

data AssemblyError = DuplicateUsage !EntityId deriving (Eq, Show)

-- Source IDs live once in a binding table. Internal edge rows are three packed
-- Int64 handles. Each direction has a CSR index: offsets and edge indices.
data Adjacency = Adjacency !(U.Vector Int64) !(U.Vector Int64)
data AssemblyGraph = AssemblyGraph
  !(V.Vector EntityId) !(M.Map EntityId Int)
  !(U.Vector (Int64, Int64, Int64)) !Adjacency !Adjacency

fromUsages :: Foldable f => f AssemblyUsage -> Either AssemblyError AssemblyGraph
fromUsages usages = do
  unique <- foldlM insert M.empty usages
  let bindings = M.foldl' bind M.empty unique
      sources = V.create $ do
        target <- MV.new (M.size bindings)
        M.foldrWithKey (\source slot rest -> MV.write target slot source >> rest) (pure ()) bindings
        pure target
      slot source = fromIntegral (bindings M.! source)
      rows = U.fromList
        [(slot identity, slot parent, slot child) | AssemblyUsage identity parent child <- M.elems unique]
  pure (AssemblyGraph sources bindings rows
    (adjacency (M.size bindings) (\(_, parent, _) -> parent) rows)
    (adjacency (M.size bindings) (\(_, _, child) -> child) rows))
  where
    insert entries usage
      | M.member (usageIdentity usage) entries = Left (DuplicateUsage (usageIdentity usage))
      | otherwise = Right (M.insert (usageIdentity usage) usage entries)
    bind entries (AssemblyUsage identity parent child) =
      intern child (intern parent (intern identity entries))
    intern source entries = case M.lookup source entries of
      Just _ -> entries
      Nothing -> M.insert source (M.size entries) entries

-- Stable counting distribution, O(number of sources + number of usages).
-- No per-node lists and no quadratic concatenation for high-degree assemblies.
adjacency :: Int -> ((Int64, Int64, Int64) -> Int64)
          -> U.Vector (Int64, Int64, Int64) -> Adjacency
adjacency size endpoint rows = runST $ do
  counts <- MU.replicate size (0 :: Int64)
  U.forM_ rows $ \row -> MU.modify counts (+1) (fromIntegral (endpoint row))
  offsets <- MU.new (size+1)
  MU.write offsets 0 0
  let prefix !index !total
        | index == size = pure ()
        | otherwise = do
            count <- MU.read counts index
            let next = total+count
            MU.write offsets (index+1) next
            MU.write counts index total
            prefix (index+1) next
  prefix 0 0
  indices <- MU.new (U.length rows)
  U.imapM_ (\index row -> do
    let source = fromIntegral (endpoint row)
    position <- MU.read counts source
    MU.write indices (fromIntegral position) (fromIntegral index)
    MU.write counts source (position+1)) rows
  Adjacency <$> U.unsafeFreeze offsets <*> U.unsafeFreeze indices

usageCount :: AssemblyGraph -> Int
usageCount (AssemblyGraph _ _ rows _ _) = U.length rows

foldUsages :: (a -> AssemblyUsage -> a) -> a -> AssemblyGraph -> a
foldUsages visit initial (AssemblyGraph sources _ rows _ _) =
  U.foldl' (\acc row -> visit acc (decode sources row)) initial rows

-- | Immediate usage links from an endpoint. Does not recursively expand children.
foldChildren :: (a -> AssemblyUsage -> a) -> a -> AssemblyGraph -> EntityId -> a
foldChildren visit initial graph@(AssemblyGraph _ _ _ children _) =
  foldAdjacent visit initial graph children

-- | Incoming usage links: explicit reuse of this endpoint, not inferred equality.
foldUses :: (a -> AssemblyUsage -> a) -> a -> AssemblyGraph -> EntityId -> a
foldUses visit initial graph@(AssemblyGraph _ _ _ _ parents) =
  foldAdjacent visit initial graph parents

foldAdjacent :: (a -> AssemblyUsage -> a) -> a -> AssemblyGraph -> Adjacency -> EntityId -> a
foldAdjacent visit initial (AssemblyGraph sources bindings rows _ _) (Adjacency offsets indices) source =
  case M.lookup source bindings of
    Nothing -> initial
    Just slot ->
      let start = fromIntegral (offsets U.! slot)
          end = fromIntegral (offsets U.! (slot+1))
      in U.foldl' (\acc index -> visit acc (decode sources (rows U.! fromIntegral index)))
           initial (U.slice start (end-start) indices)

-- | Endpoints with outgoing usages and no incoming usage. A cyclic component
-- can have no root; this query is not an acyclicity check or full-file validation.
assemblyRoots :: AssemblyGraph -> V.Vector EntityId
assemblyRoots (AssemblyGraph sources _ _ (Adjacency outgoing _) (Adjacency incoming _)) =
  V.ifilter (\index _ -> outgoing U.! index /= outgoing U.! (index+1)
                      && incoming U.! index == incoming U.! (index+1)) sources

decode :: V.Vector EntityId -> (Int64, Int64, Int64) -> AssemblyUsage
decode sources (identity, parent, child) = AssemblyUsage
  (sources V.! fromIntegral identity) (sources V.! fromIntegral parent) (sources V.! fromIntegral child)
