{-# LANGUAGE GADTs, OverloadedStrings #-}
-- Author: Carter Schonwald
-- AP214 construction policy; validation remains a separate operation.
module Stepladder.AP214.Model (Entity(..), Model, readChunks, readBytesDirect, encode) where

import qualified Data.ByteString as B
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
readBytesDirect = Direct.readExchange
  (\name -> Simple.withEntity name Nothing (\tag -> Just (Simple tag <$> Simple.decoder tag)))
  (\name -> Parts.withComponent name Nothing (\tag -> Just (C.Component tag <$> DirectParts.decode tag)))
  External (\entities identity value -> Map.insert identity value entities) Map.empty

-- Caller selects AP214 explicitly. This does not assert validity of schema
-- combinations or references. Repeated source IDs currently retain the last
-- definition, matching the initial AP203 storage policy.
readChunks :: [B.ByteString] -> Either DecodeError Model
readChunks = Stream.foldExchangeWithRecords Simple.withEntity Simple.eventDecoder
  (C.decode Parts.withComponent Parts.decode)
  (\entities identity tag value -> Map.insert identity (Simple tag value) entities)
  (\entities identity value -> Map.insert identity (External value) entities) Map.empty

encode :: Model -> E.Builder
encode (header, entities) =
  E.symbol "ISO-10303-21;" <> H.encodeHeader header <> E.symbol "DATA;" <>
  Map.foldMapWithKey record entities <> E.symbol "ENDSEC;END-ISO-10303-21;"
  where
    record identity entity = E.symbol "#" <> E.integer64 identity <> E.symbol "=" <>
      (case entity of
        Simple tag value -> Simple.encodeRecord tag value
        External value -> C.encode Parts.encode value) <> E.symbol ";"
