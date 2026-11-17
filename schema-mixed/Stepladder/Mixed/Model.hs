-- Author: Carter Schonwald
-- AP214 declarations with additional AP203 names, preserving original records.
-- FILE_SCHEMA is retained; this interoperability policy is explicitly selected.
module Stepladder.Mixed.Model (Model, schema, readCompleteChunks, readBytesDirect, encode) where

import qualified Data.ByteString as Bytes
import qualified Stepladder.AP203.Dispatch as AP203
import qualified Stepladder.AP203.Components as Parts203
import qualified Stepladder.AP203.ComponentDecode as Direct203
import qualified Stepladder.AP214.Dispatch as AP214
import qualified Stepladder.AP214.Components as Parts214
import qualified Stepladder.AP214.ComponentDecode as Direct214
import qualified Stepladder.Model.Schema as S
import qualified Stepladder.Model.Decoder as D
import qualified Stepladder.Model.EventDecoder as E
import qualified Stepladder.Model.Encoder as W

schema :: S.Schema (S.Union AP214.Entity AP203.Entity) (S.Union Parts214.Tag Parts203.Tag)
schema = S.extend
  (S.Schema AP214.withEntity AP214.decoder AP214.eventDecoder AP214.encodeRecord
    Parts214.withComponent Direct214.decode Parts214.decode Parts214.encode)
  (S.Schema AP203.withEntity AP203.decoder AP203.eventDecoder AP203.encodeRecord
    Parts203.withComponent Direct203.decode Parts203.decode Parts203.encode)

type Model = S.Model (S.Union AP214.Entity AP203.Entity) (S.Union Parts214.Tag Parts203.Tag)

readCompleteChunks :: [Bytes.ByteString] -> Either E.DecodeError Model
readCompleteChunks = S.readCompleteChunks schema

readBytesDirect :: Bytes.ByteString -> Either D.ValueError Model
readBytesDirect = S.readBytesDirect schema

encode :: Model -> W.Builder
encode = S.encode schema
