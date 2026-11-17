{-# LANGUAGE GADTs, RankNTypes, OverloadedStrings, BangPatterns #-}
-- Author: Carter Schonwald
-- Explicit schema composition for typed interchange. Left-biased name lookup
-- selects a declaration; it does not assert equivalence of overlapping schemas.
module Stepladder.Model.Schema
  ( Schema(..), Union(..), extend, Entity(..), Model
  , readCompleteChunks, readBytesDirect, encode, encodeForSchema
  ) where

import qualified Data.ByteString as B
import qualified Stepladder.Model.Instances as I
import Data.Primitive.SmallArray (SmallArray, smallArrayFromList)
import Data.Text (Text)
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
  , writeEntity :: forall a. entity a -> a -> Either String E.Builder
  , findComponent :: forall r. B.ByteString -> r -> (forall a. component a -> r) -> r
  , decodeComponent :: forall a. component a -> D.Decoder a
  , streamComponent :: forall s a. component a -> S.Decoder s a
  , writeComponent :: forall a. component a -> a -> Either String E.Builder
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

type Model entity component = (H.Header, I.Instances (Entity entity component))

readCompleteChunks :: Schema entity component -> [B.ByteString]
           -> Either S.DecodeError (Model entity component)
readCompleteChunks schema chunks = fmap (\(header,entities) -> (header,I.finish entities)) $ Stream.foldCompleteExchangeWithRecords
  (findEntity schema) (streamEntity schema)
  (C.decode (findComponent schema) (streamComponent schema))
  (\entities identity tag value -> I.append entities identity (Simple tag value))
  (\entities identity value -> I.append entities identity (External value)) I.builder chunks

readBytesDirect :: Schema entity component -> B.ByteString
                -> Either D.ValueError (Model entity component)
readBytesDirect schema bytes = fmap (\(header,entities) -> (header,I.finish entities)) $ Direct.readExchange
  (\name -> findEntity schema name Nothing (\tag -> Just (Simple tag <$> decodeEntity schema tag)))
  (\name -> findComponent schema name Nothing (\tag -> Just (C.Component tag <$> decodeComponent schema tag)))
  External I.append I.builder bytes

encode :: Schema entity component -> Model entity component -> Either String E.Builder
encode schema (header, entities) =
  (\records -> E.symbol "ISO-10303-21;" <> H.encodeHeader header <> E.symbol "DATA;" <>
    records <> E.symbol "ENDSEC;END-ISO-10303-21;") <$>
  I.foldRecords (\identity entity next -> (<>) <$> record identity entity <*> next)
    (Right mempty) entities
  where
    record identity entity =
      (\body -> E.symbol "#" <> E.integer64 identity <> E.symbol "=" <> body <> E.symbol ";") <$>
      case entity of
        Simple tag value -> writeEntity schema tag value
        External values -> C.encodeWith (writeComponent schema) values

-- The requested output edition determines FILE_SCHEMA, independently of the
-- schema identifier retained from the input header in the in-memory model.
encodeForSchema :: Text -> Schema entity component -> Model entity component -> Either String E.Builder
encodeForSchema target codecs (header,entities) =
  encode codecs (header { H.fileSchema = H.FileSchema (smallArrayFromList [target]) },entities)
