{-# LANGUAGE BangPatterns, GADTs, OverloadedStrings #-}
-- Author: Carter Schonwald
-- AP214 construction policy; validation remains a separate operation.
module Stepladder.AP214.Model (Entity(..), Model, readChunks, readBytesDirect, encode) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Builder.Internal as Build
import Data.Int (Int64)
import qualified Data.Map.Strict as Map
import Data.Primitive.SmallArray (SmallArray)
import qualified Stepladder.AP214.Dispatch as Simple
import qualified Stepladder.AP214.Components as Parts
import qualified Stepladder.AP214.ComponentDecode as DirectParts
import qualified Stepladder.Model.Direct as Direct
import qualified Stepladder.Model.Decoder as Decoder
import qualified Stepladder.Model.Component as C
import qualified Stepladder.Model.Encoder as E
import qualified Stepladder.Model.Header as H
import qualified Stepladder.Model.Stream as Stream
import Stepladder.Model.EventDecoder (DecodeError)

data Entity where
  Simple :: !(Simple.Entity a) -> !a -> Entity
  External :: !(SmallArray (C.Component Parts.Tag)) -> Entity

type Model = (H.Header, Map.Map Int64 Entity)

readBytesDirect :: B.ByteString -> Either Decoder.ValueError Model
readBytesDirect bytes = finish $ Direct.readExchange
  (\name -> Simple.withEntity name Nothing (\tag -> Just (Simple tag <$> Simple.decoder tag)))
  (\name -> Parts.withComponent name Nothing (\tag -> Just (C.Component tag <$> DirectParts.decode tag)))
  External collect emptyBatch bytes

-- Caller selects AP214 explicitly. This does not assert validity of schema
-- combinations or references. Repeated source IDs currently retain the last
-- definition, matching the initial AP203 storage policy.
readChunks :: [B.ByteString] -> Either DecodeError Model
readChunks chunks = finish $ Stream.foldExchangeWithRecords Simple.withEntity Simple.eventDecoder
  (C.decode Parts.withComponent Parts.decode)
  (\entities identity tag value -> collect entities identity (Simple tag value))
  (\entities identity value -> collect entities identity (External value)) emptyBatch chunks

-- Stage at most 256 completed entities. New batches take precedence so
-- this preserves the existing last-definition policy for repeated identities.
data EntityBatch = EntityBatch !Int !(Map.Map Int64 Entity) ![(Int64, Entity)]

emptyBatch :: EntityBatch
emptyBatch = EntityBatch 0 Map.empty []

collect :: EntityBatch -> Int64 -> Entity -> EntityBatch
collect (EntityBatch count entities pending) !identity !value =
  let !entry = (identity, value)
      entries = entry : pending
  in if count == 255
     then EntityBatch 0 (merge entries entities) []
     else EntityBatch (count + 1) entities entries

merge :: [(Int64, Entity)] -> Map.Map Int64 Entity -> Map.Map Int64 Entity
merge entries entities = Map.union (Map.fromList (reverse entries)) entities

finish :: Either e (H.Header, EntityBatch) -> Either e Model
finish parsed = do
  (header, EntityBatch _ entities entries) <- parsed
  let !complete = merge entries entities
  pure (header, complete)

encode :: Model -> E.Builder
encode (header, entities) =
  E.symbol "ISO-10303-21;" <> H.encodeHeader header <> E.symbol "DATA;" <>
  records <> E.symbol "ENDSEC;END-ISO-10303-21;"
  where
    -- Fold into the output continuation instead of composing a Builder per map node.
    records = Build.builder $ \done ->
      Map.foldrWithKey (\identity entity next ->
        Build.runBuilderWith (record identity entity) next) done entities
    record identity entity = E.symbol "#" <> E.integer64 identity <> E.symbol "=" <>
      (case entity of
        Simple tag value -> Simple.encodeRecord tag value
        External value -> C.encode Parts.encode value) <> E.symbol ";"
