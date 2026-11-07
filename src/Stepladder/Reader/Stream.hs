{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
-- Author: Carter Schonwald
-- Full exchange-document construction from the accessor-path event stream.
-- Completed children become document-local Core handles immediately. No recursive
-- surface AST or whole-file token tape is constructed.
module Stepladder.Reader.Stream
  ( StreamError, LoadFailure(..), readCoreChunks, readCoreHandle, readCoreFrom ) where

import Control.Monad (foldM)
import Control.Monad.STE (STE, handleSTE, throwSTE)
import Data.Functor.Identity (Identity(..))
import Data.Primitive.MutVar
import Stepladder.Internal.Diagnostic (LoadFailure(..))
import qualified Data.ByteString as B
import qualified Data.List.NonEmpty as N
import qualified Data.Text.Encoding as T
import qualified Stepladder.Internal.Core as C
import qualified Stepladder.Internal.DocumentStream as D
import qualified Stepladder.Internal.Incremental as I
import qualified Stepladder.Internal.Structure as S
import Stepladder.Internal.Scalar.Decode (decodeScalarWith)
import Stepladder.Internal.Label (Label(..))
import System.IO (Handle)

type StreamError = LoadFailure

-- Parents contain completed child handles, never recursively expanded values.
data Parent = Arguments | Aggregate ![C.ValueId] !Parent
            | Typed !C.Symbol ![C.ValueId] !Parent
data Target = NoTarget | SectionParameters | Record !D.RecordKind !C.Symbol
-- One record shape, two storage interpretations. Identity holds a persistent
-- chunk snapshot; MutVar holds independently writable fields in the STE region.
-- Writing one field must not rebuild a record containing all the other roots.
data Construction f = Construction
  { tables :: !(f C.Build)
  , headers :: !(f [C.RecordId])
  , sections :: !(f [(Maybe [C.ValueId], [C.Binding])])
  , parameters :: !(f (Maybe [C.ValueId]))
  , bindings :: !(f [C.Binding])
  , identity :: !(f Label)
  , records :: !(f [C.RecordId])
  , target :: !(f Target)
  , children :: !(f [C.ValueId])
  , parent :: !(f Parent)
  }

traverseConstruction :: Applicative m
                     => (forall a. f a -> m (g a))
                     -> Construction f -> m (Construction g)
traverseConstruction field source = Construction
  <$> field (tables source) <*> field (headers source) <*> field (sections source)
  <*> field (parameters source) <*> field (bindings source) <*> field (identity source)
  <*> field (records source) <*> field (target source) <*> field (children source)
  <*> field (parent source)
{-# INLINE traverseConstruction #-}

thawConstruction :: Construction Identity -> STE StreamError s (Construction (MutVar s))
thawConstruction = traverseConstruction (newMutVar . runIdentity)

snapshotConstruction :: Construction (MutVar s) -> STE StreamError s (Construction Identity)
snapshotConstruction = traverseConstruction (fmap Identity . readMutVar)

-- Store evaluated roots, never suspended updates retaining old state. Lists and
-- occurrence tables remain persistent and can be shared by chunk snapshots.
write :: MutVar s a -> a -> STE StreamError s ()
write slot !value = writeMutVar slot value
{-# INLINE write #-}

modify :: MutVar s a -> (a -> a) -> STE StreamError s ()
modify slot update = readMutVar slot >>= write slot . update
{-# INLINE modify #-}

data Reader = Reader !I.Lexer !D.Document !(Construction Identity)

initial :: Reader
initial = Reader I.initial D.initial
  (Construction (pure C.emptyBuild) (pure []) (pure []) (pure Nothing) (pure [])
    (pure (SmallLabel 0)) (pure []) (pure NoTarget) (pure []) (pure Arguments))

-- | Empty chunks are harmless; only exhausting the input signals EOF.
readCoreChunks :: [B.ByteString] -> Either StreamError C.Core
readCoreChunks chunks = handleSTE id (foldM feed initial chunks >>= finish)

-- | Read from the current handle position. Retains the complete shared Core,
-- but only bounded input chunks and unfinished lexical tokens during parsing.
readCoreHandle :: Handle -> IO (Either StreamError C.Core)
readCoreHandle handle = readCoreFrom $ do
  bytes <- B.hGetSome handle 65536
  pure (if B.null bytes then Nothing else Just bytes)

-- | Obtain chunks on demand. Nothing means EOF; empty chunks are harmless.
-- Input acquisition and its buffering policy belong to the caller.
readCoreFrom :: IO (Maybe B.ByteString) -> IO (Either StreamError C.Core)
readCoreFrom nextChunk = loop initial
  where
    loop !reader = do
      incoming <- nextChunk
      case incoming of
        Nothing -> pure (handleSTE id (finish reader))
        Just chunk -> case handleSTE id (feed reader chunk) of
          Left failure -> pure (Left failure)
          Right next -> loop next

feed :: Reader -> B.ByteString -> STE StreamError s Reader
feed reader chunk | B.null chunk = pure reader
feed (Reader lexer document construction) chunk = do
  live <- thawConstruction construction
  result <- I.feedSpansM (token live) document lexer chunk
  (next, framing) <- either (throwSTE . LexicalFailure) pure result
  built <- snapshotConstruction live
  pure (Reader next framing built)

finish :: Reader -> STE StreamError s C.Core
finish (Reader lexer document construction) = do
  live <- thawConstruction construction
  result <- I.finishSpansM (token live) document lexer
  framing <- either (throwSTE . LexicalFailure) pure result
  either (throwSTE . StructureFailure) pure (D.finish 0 framing)
  completedSections <- readMutVar (sections live)
  completedTables <- readMutVar (tables live)
  completedHeaders <- readMutVar (headers live)
  case N.nonEmpty (reverse completedSections) of
    Nothing -> throwSTE (ValueFailure "missing DATA section")
    Just completed -> pure (C.assembleCore completedTables (reverse completedHeaders) completed)

token :: Construction (MutVar s) -> D.Document -> Int -> B.ByteString -> Int -> Int
      -> STE StreamError s D.Document
token construction document offset buffer start count =
  D.stepWith (throwSTE . StructureFailure) (\ !next () -> pure next)
    (\() -> event construction) () document offset buffer start count
{-# INLINE token #-}

-- Keep table construction and its consumer in one continuation. Returning a
-- pair here materializes an intermediate state before the consumer updates it.
build :: C.Builder s a -> Construction (MutVar s)
      -> (a -> STE StreamError s r) -> STE StreamError s r
build action state success = do
  previous <- readMutVar (tables state)
  C.runBuilderWith action previous $ \value updated -> do
    write (tables state) updated
    success value
{-# INLINE build #-}

name :: B.ByteString -> Construction (MutVar s)
     -> (C.Symbol -> STE StreamError s r) -> STE StreamError s r
name spelling state success = build (C.storeName (T.decodeLatin1 spelling)) state success
{-# INLINE name #-}

positive :: Label -> Bool
positive (SmallLabel n) = n > 0
positive (LargeLabel n) = n > 0
{-# INLINE positive #-}

event :: Construction (MutVar s) -> D.Event -> STE StreamError s ()
event state item = case item of
  D.BeginData -> write (parameters state) Nothing >> write (bindings state) []
  D.BeginDataParameters -> startArguments SectionParameters
  D.EndData -> do
    sectionParameters <- readMutVar (parameters state)
    sectionBindings <- readMutVar (bindings state)
    modify (sections state) ((sectionParameters, reverse sectionBindings) :)
    write (bindings state) []
  D.BeginEntityLabel label
    | positive label -> write (identity state) label >> write (records state) []
    | otherwise -> throwSTE (ValueFailure "positive entity identity")
  D.EndEntity -> do
    componentsReversed <- readMutVar (records state)
    label <- readMutVar (identity state)
    case N.nonEmpty (reverse componentsReversed) of
      Nothing -> throwSTE (ValueFailure "empty entity")
      Just components -> build (C.storeEntityLabel label components) state $ \binding -> do
        modify (bindings state) (binding :)
        write (records state) []
  D.BeginRecord kind spelling -> name spelling state (startArguments . Record kind)
  D.EndRecord -> do
    destination <- readMutVar (target state)
    argumentsReversed <- readMutVar (children state)
    case destination of
      Record kind symbol -> build (C.storeRecordIds symbol (reverse argumentsReversed)) state $ \record -> do
        modify (case kind of D.HeaderRecord -> headers state; _ -> records state) (record :)
        write (target state) NoTarget
        write (children state) []
      _ -> throwSTE (ValueFailure "record target missing")
  D.Parameter parameter -> case parameter of
    S.Atom _ _ buffer start count ->
      decodeScalarWith (throwSTE . ValueFailure)
        (fmap (\action -> build action state $ \value ->
          modify (children state) (value :)) C.coreScalarCases)
        (B.take count (B.drop start buffer))
    S.OpenAggregate _ _ -> descend Aggregate
    S.CloseAggregate _ _ _ -> do
      outer <- readMutVar (parent state)
      elementsReversed <- readMutVar (children state)
      case outer of
        Aggregate siblings enclosing ->
          build (C.storeAggregate (reverse elementsReversed)) state (ascend siblings enclosing)
        _ -> throwSTE (ValueFailure "aggregate parent missing")
    S.OpenTyped _ _ spelling -> name spelling state (descend . Typed)
    S.CloseTyped _ _ -> do
      outer <- readMutVar (parent state)
      arguments <- readMutVar (children state)
      case (outer, arguments) of
        (Typed symbol siblings enclosing, [child]) ->
          build (C.storeTyped symbol child) state (ascend siblings enclosing)
        _ -> throwSTE (ValueFailure "typed parameter arity")
    S.EndArguments _ -> do
      destination <- readMutVar (target state)
      case destination of
        SectionParameters -> do
          argumentsReversed <- readMutVar (children state)
          write (parameters state) (Just (reverse argumentsReversed))
          write (target state) NoTarget
          write (children state) []
        _ -> pure ()
  D.EndDocument -> pure ()
  where
    startArguments destination = do
      write (target state) destination
      write (children state) []
      write (parent state) Arguments
    descend constructor = do
      siblings <- readMutVar (children state)
      enclosing <- readMutVar (parent state)
      write (parent state) (constructor siblings enclosing)
      write (children state) []
    ascend siblings enclosing value = do
      write (children state) (value : siblings)
      write (parent state) enclosing
{-# INLINE event #-}
