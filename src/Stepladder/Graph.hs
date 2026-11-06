module Stepladder.Graph
  ( entities, entityIndex, references, validateReferences, entityCounts ) where

import Data.Foldable (toList)
import qualified Data.Map.Strict as M
import qualified Data.Set as S
import Data.Text (Text)
import Stepladder.Types

entities :: StepFile -> [Entity]
entities = concatMap sectionEntities . toList . dataSections

-- | Index only a graph with unique identities. Never silently overwrite nodes.
entityIndex :: StepFile -> Either [Diagnostic] (M.Map EntityId Entity)
entityIndex file =
  let (index, duplicates) = foldl' insert (M.empty, []) (entities file)
      insert (m, ds) e
        | M.member (entityId e) m = (m, DuplicateId (entityId e) : ds)
        | otherwise = (M.insert (entityId e) e m, ds)
  in if null duplicates then Right index else Left (reverse duplicates)

references :: Value -> [EntityId]
references (Reference i) = [i]
references (Aggregate xs) = concatMap references xs
references (Typed _ x) = references x
references _ = []

validateReferences :: StepFile -> [Diagnostic]
validateReferences file = duplicates ++ missing
  where
    es = entities file
    ids = S.fromList (map entityId es)
    duplicates = either id (const []) (entityIndex file)
    missing = [ MissingReference (entityId e) target
              | e <- es, r <- toList (entityRecords e)
              , v <- recordValues r, target <- references v
              , S.notMember target ids ]

entityCounts :: StepFile -> M.Map Text Int
entityCounts = M.fromListWith (+) . concatMap counts . entities
  where counts = map (\r -> (recordName r, 1)) . toList . entityRecords
