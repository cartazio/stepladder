{-# LANGUAGE BangPatterns, GADTs, OverloadedStrings #-}
-- Author: Carter Schonwald
-- AP242 construction policy; validation remains a separate operation.
module Stepladder.AP242.Model (Entity(..), Model, readCompleteChunks, readBytesDirect, encode) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Builder.Internal as Build
import qualified Stepladder.Model.Instances as I
import Data.Primitive.SmallArray (SmallArray)
import qualified Stepladder.AP242.Dispatch as Simple
import qualified Stepladder.AP242.Components as Parts
import qualified Stepladder.AP242.ComponentDecode as DirectParts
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
readBytesDirect bytes = Direct.readExchange
  (\name -> Simple.withEntity name Nothing (\tag -> Just (Simple tag <$> Simple.decoder tag)))
  (\name -> Parts.withComponent name Nothing (\tag -> Just (C.Component tag <$> DirectParts.decode tag)))
  External I.insert I.empty bytes

-- The caller selects AP242 explicitly. Parsing does not establish reference,
-- subtype-combination or EXPRESS constraint validity. Repeated source IDs
-- remain explicit conflicts.
readCompleteChunks :: [B.ByteString] -> Either DecodeError Model
readCompleteChunks chunks = Stream.foldCompleteExchangeWithRecords Simple.withEntity Simple.eventDecoder
  (C.decode Parts.withComponent Parts.decode)
  (\entities identity tag value -> I.insert entities identity (Simple tag value))
  (\entities identity value -> I.insert entities identity (External value)) I.empty chunks

encode :: Model -> E.Builder
encode (header, entities) =
  E.symbol "ISO-10303-21;" <> H.encodeHeader header <> E.symbol "DATA;" <>
  records <> E.symbol "ENDSEC;END-ISO-10303-21;"
  where
    records = Build.builder $ \done ->
      I.foldRecords (\identity entity next ->
        Build.runBuilderWith (record identity entity) next) done entities
    record identity entity = E.symbol "#" <> E.integer64 identity <> E.symbol "=" <>
      (case entity of
        Simple tag value -> Simple.encodeRecord tag value
        External value -> C.encode Parts.encode value) <> E.symbol ";"
