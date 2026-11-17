{-# LANGUAGE GADTs, OverloadedStrings #-}
-- Author: Carter Schonwald
-- Schema-specific whole-model construction. Validation is a separate operation.
module Stepladder.AP203.Model (Entity(..), Model, readCompleteChunks, encode) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Builder.Internal as Build
import qualified Stepladder.Model.Instances as I
import Data.Primitive.SmallArray (SmallArray)
import qualified Stepladder.AP203.Dispatch as Simple
import qualified Stepladder.AP203.Components as Parts
import qualified Stepladder.Model.Component as C
import qualified Stepladder.Model.Encoder as E
import qualified Stepladder.Model.Header as H
import qualified Stepladder.Model.Stream as Stream
import Stepladder.Model.EventDecoder (DecodeError)

data Entity where
  Simple :: !(Simple.Entity a) -> !a -> Entity
  External :: !(SmallArray (C.Component Parts.Tag)) -> Entity

type Model = (H.Header, I.Instances Entity)

-- | Construct typed fields directly from document events, without a token tape.
-- The caller selects AP203; FILE_SCHEMA is retained, not used for dispatch.
-- Repeated source IDs remain explicit conflicts. This does not establish
-- reference or subtype-combination validity.
readCompleteChunks :: [B.ByteString] -> Either DecodeError Model
readCompleteChunks = Stream.foldCompleteExchangeWithRecords Simple.withEntity Simple.eventDecoder
  (C.decode Parts.withComponent Parts.decode)
  (\entities identity tag value -> I.insert entities identity (Simple tag value))
  (\entities identity value -> I.insert entities identity (External value)) I.empty

-- | Serialize the model without a preceding validation traversal.
encode :: Model -> E.Builder
encode (header, entities) =
  E.symbol "ISO-10303-21;" <> H.encodeHeader header <> E.symbol "DATA;" <>
  records <> E.symbol "ENDSEC;END-ISO-10303-21;"
  where
    -- Fold into the output continuation instead of composing a Builder per map node.
    records = Build.builder $ \done ->
      I.foldRecords (\identity entity next ->
        Build.runBuilderWith (record identity entity) next) done entities
    record identity entity = E.symbol "#" <> E.integer64 identity <> E.symbol "=" <>
      (case entity of
        Simple tag value -> Simple.encodeRecord tag value
        External value -> C.encode Parts.encode value) <> E.symbol ";"
