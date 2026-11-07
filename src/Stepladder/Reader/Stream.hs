{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE CPP #-}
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
#ifdef SEPARATE_CONSTRUCTION_FIELDS
import Data.Primitive.MutVar
#else
import qualified Data.Struct as Struct
#endif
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
-- The same field types describe immutable snapshots and mutable slot offsets.
data Construction f = Construction
  { headers :: !(f [C.RecordId])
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
  <$> field (headers source) <*> field (sections source)
  <*> field (parameters source) <*> field (bindings source) <*> field (identity source)
  <*> field (records source) <*> field (target source) <*> field (children source)
  <*> field (parent source)
{-# INLINE traverseConstruction #-}

-- A selector works for any interpretation of the field types. Storage changes
-- below do not duplicate the event consumer or its snapshot semantics.
type Select a = forall f. Construction f -> f a

#ifdef SEPARATE_CONSTRUCTION_FIELDS
data Live s = Live !(C.MutableBuild s) !(Construction (MutVar s))

thawConstruction :: C.Build -> Construction Identity -> STE StreamError s (Live s)
thawConstruction tables source = Live <$> C.thawBuild tables
  <*> traverseConstruction (newMutVar . runIdentity) source

liveTables :: Live s -> STE StreamError s (C.MutableBuild s)
liveTables (Live tables _) = pure tables
{-# INLINE liveTables #-}

snapshotConstruction :: Live s -> STE StreamError s (Construction Identity)
snapshotConstruction (Live _ fields) = traverseConstruction (fmap Identity . readMutVar) fields

readField :: Select a -> Live s -> STE StreamError s a
readField select (Live _ fields) = readMutVar (select fields)
{-# INLINE readField #-}

write :: Select a -> Live s -> a -> STE StreamError s ()
write select (Live _ fields) !value = writeMutVar (select fields) value
{-# INLINE write #-}
#else
-- structs owns the mutable heap representation. This module owns the private
-- field layout and initializes every field before publishing a live builder.
newtype Live s = Live (Struct.Object s)
instance Struct.Struct Live

-- Nested mutable object: store its payload directly, without a lifted wrapper.
tablesSlot :: Struct.Slot Live C.MutableBuild
tablesSlot = Struct.slot 0
{-# INLINE tablesSlot #-}

liveTables :: Live s -> STE StreamError s (C.MutableBuild s)
liveTables = Struct.get tablesSlot
{-# INLINE liveTables #-}

layout :: Construction (Struct.Field Live)
layout = Construction (Struct.field 1) (Struct.field 2)
                      (Struct.field 3) (Struct.field 4) (Struct.field 5)
                      (Struct.field 6) (Struct.field 7) (Struct.field 8) (Struct.field 9)
{-# INLINE layout #-}

thawConstruction :: C.Build -> Construction Identity -> STE StreamError s (Live s)
thawConstruction tables source = do
  -- All slots contain valid GC pointers even during initialization. Nothing
  -- reads the payload until every slot has received its correctly typed value.
  live <- Struct.alloc 10
  mutableTables <- C.thawBuild tables
  Struct.set tablesSlot live mutableTables
  write headers live (runIdentity (headers source))
  write sections live (runIdentity (sections source))
  write parameters live (runIdentity (parameters source))
  write bindings live (runIdentity (bindings source))
  write identity live (runIdentity (identity source))
  write records live (runIdentity (records source))
  write target live (runIdentity (target source))
  write children live (runIdentity (children source))
  write parent live (runIdentity (parent source))
  pure live

snapshotConstruction :: Live s -> STE StreamError s (Construction Identity)
snapshotConstruction live = traverseConstruction (fmap Identity . (`Struct.getField` live)) layout

readField :: Select a -> Live s -> STE StreamError s a
readField select = Struct.getField (select layout)
{-# INLINE readField #-}

-- Store evaluated roots, never suspended updates retaining old state. Lists and
-- occurrence tables remain persistent and can be shared by chunk snapshots.
write :: Select a -> Live s -> a -> STE StreamError s ()
write select live !value = Struct.setField (select layout) live value
{-# INLINE write #-}
#endif

modify :: Select a -> Live s -> (a -> a) -> STE StreamError s ()
modify select live update = readField select live >>= write select live . update
{-# INLINE modify #-}

data Reader = Reader !I.Lexer !D.Document !C.Build !(Construction Identity)

initial :: Reader
initial = Reader I.initial D.initial C.emptyBuild
  (Construction (pure []) (pure []) (pure Nothing) (pure [])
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
feed (Reader lexer document tables construction) chunk = do
  live <- thawConstruction tables construction
  result <- I.feedSpansM (token live) document lexer chunk
  (next, framing) <- either (throwSTE . LexicalFailure) pure result
  built <- snapshotConstruction live
  updatedTables <- liveTables live >>= C.snapshotBuild
  pure (Reader next framing updatedTables built)

finish :: Reader -> STE StreamError s C.Core
finish (Reader lexer document tables construction) = do
  live <- thawConstruction tables construction
  result <- I.finishSpansM (token live) document lexer
  framing <- either (throwSTE . LexicalFailure) pure result
  either (throwSTE . StructureFailure) pure (D.finish 0 framing)
  completedSections <- readField sections live
  completedTables <- liveTables live >>= C.snapshotBuild
  completedHeaders <- readField headers live
  case N.nonEmpty (reverse completedSections) of
    Nothing -> throwSTE (ValueFailure "missing DATA section")
    Just completed -> pure (C.assembleCore completedTables (reverse completedHeaders) completed)

token :: Live s -> D.Document -> Int -> B.ByteString -> Int -> Int
      -> STE StreamError s D.Document
token construction document offset buffer start count =
  D.stepWith (throwSTE . StructureFailure) (\ !next () -> pure next)
    (\() -> event construction) () document offset buffer start count
{-# INLINE token #-}

-- Run against the chunk's live table roots. Only feed/finish snapshot Build.
build :: C.Builder s a -> Live s
      -> (a -> STE StreamError s r) -> STE StreamError s r
build action state success = do
  tables <- liveTables state
  C.runMutableBuilderWith action tables success
{-# INLINE build #-}

-- Specialize the builder and its final consumer together at each scalar case.
-- An anonymous consumer shared by fmap can survive as a function taking an
-- opaque Builder action, allocating a continuation each time it is called.
appendScalar :: Live s -> C.Builder s C.ValueId -> STE StreamError s ()
appendScalar state action =
  build action state $ \value -> modify children state (value :)
{-# INLINE appendScalar #-}

name :: B.ByteString -> Live s
     -> (C.Symbol -> STE StreamError s r) -> STE StreamError s r
name spelling state success = build (C.storeName (T.decodeLatin1 spelling)) state success
{-# INLINE name #-}

positive :: Label -> Bool
positive (SmallLabel n) = n > 0
positive (LargeLabel n) = n > 0
{-# INLINE positive #-}

event :: Live s -> D.Event -> STE StreamError s ()
event state item = case item of
  D.BeginData -> write parameters state Nothing >> write bindings state []
  D.BeginDataParameters -> startArguments SectionParameters
  D.EndData -> do
    sectionParameters <- readField parameters state
    sectionBindings <- readField bindings state
    modify sections state ((sectionParameters, reverse sectionBindings) :)
    write bindings state []
  D.BeginEntityLabel label
    | positive label -> write identity state label >> write records state []
    | otherwise -> throwSTE (ValueFailure "positive entity identity")
  D.EndEntity -> do
    componentsReversed <- readField records state
    label <- readField identity state
    case N.nonEmpty (reverse componentsReversed) of
      Nothing -> throwSTE (ValueFailure "empty entity")
      Just components -> build (C.storeEntityLabel label components) state $ \binding -> do
        modify bindings state (binding :)
        write records state []
  D.BeginRecord kind spelling -> name spelling state (startArguments . Record kind)
  D.EndRecord -> do
    destination <- readField target state
    argumentsReversed <- readField children state
    case destination of
      Record kind symbol -> build (C.storeRecordIds symbol (reverse argumentsReversed)) state $ \record -> do
        modify (case kind of D.HeaderRecord -> headers; _ -> records) state (record :)
        write target state NoTarget
        write children state []
      _ -> throwSTE (ValueFailure "record target missing")
  D.Parameter parameter -> case parameter of
    S.Atom _ _ buffer start count ->
      decodeScalarWith (throwSTE . ValueFailure)
        (fmap (appendScalar state) C.coreScalarCases)
        (B.take count (B.drop start buffer))
    S.OpenAggregate _ _ -> descend Aggregate
    S.CloseAggregate _ _ _ -> do
      outer <- readField parent state
      elementsReversed <- readField children state
      case outer of
        Aggregate siblings enclosing ->
          build (C.storeAggregate (reverse elementsReversed)) state (ascend siblings enclosing)
        _ -> throwSTE (ValueFailure "aggregate parent missing")
    S.OpenTyped _ _ spelling -> name spelling state (descend . Typed)
    S.CloseTyped _ _ -> do
      outer <- readField parent state
      arguments <- readField children state
      case (outer, arguments) of
        (Typed symbol siblings enclosing, [child]) ->
          build (C.storeTyped symbol child) state (ascend siblings enclosing)
        _ -> throwSTE (ValueFailure "typed parameter arity")
    S.EndArguments _ -> do
      destination <- readField target state
      case destination of
        SectionParameters -> do
          argumentsReversed <- readField children state
          write parameters state (Just (reverse argumentsReversed))
          write target state NoTarget
          write children state []
        _ -> pure ()
  D.EndDocument -> pure ()
  where
    startArguments destination = do
      write target state destination
      write children state []
      write parent state Arguments
    descend constructor = do
      siblings <- readField children state
      enclosing <- readField parent state
      write parent state (constructor siblings enclosing)
      write children state []
    ascend siblings enclosing value = do
      write children state (value : siblings)
      write parent state enclosing
{-# INLINE event #-}
