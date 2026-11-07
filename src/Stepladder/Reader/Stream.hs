{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Full exchange-document construction from the accessor-path event stream.
-- Completed children become document-local Core handles immediately. No recursive
-- surface AST or whole-file token tape is constructed.
module Stepladder.Reader.Stream
  ( StreamError, LoadFailure(..), readCoreChunks, readCoreHandle, readCoreFrom ) where

import Control.Monad (foldM)
import Control.Monad.STE (STE, handleSTE, throwSTE)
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
data Construction = Construction
  { tables :: !C.Build
  , headers :: ![C.RecordId]
  , sections :: ![(Maybe [C.ValueId], [C.Binding])]
  , parameters :: !(Maybe [C.ValueId])
  , bindings :: ![C.Binding]
  , identity :: !Label
  , records :: ![C.RecordId]
  , target :: !Target
  , children :: ![C.ValueId]
  , parent :: !Parent
  }
data Reader = Reader !I.Lexer !D.Document !Construction

initial :: Reader
initial = Reader I.initial D.initial
  (Construction C.emptyBuild [] [] Nothing [] (SmallLabel 0) [] NoTarget [] Arguments)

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
feed (Reader lexer document construction) chunk = do
  result <- I.feedSpansM token (document, construction) lexer chunk
  (next, (framing, built)) <- either (throwSTE . LexicalFailure) pure result
  pure (Reader next framing built)

finish :: Reader -> STE StreamError s C.Core
finish (Reader lexer document construction) = do
  result <- I.finishSpansM token (document, construction) lexer
  (framing, built) <- either (throwSTE . LexicalFailure) pure result
  either (throwSTE . StructureFailure) pure (D.finish 0 framing)
  case N.nonEmpty (reverse (sections built)) of
    Nothing -> throwSTE (ValueFailure "missing DATA section")
    Just completed -> pure (C.assembleCore (tables built) (reverse (headers built)) completed)

token :: (D.Document, Construction) -> Int -> B.ByteString -> Int -> Int
      -> STE StreamError s (D.Document, Construction)
token (document, construction) offset buffer start count =
  D.stepWith (throwSTE . StructureFailure) (\next !built -> pure (next, built))
    event construction document offset buffer start count
{-# INLINE token #-}

-- Keep table construction and its consumer in one continuation. Returning a
-- pair here materializes an intermediate state before the consumer updates it.
build :: C.Builder s a -> Construction
      -> (a -> Construction -> STE StreamError s r) -> STE StreamError s r
build action state success = C.runBuilderWith action (tables state) $ \value updated ->
  success value (state { tables = updated })
{-# INLINE build #-}

name :: B.ByteString -> Construction
     -> (C.Symbol -> Construction -> STE StreamError s r) -> STE StreamError s r
name spelling state success = build (C.storeName (T.decodeLatin1 spelling)) state success
{-# INLINE name #-}

positive :: Label -> Bool
positive (SmallLabel n) = n > 0
positive (LargeLabel n) = n > 0
{-# INLINE positive #-}

event :: Construction -> D.Event -> STE StreamError s Construction
event state item = case item of
  D.BeginData -> done state { parameters = Nothing, bindings = [] }
  D.BeginDataParameters -> done state { target = SectionParameters, children = [], parent = Arguments }
  D.EndData -> done state
    { sections = (parameters state, reverse (bindings state)) : sections state, bindings = [] }
  D.BeginEntityLabel label
    | positive label -> done state { identity = label, records = [] }
    | otherwise -> throwSTE (ValueFailure "positive entity identity")
  D.EndEntity -> case N.nonEmpty (reverse (records state)) of
    Nothing -> throwSTE (ValueFailure "empty entity")
    Just components -> build (C.storeEntityLabel (identity state) components) state $ \binding updated ->
      done updated { bindings = binding : bindings updated, records = [] }
  D.BeginRecord kind spelling -> name spelling state $ \symbol updated ->
    done updated { target = Record kind symbol, children = [], parent = Arguments }
  D.EndRecord -> case target state of
    Record kind symbol -> build (C.storeRecordIds symbol (reverse (children state))) state $ \record updated ->
      done $ case kind of
        D.HeaderRecord -> updated { headers = record : headers updated, target = NoTarget, children = [] }
        _ -> updated { records = record : records updated, target = NoTarget, children = [] }
    _ -> throwSTE (ValueFailure "record target missing")
  D.Parameter parameter -> case parameter of
    S.Atom _ _ buffer start count ->
      decodeScalarWith (throwSTE . ValueFailure)
        (fmap (\action -> build action state $ \value updated ->
          done updated { children = value : children updated }) C.coreScalarCases)
        (B.take count (B.drop start buffer))
    S.OpenAggregate _ _ -> done state { children = [], parent = Aggregate (children state) (parent state) }
    S.CloseAggregate _ _ _ -> case parent state of
      Aggregate siblings outer -> build (C.storeAggregate (reverse (children state))) state $ \value updated ->
        done updated { children = value : siblings, parent = outer }
      _ -> throwSTE (ValueFailure "aggregate parent missing")
    S.OpenTyped _ _ spelling -> name spelling state $ \symbol updated ->
      done updated { children = [], parent = Typed symbol (children state) (parent state) }
    S.CloseTyped _ _ -> case (parent state, children state) of
      (Typed symbol siblings outer, [child]) -> build (C.storeTyped symbol child) state $ \value updated ->
        done updated { children = value : siblings, parent = outer }
      _ -> throwSTE (ValueFailure "typed parameter arity")
    S.EndArguments _ -> case target state of
      SectionParameters -> done state { parameters = Just (reverse (children state)), target = NoTarget, children = [] }
      _ -> done state
  D.EndDocument -> done state
  where
    -- Demand the new state before crossing the builder continuation boundary.
    -- Otherwise each scalar returns a thunk capturing the construction roots.
    done !next = pure next
{-# INLINE event #-}
