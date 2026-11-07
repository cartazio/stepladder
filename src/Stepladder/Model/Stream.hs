{-# LANGUAGE BangPatterns, GADTs, RankNTypes, ScopedTypeVariables #-}
-- Author: Carter Schonwald
-- Whole-document framing connected directly to schema-selected constructors.
module Stepladder.Model.Stream (foldEntityChunks) where

import Control.Monad (foldM)
import Control.Monad.STE
import qualified Data.ByteString as B
import Data.Int (Int64)
import qualified Stepladder.Internal.DocumentStream as D
import qualified Stepladder.Internal.EventDecoder as E
import qualified Stepladder.Internal.Incremental as I
import Stepladder.Internal.Label (Label(..))

data Construction s tag where
  Outside :: Construction s tag
  Header :: Construction s tag
  Awaiting :: {-# UNPACK #-} !Int64 -> Construction s tag
  Reading :: {-# UNPACK #-} !Int64 -> !(tag a) -> !(E.Progress s a) -> Construction s tag
  Ready :: {-# UNPACK #-} !Int64 -> !(tag a) -> !a -> Construction s tag

-- | Fold complete named DATA entities into caller-chosen storage. The schema's
-- result-indexed constructor arrows select concrete domain values directly.
-- No token tape or generic parameter tree is built. One STE scope covers all
-- chunks, including a constructor suspended across a chunk boundary.
--
-- HEADER and DATA-section metadata are structurally traversed but not retained
-- or schema-validated. The caller selects the schema; FILE_SCHEMA is not used
-- to choose it. External complex instances are rejected, not partially loaded.
-- Duplicate identity and reference checks belong to a separate validation pass.
-- Empty chunks are harmless; exhausting the input signals EOF.
foldEntityChunks
  :: forall tag b.
     (forall r. B.ByteString -> r -> (forall a. tag a -> r) -> r)
  -> (forall s a. tag a -> E.Decoder s a)
  -> (forall a. b -> Int64 -> tag a -> a -> b)
  -> b -> [B.ByteString] -> Either E.DecodeError b
foldEntityChunks lookupEntity decode consume initial chunks = handleSTE id $ do
  (lexer, state) <- foldM chunk (I.initial, (D.initial, Outside, initial)) chunks
  (document, construction, result) <- I.finishSpansM token state lexer >>= checked
  checked (D.finish 0 document)
  case construction of
    Outside -> pure result
    _ -> throwSTE (E.Expected "completed entity construction")
  where
    checked :: Show e => Either e a -> STE E.DecodeError s a
    checked = either (throwSTE . E.Expected . show) pure

    chunk :: (I.Lexer, (D.Document, Construction s tag, b)) -> B.ByteString
          -> STE E.DecodeError s (I.Lexer, (D.Document, Construction s tag, b))
    chunk (lexer, state) bytes = I.feedSpansM token state lexer bytes >>= checked

    token :: (D.Document, Construction s tag, b) -> Int -> B.ByteString -> Int -> Int
          -> STE E.DecodeError s (D.Document, Construction s tag, b)
    token (document, construction, result) offset bytes begin count =
      D.stepWith (throwSTE . E.Expected . show)
        (\ !next (!pending, !updated) -> pure (next, pending, updated))
        event (construction, result) document offset bytes begin count

    event :: (Construction s tag, b) -> D.Event -> STE E.DecodeError s (Construction s tag, b)
    event (!construction, !result) item = case item of
      D.BeginEntityLabel (SmallLabel identity) | identity > 0 -> pure (Awaiting identity, result)
      D.BeginEntityLabel _ -> bad "positive entity identity within Int64"
      D.BeginRecord D.HeaderRecord _ -> pure (Header, result)
      D.BeginRecord D.ComplexRecord _ -> bad "external complex entity construction is not implemented"
      D.BeginRecord D.SimpleRecord name -> case construction of
        Awaiting identity -> lookupEntity name (bad ("unknown entity " ++ show name)) $ \tag -> do
          progress <- E.start (decode tag)
          pure (Reading identity tag progress, result)
        _ -> bad "entity identity before record"
      D.Parameter parameter -> case construction of
        Reading identity tag progress -> do
          next <- E.feed progress parameter
          pure (Reading identity tag next, result)
        Header -> pure (construction, result)
        Outside -> pure (construction, result) -- DATA section parameters.
        _ -> bad "active constructor before parameter"
      D.EndRecord -> case construction of
        Reading identity tag progress -> do
          !value <- E.finish progress
          pure (Ready identity tag value, result)
        Header -> pure (Outside, result)
        _ -> bad "active constructor before record end"
      D.EndEntity -> case construction of
        Ready identity tag value -> let !updated = consume result identity tag value
          in pure (Outside, updated)
        _ -> bad "complete constructor before entity end"
      _ -> pure (construction, result)
      where bad = throwSTE . E.Expected
