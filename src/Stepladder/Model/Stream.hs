{-# LANGUAGE BangPatterns, GADTs, RankNTypes, ScopedTypeVariables, OverloadedStrings #-}
{-# LANGUAGE MagicHash #-}
{-# LANGUAGE CPP #-}
-- Author: Carter Schonwald
-- Whole-document framing connected directly to schema-selected constructors.
module Stepladder.Model.Stream (foldEntityChunks, foldExchangeChunks, foldExchangeWithRecords) where

import Control.Monad (foldM)
import Control.Monad.STE
import qualified Data.ByteString as B
import Data.Int (Int64)
import Data.Primitive.MutVar
import GHC.Exts (Int(I#), Int#)
import qualified Stepladder.Internal.DocumentStream as D
import qualified Stepladder.Internal.EventDecoder as E
import qualified Stepladder.Internal.Incremental as I
import qualified Stepladder.Internal.RecordDecoder as R
import qualified Stepladder.Internal.Structure as S
import Stepladder.Internal.Label (Label(..))
#ifdef RECORD_EVENTS
import Debug.Trace (traceEvent)
#endif
import qualified Stepladder.Model.Header as H

data HeaderState
  = NeedDescription
  | NeedName !H.FileDescription
  | NeedSchema !H.FileDescription !H.FileName
  | Complete !H.Header

data Construction s tag c where
  Outside :: Construction s tag c
  Header :: !(E.Progress s a) -> !(a -> HeaderState) -> Construction s tag c
  Awaiting :: {-# UNPACK #-} !Int64 -> Construction s tag c
  Reading :: {-# UNPACK #-} !Int64 -> !(tag a) -> !(E.Progress s a) -> Construction s tag c
  Ready :: {-# UNPACK #-} !Int64 -> !(tag a) -> !a -> Construction s tag c
  Between :: {-# UNPACK #-} !Int64 -> !(R.Step s c) -> Construction s tag c
  Component :: {-# UNPACK #-} !Int64 -> !(E.Progress s field)
            -> !(field -> STE E.DecodeError s (R.Step s c)) -> Construction s tag c

-- Private roots share the decoder's STE lifetime. No snapshots or mutable
-- construction state escape; completed entities still go through the fold.
data Build s tag c b = Build
  !(MutVar s (Construction s tag c)) !(MutVar s HeaderState) !(MutVar s b)
#ifdef RECORD_EVENTS
  !(MutVar s (Bool, Bool, B.ByteString))
#endif

type EventConsumer s = forall r. () -> D.Event
  -> (() -> STE E.DecodeError s r) -> STE E.DecodeError s r

type ParameterConsumer s = forall r. () -> S.Event
  -> (() -> STE E.DecodeError s r) -> STE E.DecodeError s r

-- | Fold complete named DATA entities into caller-chosen storage. The schema's
-- result-indexed constructor arrows select concrete domain values directly.
-- No token tape or generic parameter tree is built. One STE scope covers all
-- chunks, including a constructor suspended across a chunk boundary.
--
-- The standard header is decoded; this projection discards it. Use
-- 'foldExchangeChunks' to retain it. The caller selects the schema.
-- Duplicate identity and reference checks belong to a separate validation pass.
-- Empty chunks are harmless; exhausting the input signals EOF.
foldEntityChunks
  :: forall tag b.
     (forall r. B.ByteString -> r -> (forall a. tag a -> r) -> r)
  -> (forall s a. tag a -> E.Decoder s a)
  -> (forall a. b -> Int64 -> tag a -> a -> b)
  -> b -> [B.ByteString] -> Either E.DecodeError b
foldEntityChunks lookupEntity decode consume initial chunks =
  snd <$> foldExchangeChunks lookupEntity decode consume initial chunks

-- | Retain the three standard header records alongside the entity fold.
-- Header extensions, parameterized DATA sections and externally mapped complex
-- instances currently reject explicitly. FILE_SCHEMA is retained verbatim as
-- semantic text; it does not select or validate the caller's decoder schema.
foldExchangeChunks
  :: forall tag b.
     (forall r. B.ByteString -> r -> (forall a. tag a -> r) -> r)
  -> (forall s a. tag a -> E.Decoder s a)
  -> (forall a. b -> Int64 -> tag a -> a -> b)
  -> b -> [B.ByteString] -> Either E.DecodeError (H.Header, b)
foldExchangeChunks lookupEntity decode consume =
  foldExchangeWithRecords lookupEntity decode (R.select (const Nothing)) consume
    (\result _ () -> result)

-- | Decode both simple entities and externally mapped component sequences.
-- The component protocol can select continuations as names arrive; fields
-- already constructed remain typed in those continuations. Publish exactly one
-- complex value with its source identity, after the entity terminator is read.
-- Schema selection and the result storage are supplied by the caller.
foldExchangeWithRecords
  :: forall tag c b.
     (forall r. B.ByteString -> r -> (forall a. tag a -> r) -> r)
  -> (forall s a. tag a -> E.Decoder s a)
  -> (forall s. R.Records s c)
  -> (forall a. b -> Int64 -> tag a -> a -> b)
  -> (b -> Int64 -> c -> b)
  -> b -> [B.ByteString] -> Either E.DecodeError (H.Header, b)
foldExchangeWithRecords lookupEntity decode records consume consumeComplex initial chunks = handleSTE id $ do
  (constructionRoot :: MutVar s (Construction s tag c)) <- newMutVar Outside
  headerRoot <- newMutVar NeedDescription
  resultRoot <- newMutVar initial
#ifdef RECORD_EVENTS
  -- Diagnostic only; absent from ordinary builds. Mark construction, not delivery
  -- to an external consumer or resolution of forward references.
  traceRoot <- newMutVar (True, True, "external")
  let live = Build constructionRoot headerRoot resultRoot traceRoot
#else
  let live = Build constructionRoot headerRoot resultRoot
#endif
  let
      onEvent :: EventConsumer s
      onEvent = event live
      onParameter :: ParameterConsumer s
      onParameter = parameter constructionRoot
  (lexer, state) <- foldM (chunk onEvent onParameter) (I.initial, D.initial) chunks
  document <- I.finishSpansWith# (token onEvent onParameter) state lexer >>= checked
  checked (D.finish 0 document)
  construction <- readMutVar constructionRoot
  header <- readMutVar headerRoot
  result <- readMutVar resultRoot
  case (construction, header) of
    (Outside, Complete metadata) -> pure (metadata, result)
    _ -> throwSTE (E.Expected "completed entity construction")
  where
    checked :: Show e => Either e a -> STE E.DecodeError s a
    checked = either (throwSTE . E.Expected . show) pure

    chunk :: EventConsumer s -> ParameterConsumer s -> (I.Lexer, D.Document) -> B.ByteString
          -> STE E.DecodeError s (I.Lexer, D.Document)
    chunk onEvent onParameter (lexer, state) bytes = I.feedSpansWith# (token onEvent onParameter) state lexer bytes >>= checked

    token :: EventConsumer s -> ParameterConsumer s -> D.Document -> Int -> B.ByteString -> Int# -> Int#
          -> (D.Document -> STE E.DecodeError s r)
          -> STE E.DecodeError s r
    token onEvent onParameter document offset bytes begin count continue =
      D.stepParametersC (throwSTE . E.Expected . show)
        (\ !next () -> continue next)
        onEvent onParameter () document offset bytes (I# begin) (I# count)

    parameter :: MutVar s (Construction s tag c) -> ParameterConsumer s
    parameter root () item continue = do
      construction <- readMutVar root
      let keep !next = writeMutVar root next >> continue ()
      case construction of
        Reading identity tag progress -> do
          next <- E.feed progress item
          keep (Reading identity tag next)
        Header progress complete -> do
          next <- E.feed progress item
          keep (Header next complete)
        Component identity progress next -> do
          updated <- E.feed progress item
          keep (Component identity updated next)
        _ -> throwSTE (E.Expected "active constructor before parameter")

    event :: forall s r. Build s tag c b -> () -> D.Event
          -> (() -> STE E.DecodeError s r)
          -> STE E.DecodeError s r
    event (Build constructionRoot headerRoot resultRoot
#ifdef RECORD_EVENTS
      traceRoot
#endif
      ) () item continue = do
      !construction <- readMutVar constructionRoot
      !header <- readMutVar headerRoot
      !result <- readMutVar resultRoot
      case item of
        D.BeginData -> case header of
          Complete _ -> keep construction
          _ -> bad "FILE_DESCRIPTION, FILE_NAME and FILE_SCHEMA before DATA"
        D.BeginDataParameters -> bad "parameterized DATA section retention is not implemented"
        D.BeginEntityLabel (SmallLabel identity) | identity > 0 -> keep (Awaiting identity)
        D.BeginEntityLabel _ -> bad "positive entity identity within Int64"
        D.BeginRecord D.HeaderRecord name -> case (header, name) of
          (NeedDescription, "FILE_DESCRIPTION") -> beginHeader H.decodeDescription NeedName
          (NeedName description, "FILE_NAME") -> beginHeader H.decodeName (NeedSchema description)
          (NeedSchema description file, "FILE_SCHEMA") ->
            beginHeader H.decodeSchema (Complete . H.Header description file)
          _ -> bad ("unexpected or unsupported header record " ++ show name)
        D.BeginRecord D.ComplexRecord name -> case construction of
          Awaiting identity -> do
#ifdef RECORD_EVENTS
            (firstEntity, firstPoint, _) <- readMutVar traceRoot
            writeMutVar traceRoot (firstEntity, firstPoint, "external")
#endif
            R.start records >>= beginComponent identity name
          Between identity pending -> beginComponent identity name pending
          _ -> bad "component boundary before external record"
        D.BeginRecord D.SimpleRecord name -> case construction of
          Awaiting identity -> lookupEntity name (bad ("unknown entity " ++ show name)) $ \tag -> do
#ifdef RECORD_EVENTS
            (firstEntity, firstPoint, _) <- readMutVar traceRoot
            writeMutVar traceRoot (firstEntity, firstPoint, name)
#endif
            progress <- {-# SCC "start_typed_decoder" #-} E.start (decode tag)
            {-# SCC "publish_typed_decoder" #-}
              let !next = Reading identity tag progress
              in writeMutVar constructionRoot next
            {-# SCC "resume_after_entity_start" #-} continue ()
          _ -> bad "entity identity before record"
        D.Parameter itemParameter -> parameter constructionRoot () itemParameter continue
        D.EndRecord -> case construction of
          Reading identity tag progress -> do
            !value <- E.finish progress
            keep (Ready identity tag value)
          Header progress complete -> do
            value <- E.finish progress
            let !metadata = complete value
            writeMutVar headerRoot metadata
            keep Outside
          Component identity progress next -> do
            !value <- E.finish progress
            following <- next value
            keep (Between identity following)
          _ -> bad "active constructor before record end"
        D.EndEntity -> case construction of
          Ready identity tag value -> do
#ifdef RECORD_EVENTS
            markEntity identity
#endif
            let !updated = consume result identity tag value
            writeMutVar resultRoot updated
            keep Outside
          Between identity pending -> do
            !value <- R.finishRecords pending
#ifdef RECORD_EVENTS
            markEntity identity
#endif
            let !updated = consumeComplex result identity value
            writeMutVar resultRoot updated
            keep Outside
          _ -> bad "complete constructor before entity end"
        _ -> keep construction
      where
#ifdef RECORD_EVENTS
        markEntity identity = do
          (firstEntity, firstPoint, name) <- readMutVar traceRoot
          let point = name == "CARTESIAN_POINT"
              emit label = let !marked = traceEvent (label ++ " #" ++ show identity ++ " " ++ show name) ()
                           in pure marked
          if firstEntity then emit "cad.first.data_record" else pure ()
          if firstPoint && point then emit "cad.first.point_record" else pure ()
          writeMutVar traceRoot (False, firstPoint && not point, name)
#endif
        bad = throwSTE . E.Expected
        keep !next = writeMutVar constructionRoot next >> continue ()
        beginComponent identity name pending = R.matchRecord name pending $ \arguments next -> do
          progress <- E.start arguments
          keep (Component identity progress next)
        beginHeader :: E.Decoder s a -> (a -> HeaderState) -> STE E.DecodeError s r
        beginHeader decoder complete = do
          progress <- E.start decoder
          keep (Header progress complete)
