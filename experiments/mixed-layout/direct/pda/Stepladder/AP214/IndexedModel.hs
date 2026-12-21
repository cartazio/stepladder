{-# LANGUAGE BangPatterns, MagicHash, OverloadedStrings, UnliftedDatatypes #-}
module Stepladder.AP214.IndexedModel (Model, readBytes, encode) where

import Control.Monad (unless)
import Control.Monad.STE (handleSTE, throwSTE)
import Control.Monad.Trans.Class (lift)
import Control.Monad.Trans.State.Strict (get, runStateT)
import qualified Data.ByteString as B
import qualified Data.ByteString.Unsafe as B
import Data.Int (Int64)
import qualified Data.Map.Strict as Map
import qualified Data.Primitive.SmallArray as S
import GHC.Exts (Int(I#))
import qualified Stepladder.AP214.IndexedBuild as Build
import qualified Stepladder.AP214.Wip as W
import qualified Stepladder.AP214.Model as Native
import Stepladder.AP214.Model (Model, encode)
import qualified Stepladder.Internal.PDA.Build as R
import qualified Stepladder.Internal.PDA.Spans as Span
import qualified Stepladder.Internal.Scalar.Decode as Scalar
import qualified StructuralTree as T

data Framed = Framed
  { recordName :: !B.ByteString, recordNode :: R.Node
  , afterRecord :: T.Offset, remainingGroups :: T.Groups }

data SourceId = SourceId { sourceId :: {-# UNPACK #-} !Int64, afterId :: T.Offset }

data PendingRecord
  = Simple { pendingEntity :: !Build.PendingEntity }
  | Complex { pendingComponents :: !(S.SmallArray Build.PendingComponent) }

data EntityBatch = EntityBatch
  { batchCount :: !Int, completed :: !(Map.Map Int64 PendingRecord)
  , pendingEntries :: ![(Int64, PendingRecord)] }

-- The structural pass conses siblings backwards. Reverse only the sibling
-- spine when entering a sequence; nested child spines are shared unchanged.
-- This is independent of the virtual copy-span stack, which is never reversed.
forward :: T.Groups -> T.Groups
forward groups = go groups T.NoGroups
  where
    go T.NoGroups result = result
    go (T.Group open close count commas children rest) result =
      go rest (T.Group open close count commas children result)

invalid :: Int -> String -> R.Build s a
invalid at expected = lift (throwSTE (R.BuildError at [] expected))

skip :: Int -> R.Build s Int
skip at = do
  state <- get
  let bytes = R.source state
  either (lift . throwSTE) pure (R.skipTrivia bytes (B.length bytes) at)

-- Special tokens such as ENDSEC; require adjacency except for physical
-- controls, as in the existing lexical reader. Whitespace/comments are skipped
-- before the token, never between its constituent characters.
expect :: B.ByteString -> Int -> R.Build s Int
expect spelling at = do
  state <- get
  start <- skip at
  let bytes = R.source state
      !size = B.length bytes
      logical !p | p < size && R.physical (B.unsafeIndex bytes p) = logical (p + 1)
                 | otherwise = p
      match !index !position
        | index == B.length spelling = pure position
        | p == size || B.unsafeIndex bytes p /= B.unsafeIndex spelling index = invalid p (show spelling)
        | otherwise = match (index + 1) (p + 1)
        where !p = logical position
  match 0 start

nameAt :: Int -> R.Build s (B.ByteString, Int)
nameAt at = do
  state <- get
  first <- skip at
  let bytes = R.source state
      !size = B.length bytes
      byte = B.unsafeIndex bytes
      upper c = c >= 65 && c <= 90 || c == 95
      logical !p | p < size && R.physical (byte p) = logical (p + 1)
                 | otherwise = p
      start = if first < size && byte first == 33 then logical (first + 1) else first
      end !position
        | p < size && (upper (byte p) || byte p >= 48 && byte p <= 57) = end (p + 1)
        | otherwise = position
        where !p = logical position
  unless (start < size && upper (byte start)) (invalid first "record name")
  let !after = end (start + 1)
      spelling = B.take (after - first) (B.drop first bytes)
      !label = if B.any R.physical spelling then B.filter (not . R.physical) spelling else spelling
  pure (label, after)

framed :: R.Path -> Int -> T.Groups -> R.Build s Framed
framed here at groups = case groups of
  T.NoGroups -> invalid at "record argument group"
  T.Group open close _ _ _ rest -> do
    (label, afterName) <- nameAt at
    opening <- skip afterName
    unless (opening == I# (T.offset# open)) (invalid opening "record opening parenthesis")
    let !node = R.groupNode here groups
    case I# (T.offset# close) + 1 of
      I# after -> pure Framed
        { recordName = label, recordNode = node
        , afterRecord = T.Offset after, remainingGroups = rest }

headerRecord :: B.ByteString -> Int -> T.Groups -> R.Build s Framed
headerRecord name at groups = do
  value <- framed R.Root at groups
  unless (recordName value == name) (invalid at (show name))
  pure value

identity :: Int -> R.Build s SourceId
identity at = do
  first <- skip at
  afterHash <- expect "#" first
  state <- get
  let bytes = R.source state
      !size = B.length bytes
      digits !position
        | position < size && R.physical (B.unsafeIndex bytes position) = digits (position + 1)
        | position < size && B.unsafeIndex bytes position >= 48 && B.unsafeIndex bytes position <= 57 = digits (position + 1)
        | otherwise = position
      !after = digits afterHash
      source = B.take (after - first) (B.drop first bytes)
      !logical = if B.any R.physical source then B.filter (not . R.physical) source else source
  case after of
    I# position -> Scalar.decodeReference64With (invalid first "positive source identity within Int64")
      (\ !value -> pure (SourceId value (T.Offset position))) logical

complex :: R.Path -> T.Groups -> R.Build s PendingRecord
complex here outer = case outer of
  T.NoGroups -> invalid 0 "complex entity group"
  T.Group open close _ separators children _ -> case separators of
    T.Position {} -> invalid (I# (T.offset# open)) "adjacent components, not comma-separated fields"
    T.NoPositions -> do
      let countChildren !n T.NoGroups = n
          countChildren !n (T.Group _ _ _ _ _ rest) = countChildren (n + 1) rest
          !count = countChildren 0 children
      unless (count > 0) (invalid (I# (T.offset# open)) "nonempty external components")
      target <- lift (S.newSmallArray count (error "unwritten component"))
      let fill !index !at !previous groups = case groups of
            T.NoGroups -> do
              after <- skip at
              unless (after == I# (T.offset# close)) (invalid after "end of external components")
              !values <- lift (S.unsafeFreezeSmallArray target)
              pure (Complex values)
            T.Group {} -> do
              component <- framed here at groups
              let !label = recordName component
              unless (B.null previous || previous < label) (invalid at "ordered unique components")
              !value <- Build.buildComponent label (recordNode component)
              lift (S.writeSmallArray target index value)
              fill (index + 1) (I# (T.offset# (afterRecord component))) label (remainingGroups component)
      fill 0 (I# (T.offset# open) + 1) B.empty (forward children)

collect :: EntityBatch -> Int64 -> PendingRecord -> EntityBatch
collect (EntityBatch count entities pending) !key !value =
  let !entry = (key, value)
      !entries = entry : pending
  in if count == 255 then EntityBatch 0 (merge entries entities) []
     else EntityBatch (count + 1) entities entries

merge :: [(Int64, PendingRecord)] -> Map.Map Int64 PendingRecord -> Map.Map Int64 PendingRecord
merge entries entities = Map.union (Map.fromList (reverse entries)) entities

exchange :: T.Groups -> R.Build s (W.WipHeader, Map.Map Int64 PendingRecord)
exchange roots = do
  start <- expect "ISO-10303-21;" 0 >>= expect "HEADER;"
  description <- headerRecord "FILE_DESCRIPTION" start roots
  !d <- Build.buildFileDescription (recordNode description)
  next <- expect ";" (I# (T.offset# (afterRecord description)))
  file <- headerRecord "FILE_NAME" next (remainingGroups description)
  !f <- Build.buildFileName (recordNode file)
  following <- expect ";" (I# (T.offset# (afterRecord file)))
  schema <- headerRecord "FILE_SCHEMA" following (remainingGroups file)
  !s <- Build.buildFileSchema (recordNode schema)
  dataStart <- expect ";" (I# (T.offset# (afterRecord schema))) >>= expect "ENDSEC;" >>= expect "DATA" >>= expect ";"
  !entities <- section dataStart (remainingGroups schema) (EntityBatch 0 Map.empty [])
  let !header = W.WipHeader d f s
  pure (header, entities)
  where
    section !at groups !batch = do
      state <- get
      first <- skip at
      let bytes = R.source state
      if first < B.length bytes && B.unsafeIndex bytes first == 35 then do
        SourceId key afterId <- identity first
        begin <- expect "=" (I# (T.offset# afterId)) >>= skip
        case groups of
          T.NoGroups -> invalid begin "entity argument group"
          T.Group open close _ _ _ rest -> do
            (!value, !after) <- if begin == I# (T.offset# open)
              then do
                !value <- complex R.Root groups
                pure (value, I# (T.offset# close) + 1)
              else do
                record <- framed R.Root begin groups
                !entity <- Build.buildEntity (recordName record) (recordNode record)
                pure (Simple entity, I# (T.offset# (afterRecord record)))
            next <- expect ";" after
            section next rest (collect batch key value)
      else do
        next <- expect "ENDSEC;" first >>= skip
        if next < B.length bytes && B.unsafeIndex bytes next == 68 then
          expect "DATA" next >>= expect ";" >>= \following -> section following groups batch
        else do
          end <- expect "END-ISO-10303-21;" next >>= skip
          unless (end == B.length bytes) (invalid end "end of exchange")
          case groups of
            T.Group {} -> invalid end "all structural groups consumed"
            T.NoGroups -> case batch of EntityBatch _ entities pending -> pure (merge pending entities)

renderRecord :: Span.RenderedStrings -> PendingRecord -> Native.Entity
renderRecord strings (Simple entity) = Build.renderEntity strings entity
renderRecord strings (Complex components) = Native.external $ S.runSmallArray $ do
  let !count = S.sizeofSmallArray components
  target <- S.newSmallArray count (error "unwritten rendered component")
  let fill !index
        | index == count = pure target
        | otherwise = do
            let !value = Build.renderComponent strings (S.indexSmallArray components index)
            S.writeSmallArray target index value
            fill (index + 1)
  fill 0

readBytes :: B.ByteString -> Either R.BuildError Model
readBytes bytes = do
  tree <- either (\(T.ScanError at why) -> Left (R.BuildError at [] why)) Right (T.scan bytes)
  handleSTE id $ do
    ((!header, !pending), !final) <- runStateT (exchange (forward (T.rootGroups tree)))
      R.BuildState { R.source = bytes, R.destination = Span.DestinationOffset 0#, R.spans = Span.NoSpans }
    !strings <- Span.materialize bytes (R.destination final) (R.spans final)
    let !renderedHeader = W.renderHeader strings header
        !entities = Map.map (renderRecord strings) pending
    pure (renderedHeader, entities)
