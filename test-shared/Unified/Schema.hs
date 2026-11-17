-- Author: Carter Schonwald
-- Generated whole-file library interface over shared entity values.
module Unified.Schema
  ( Model, RecoveredModel, schema, checks, readCompleteChunks, readBytesDirect, encode, encodeRecovered, module V ) where
import qualified Data.ByteString as B
import Unified.Edition (Edition, schemaIdentifier)
import qualified Unified.Registry as Registry
import qualified Stepladder.Model.Codec as Codec
import Stepladder.Model.Validation as V
import qualified Stepladder.Model.Schema as S
import qualified Stepladder.Model.Recovery as R
import qualified Stepladder.Model.Decoder as D
import qualified Stepladder.Model.EventDecoder as Event
import qualified Stepladder.Model.Encoder as E
type Model = S.Model (Codec.Codec Edition) (Codec.Codec Edition)
type RecoveredModel = R.Model (S.Entity (Codec.Codec Edition) (Codec.Codec Edition))
schema :: Edition -> S.Schema (Codec.Codec Edition) (Codec.Codec Edition)
schema edition = Codec.schema edition Registry.entities Registry.components
checks :: Edition -> R.Checks (Codec.Codec Edition) (Codec.Codec Edition)
checks = Codec.checks
readCompleteChunks :: Edition -> [B.ByteString] -> Either Event.DecodeError Model
readCompleteChunks edition = S.readCompleteChunks (schema edition)
readBytesDirect :: Edition -> B.ByteString -> Either D.ValueError Model
readBytesDirect edition = S.readBytesDirect (schema edition)
encode :: Edition -> Model -> Either String E.Builder
encode edition = S.encodeForSchema (schemaIdentifier edition) (schema edition)
encodeRecovered :: Edition -> RecoveredModel -> Either String E.Builder
encodeRecovered edition = R.encodeForSchema (schemaIdentifier edition) (schema edition)
