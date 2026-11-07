{-# LANGUAGE GADTs, RankNTypes, OverloadedStrings, BangPatterns #-}
-- Author: Carter Schonwald
-- Explicit schema composition for typed interchange. Left-biased name lookup
-- selects a declaration; it does not assert equivalence of overlapping schemas.
module Stepladder.Model.Schema
  ( Schema(..), Union(..), extend, Entity(..), Model
  , readChunks, readBytesDirect, encode
  ) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Builder.Internal as Build
import Data.Int (Int64)
import qualified Data.Map.Strict as Map
import Data.Primitive.SmallArray (SmallArray)
import qualified Stepladder.Model.Component as C
import qualified Stepladder.Model.Decoder as D
import qualified Stepladder.Model.Direct as Direct
import qualified Stepladder.Model.EventDecoder as S
import qualified Stepladder.Model.Encoder as E
import qualified Stepladder.Model.Header as H
import qualified Stepladder.Model.Stream as Stream

data Schema entity component = Schema
  { findEntity :: forall r. B.ByteString -> r -> (forall a. entity a -> r) -> r
  , decodeEntity :: forall a. entity a -> D.Decoder a
  , streamEntity :: forall s a. entity a -> S.Decoder s a
  , writeEntity :: forall a. entity a -> a -> E.Builder
  , findComponent :: forall r. B.ByteString -> r -> (forall a. component a -> r) -> r
  , decodeComponent :: forall a. component a -> D.Decoder a
  , streamComponent :: forall s a. component a -> S.Decoder s a
  , writeComponent :: forall a. component a -> a -> E.Builder
  }

data Union f g a = Primary !(f a) | Extension !(g a)

-- | Add names absent from the primary schema. Values and codecs retain their
-- original indices: this is no cast between equal-looking entity layouts.
extend :: Schema f p -> Schema g q -> Schema (Union f g) (Union p q)
extend primary extra = Schema
  { findEntity = \name missing found -> findEntity primary name
      (findEntity extra name missing (found . Extension)) (found . Primary)
  , decodeEntity = \tag -> case tag of
      Primary t -> decodeEntity primary t
      Extension t -> decodeEntity extra t
  , streamEntity = \tag -> case tag of
      Primary t -> streamEntity primary t
      Extension t -> streamEntity extra t
  , writeEntity = \tag -> case tag of
      Primary t -> writeEntity primary t
      Extension t -> writeEntity extra t
  , findComponent = \name missing found -> findComponent primary name
      (findComponent extra name missing (found . Extension)) (found . Primary)
  , decodeComponent = \tag -> case tag of
      Primary t -> decodeComponent primary t
      Extension t -> decodeComponent extra t
  , streamComponent = \tag -> case tag of
      Primary t -> streamComponent primary t
      Extension t -> streamComponent extra t
  , writeComponent = \tag -> case tag of
      Primary t -> writeComponent primary t
      Extension t -> writeComponent extra t
  }

data Entity entity component where
  Simple :: !(entity a) -> !a -> Entity entity component
  External :: !(SmallArray (C.Component component)) -> Entity entity component

type Model entity component = (H.Header, Map.Map Int64 (Entity entity component))

-- Same bounded staging policy as the AP214/AP242 whole-model readers.
data Batch a = Batch !Int !(Map.Map Int64 a) ![(Int64, a)]

empty :: Batch a
empty = Batch 0 Map.empty []

insert :: Batch a -> Int64 -> a -> Batch a
insert (Batch count complete pending) !identity !value =
  let !entry = (identity, value)
      entries = entry : pending
  in if count == 255 then Batch 0 (merge entries complete) []
     else Batch (count+1) complete entries

merge :: [(Int64, a)] -> Map.Map Int64 a -> Map.Map Int64 a
merge entries complete = Map.union (Map.fromList (reverse entries)) complete

finish :: Either e (H.Header, Batch a) -> Either e (H.Header, Map.Map Int64 a)
finish parsed = do
  (header, Batch _ complete pending) <- parsed
  let !entities = merge pending complete
  pure (header, entities)

readChunks :: Schema entity component -> [B.ByteString]
           -> Either S.DecodeError (Model entity component)
readChunks schema chunks = finish $ Stream.foldExchangeWithRecords
  (findEntity schema) (streamEntity schema)
  (C.decode (findComponent schema) (streamComponent schema))
  (\entities identity tag value -> insert entities identity (Simple tag value))
  (\entities identity value -> insert entities identity (External value)) empty chunks

readBytesDirect :: Schema entity component -> B.ByteString
                -> Either D.ValueError (Model entity component)
readBytesDirect schema bytes = finish $ Direct.readExchange
  (\name -> findEntity schema name Nothing (\tag -> Just (Simple tag <$> decodeEntity schema tag)))
  (\name -> findComponent schema name Nothing (\tag -> Just (C.Component tag <$> decodeComponent schema tag)))
  External insert empty bytes

encode :: Schema entity component -> Model entity component -> E.Builder
encode schema (header, entities) =
  E.symbol "ISO-10303-21;" <> H.encodeHeader header <> E.symbol "DATA;" <>
  records <> E.symbol "ENDSEC;END-ISO-10303-21;"
  where
    records = Build.builder $ \done -> Map.foldrWithKey
      (\identity entity next -> Build.runBuilderWith (record identity entity) next) done entities
    record identity entity = E.symbol "#" <> E.integer64 identity <> E.symbol "=" <>
      (case entity of
        Simple tag value -> writeEntity schema tag value
        External values -> C.encode (writeComponent schema) values) <> E.symbol ";"
