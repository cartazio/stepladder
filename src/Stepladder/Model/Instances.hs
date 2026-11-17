{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Source identities are unique or explicitly conflicted; insertion never drops
-- a definition. Only conflicted identities need an occurrence sequence.
module Stepladder.Model.Instances
  ( Instances, empty, insert, unique, conflicts, recordCount, foldRecords
  , Builder, builder, append, finish
  ) where

import Data.Int (Int64)
import qualified Data.Map.Strict as Map
import qualified Data.Sequence as Seq
import Data.Sequence (Seq, (|>), (<|), (><))
import qualified Data.Foldable as F

data Instances a = Instances
  { recordCount :: !Int
  , unique :: !(Map.Map Int64 a)
  , conflicts :: !(Map.Map Int64 (Seq a))
  }

empty :: Instances a
empty = Instances 0 Map.empty Map.empty

insert :: Instances a -> Int64 -> a -> Instances a
insert (Instances count singles collisions) !identity !value =
  case Map.lookup identity collisions of
    Just occurrences -> Instances (count + 1) singles
      (Map.insert identity (occurrences |> value) collisions)
    Nothing -> case Map.insertLookupWithKey (\_ _ old -> old) identity value singles of
      (Nothing, updated) -> Instances (count + 1) updated collisions
      (Just original, _) -> Instances (count + 1) (Map.delete identity singles)
        (Map.insert identity (Seq.singleton original |> value) collisions)

-- Completed batches precede pending entries in source order. Keeping the small
-- insertion tree bounded avoids rebuilding a path through the whole model for
-- every entity. The finished model contains neither batches nor pending entries.
data Builder a = Builder !(Instances a) !(Instances a)

builder :: Builder a
builder = Builder empty empty

append :: Builder a -> Int64 -> a -> Builder a
append (Builder completed pending) !identity !value =
  let !updated = insert pending identity value
  in if recordCount updated == 256
     then Builder (merge completed updated) empty
     else Builder completed updated

finish :: Builder a -> Instances a
finish (Builder completed pending) = merge completed pending

-- Preserve all four combinations of unique/conflicted identities. Intersections
-- allocate occurrence sequences only for actual collisions. Ordinary entities
-- are combined by bulk map union; the empty conflict map adds no per-ID walk.
merge :: Instances a -> Instances a -> Instances a
merge older newer
  | recordCount newer == 0 = older
  | recordCount older == 0 = newer
merge (Instances oldCount oldUnique oldConflicts)
      (Instances newCount newUnique newConflicts) =
  let !repeated = Map.intersectionWith
        (\old new -> Seq.singleton old |> new) oldUnique newUnique
      !oldOccurrences = Map.mapWithKey
        (\identity values -> maybe values (values |>) (Map.lookup identity newUnique)) oldConflicts
      !newOccurrences = Map.mapWithKey
        (\identity values -> maybe values (<| values) (Map.lookup identity oldUnique)) newConflicts
      !collisions = Map.union repeated (Map.unionWith (><) oldOccurrences newOccurrences)
      !singles = Map.difference (Map.union oldUnique newUnique) collisions
  in Instances (oldCount + newCount) singles collisions

-- | Preserve every occurrence, including conflicts. This is serialization,
-- not validation or a repair policy. Conflicted definitions retain their order;
-- distinct IDs need not retain source order in a STEP exchange structure.
foldRecords :: (Int64 -> a -> b -> b) -> b -> Instances a -> b
foldRecords record end (Instances _ singles collisions) =
  Map.foldrWithKey record
    (Map.foldrWithKey (\identity occurrences next ->
      F.foldr (record identity) next occurrences) end collisions) singles
