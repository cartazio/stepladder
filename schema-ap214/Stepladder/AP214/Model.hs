{-# LANGUAGE BangPatterns, GADTs, OverloadedStrings #-}
-- Author: Carter Schonwald
-- AP214 construction policy; validation remains a separate operation.
module Stepladder.AP214.Model (Entity(..), Model, readCompleteChunks, readBytesDirect, encode) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Builder.Internal as Build
import qualified Stepladder.Model.Instances as I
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

type Model = (H.Header, I.Instances Entity)

readBytesDirect :: B.ByteString -> Either Decoder.ValueError Model
readBytesDirect bytes = finish $ Direct.readExchange
  (\name -> Simple.withEntity name Nothing (\tag -> Just (Simple tag <$> Simple.decoder tag)))
  (\name -> Parts.withComponent name Nothing (\tag -> Just (C.Component tag <$> DirectParts.decode tag)))
  External I.append I.builder bytes

-- Caller selects AP214 explicitly. This does not assert validity of schema
-- combinations or references. Repeated source IDs remain explicit conflicts.
readCompleteChunks :: [B.ByteString] -> Either DecodeError Model
readCompleteChunks chunks = finish $ Stream.foldCompleteExchangeWithRecords Simple.withEntity Simple.eventDecoder
  (C.decode Parts.withComponent Parts.decode)
  (\entities identity tag value -> I.append entities identity (Simple tag value))
  (\entities identity value -> I.append entities identity (External value)) I.builder chunks

finish :: Either e (H.Header, I.Builder Entity) -> Either e Model
finish = fmap (\(header, entities) -> (header, I.finish entities))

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
