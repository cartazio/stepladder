{-# LANGUAGE BangPatterns, GADTs, RankNTypes, ScopedTypeVariables, OverloadedStrings #-}
{-# LANGUAGE MagicHash #-}
{-# LANGUAGE UnboxedTuples #-}
{-# LANGUAGE CPP #-}
-- Author: Carter Schonwald
-- Whole-document framing connected directly to schema-selected constructors.
module Stepladder.Model.Stream (foldEntityChunks, foldExchangeChunks, foldExchangeWithRecords
#ifdef POOLED_STRINGS
  , foldExchangeWithRecordsIn
#endif
  ) where

import Control.Monad (foldM)
import Control.Monad.STE
import Control.Monad.STE.Internal (STE(..), unSTE)
import qualified Data.ByteString as B
import Data.Int (Int64)
import Data.Primitive.MutVar
import GHC.Exts (Int(I#), Int#)
import qualified Stepladder.Internal.DocumentStream as D
import qualified Stepladder.Internal.EventDecoder as E
import qualified Stepladder.Internal.Incremental as I
#ifdef NO_INPUT_COPY
import qualified Stepladder.Internal.WholeLexer as Whole
#endif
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
  Awaiting :: {-# UNPACK #-} !Int64 -> Construction s tag c
  Reading :: E.Suspension s () -> Construction s tag c
  -- Keep the function and its argument, not an underapplied state action.
  -- Application and all its effects still happen only at EndRecord.
  RecordDone :: (a -> STE E.DecodeError s ()) -> !a -> Construction s tag c
  Ready :: {-# UNPACK #-} !Int64 -> !(tag a) -> !a -> Construction s tag c
  Between :: {-# UNPACK #-} !Int64 -> !(R.Step s c) -> Construction s tag c

-- Private roots share the decoder's STE lifetime. No snapshots or mutable
-- construction state escape; completed entities still go through the fold.
data Build s tag c b = Build
  !(MutVar s (Construction s tag c)) !(MutVar s HeaderState) !(MutVar s b)
#ifdef RECORD_EVENTS
  !(MutVar s (Bool, Bool, B.ByteString))
#endif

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
      (forall s r. B.ByteString -> STE E.DecodeError s r
        -> (forall a. tag a -> STE E.DecodeError s r) -> STE E.DecodeError s r)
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
      (forall s r. B.ByteString -> STE E.DecodeError s r
        -> (forall a. tag a -> STE E.DecodeError s r) -> STE E.DecodeError s r)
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
      (forall s r. B.ByteString -> STE E.DecodeError s r
        -> (forall a. tag a -> STE E.DecodeError s r) -> STE E.DecodeError s r)
  -> (forall s a. tag a -> E.Decoder s a)
  -> (forall s. R.Records s c)
  -> (forall a. b -> Int64 -> tag a -> a -> b)
  -> (b -> Int64 -> c -> b)
  -> b -> [B.ByteString] -> Either E.DecodeError (H.Header, b)
#ifdef POOLED_STRINGS
foldExchangeWithRecords lookupEntity decode records consume consumeComplex initial chunks =
  handleSTE id (foldExchangeWithRecordsIn lookupEntity decode records consume consumeComplex initial chunks)

-- Same fold within the caller's STE lifetime. No extra mode or environment is
-- added to the decoder, Build record, numeric paths or suspension handoffs.
foldExchangeWithRecordsIn
  :: forall s tag c b.
      (forall r. B.ByteString -> STE E.DecodeError s r
        -> (forall a. tag a -> STE E.DecodeError s r) -> STE E.DecodeError s r)
  -> (forall a. tag a -> E.Decoder s a)
  -> R.Records s c
  -> (forall a. b -> Int64 -> tag a -> a -> b)
  -> (b -> Int64 -> c -> b)
  -> b -> [B.ByteString] -> STE E.DecodeError s (H.Header, b)
foldExchangeWithRecordsIn lookupEntity decode records consume consumeComplex initial chunks = do
#else
foldExchangeWithRecords lookupEntity decode records consume consumeComplex initial chunks = handleSTE id $ do
#endif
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
#ifdef NO_INPUT_COPY
  -- The measured entry has exactly one mmap-backed input. Joining chunks is
  -- only the adapter for existing chunk-partition correctness tests/callers.
  let bytes = case chunks of [single] -> single; _ -> B.concat chunks
  document <- Whole.scanSpansM# token live D.initial bytes >>= checked
#else
  (lexer, state) <- foldM (chunk live) (I.initial, D.initial) chunks
  document <- I.finishSpansM# token live state lexer >>= checked
#endif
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

    chunk :: Build s tag c b -> (I.Lexer, D.Document) -> B.ByteString
          -> STE E.DecodeError s (I.Lexer, D.Document)
    chunk live (lexer, state) bytes = I.feedSpansM# token live state lexer bytes >>= checked

    -- Eliminate the unboxed transition here so the two handlers are known
    -- and saturated, including the STE state argument. No generic unit state.
    token :: (# Build s tag c b, D.Document, Int, B.ByteString, Int#, Int# #)
          -> STE E.DecodeError s D.Document
    token (# live@(Build root _ _
#ifdef RECORD_EVENTS
                      _
#endif
                     ), document, offset, bytes, begin, count #) =
      case D.recognize document offset bytes (I# begin) (I# count) of
        D.Rejected err -> throwSTE (E.Expected (show err))
        D.Advanced next -> pure next
        D.Emitted item next -> event live item >> pure next
        D.ParameterEmitted item next -> parameter root item >> pure next
        D.RecordClosed item next ->
          parameter root item >> event live D.EndRecord >> pure next

    parameter :: MutVar s (Construction s tag c) -> S.Event -> STE E.DecodeError s ()
    parameter root item = do
      construction <- readMutVar root
      case construction of
        Reading suspended -> E.resume (# suspended, item #)
        _ -> throwSTE (E.Expected "active constructor before parameter")

#ifdef POOLED_STRINGS
    event :: Build s tag c b -> D.Event -> STE E.DecodeError s ()
#else
    event :: forall s. Build s tag c b -> D.Event -> STE E.DecodeError s ()
#endif
    event (Build constructionRoot headerRoot resultRoot
#ifdef RECORD_EVENTS
      traceRoot
#endif
      ) item = do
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
            {-# SCC "start_typed_decoder" #-}
              begin (decode tag) (\ !value -> writeMutVar constructionRoot (Ready identity tag value))
          _ -> bad "entity identity before record"
        D.Parameter itemParameter -> parameter constructionRoot itemParameter
        D.EndRecord -> case construction of
          RecordDone complete value -> STE $ \state -> unSTE (complete value) state
          Reading _ -> bad "remaining fields or closing event"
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
        keep !next = writeMutVar constructionRoot next
        begin :: E.Decoder s a -> (a -> STE E.DecodeError s ()) -> STE E.DecodeError s ()
        begin decoder complete = E.run decoder
          (\resume -> writeMutVar constructionRoot (Reading resume))
          (\value -> STE $ \state -> case value of
            !ready -> unSTE (writeMutVar constructionRoot (RecordDone complete ready)) state)
        beginComponent identity name pending = R.matchRecord name pending $ \arguments next -> do
          begin arguments $ \ !value -> do
            following <- next value
            writeMutVar constructionRoot (Between identity following)
        beginHeader :: E.Decoder s a -> (a -> HeaderState) -> STE E.DecodeError s ()
        beginHeader decoder complete = do
          begin decoder $ \ !value -> do
            let !metadata = complete value
            writeMutVar headerRoot metadata
            writeMutVar constructionRoot Outside
