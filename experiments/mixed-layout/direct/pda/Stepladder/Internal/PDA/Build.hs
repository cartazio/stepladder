{-# LANGUAGE BangPatterns, DataKinds, MagicHash, StandaloneKindSignatures #-}
{-# LANGUAGE UnliftedDatatypes, UnliftedNewtypes, UnboxedTuples, UnboxedSums #-}
{-# LANGUAGE OverloadedStrings, RankNTypes #-}
module Stepladder.Internal.PDA.Build where

import Control.Monad (unless)
import Control.Monad.STE (STE, throwSTE, handleSTE)
import Control.Monad.Trans.Class (lift)
import Control.Monad.Trans.State.Strict (StateT(..), get, runStateT)
import qualified Data.ByteString as B
import qualified Data.ByteString.Unsafe as B
import qualified Data.Primitive.SmallArray as S
import Data.Int (Int64)
import Data.Word (Word8)
import GHC.Exts (Int(I#), UnliftedType)
import qualified Stepladder.Internal.Decimal as Decimal
import qualified Stepladder.Internal.Scalar.Decode as Scalar
import qualified Stepladder.Model.Types as M
import qualified Stepladder.Internal.PDA.Spans as Span
import qualified StructuralTree as T
import StructuralIndex (quoted, comment)

-- Paths are data only. There is no constructor resumption or parser action in
-- this stack. Nodes carry their enclosing path across ordinary recursive calls.
type Path :: UnliftedType
data Path = Root
          | Field { fieldLabel :: !String, fieldIndex :: T.Count, enclosing :: Path }
          | Element { elementIndex :: T.Count, enclosing :: Path }

type Node :: UnliftedType
data Node = Node
  { begin :: T.Offset, end :: T.Offset, nested :: T.Groups, accessors :: Path }

data BuildState = BuildState
  { source :: !B.ByteString
  , destination :: Span.DestinationOffset
  , spans :: Span.SpanStack }

data BuildError = BuildError
  { errorOffset :: !Int, errorPath :: ![String], expected :: !String }
  deriving (Eq, Show)

type Build s a = StateT BuildState (STE BuildError s) a

path :: Path -> [String]
path stack = reverse (go stack)
  where
    go Root = []
    go (Field name _ parent) = name : go parent
    go (Element index parent) = ("[" ++ show (I# (T.count# index)) ++ "]") : go parent

failure :: Node -> String -> Build s a
failure node message = lift $ throwSTE (diagnostic node message)

diagnostic :: Node -> String -> BuildError
diagnostic node message = BuildError (I# (T.offset# (begin node))) (path (accessors node)) message

groupNode :: Path -> T.Groups -> Node
groupNode here groups@(T.Group open close _ _ _ _) = case I# (T.offset# close) + 1 of
  I# stop -> Node open (T.Offset stop) groups here
groupNode _ T.NoGroups = error "groupNode: empty structural sequence"

-- Only groups in this bounded field are candidates. The shared tail can include
-- earlier siblings; bounds exclude them without a lookup table or copied tree.
groupOf :: Node -> T.Groups
groupOf node = find (nested node)
  where
    find T.NoGroups = T.NoGroups
    find group@(T.Group open close _ _ _ rest)
      | I# (T.offset# close) >= I# (T.offset# (end node)) = find rest
      | I# (T.offset# open) < I# (T.offset# (begin node)) = T.NoGroups
      | otherwise = group

fieldAt :: String -> Int -> Node -> Node
fieldAt label index node = case groupOf node of
  group@(T.Group _ _ _ _ children _) -> case T.fieldBounds index group of
    (# first, last #) -> case index of
      I# i -> Node (T.Offset first) (T.Offset last) children
        (Field { fieldLabel = label, fieldIndex = T.Count i, enclosing = accessors node })
  T.NoGroups -> error "fieldAt: arguments must be checked before field selection"

physical :: Word8 -> Bool
physical c = c < 32 || c == 127

-- Skip trivia in the original mapping. Physical controls disappear before
-- lexical interpretation; print controls disappear only in trivia/string states.
skipTrivia :: B.ByteString -> Int -> Int -> Either BuildError Int
skipTrivia bytes limit = go
  where
    byte = B.unsafeIndex bytes
    logical !p | p < limit && physical (byte p) = logical (p + 1)
               | otherwise = p
    go !position
      | p == limit = Right p
      | byte p == 32 = go (p + 1)
      | byte p == 47 && q < limit && byte q == 42 =
          case comment bytes limit p (q + 1) of
            (# T.ScanError at message | #) -> Left (BuildError at [] message)
            (# | after #) -> go (I# after)
      | byte p == 92 && q < limit && (byte q == 78 || byte q == 70)
          && r < limit && byte r == 92 = go (r + 1)
      | otherwise = Right p
      where !p = logical position; q = logical (p + 1); r = logical (q + 1)

trivia :: Node -> Int -> Build s Int
trivia node at = do
  state <- get
  case skipTrivia (source state) (I# (T.offset# (end node))) at of
    Left err -> lift (throwSTE err { errorPath = path (accessors node) })
    Right following -> pure following

arguments :: Int -> Node -> Build s ()
arguments count node = case groupOf node of
  T.NoGroups -> failure node "parenthesized arguments"
  T.Group open close fields _ _ _ -> do
    first <- trivia node (I# (T.offset# (begin node)))
    after <- trivia node (I# (T.offset# close) + 1)
    unless (first == I# (T.offset# open) && after == I# (T.offset# (end node)))
      (failure node "exactly one parenthesized argument group")
    unless (count == I# (T.count# fields))
      (failure node (show count ++ " arguments"))

-- Variable aggregates materialize their boundaries once, backwards into their
-- final indices. Parsing then walks forwards. Child-group traversal is linear
-- as well; repeated fieldAt over a variable-sized aggregate is not used.
elements :: Node -> Build s (S.SmallArray NodeBox)
elements node = case groupOf node of
  T.NoGroups -> failure node "aggregate"
  T.Group open close fields commas children _ -> do
    let !count = I# (T.count# fields)
    arguments count node
    target <- lift (S.newSmallArray count (error "unwritten argument boundary"))
    let discard !_ T.NoGroups = T.NoGroups
        discard !first group@(T.Group at _ _ _ _ rest)
          | I# (T.offset# at) >= first = discard first rest
          | otherwise = group
        write !index !first !last groups = case (index, first, last) of
          (I# i, I# a, I# b) ->
            let !entry = NodeBox (Node (T.Offset a) (T.Offset b) groups
                  (Element { elementIndex = T.Count i, enclosing = accessors node }))
            in lift (S.writeSmallArray target index entry)
        fill !index !last T.NoPositions groups
          | index < 0 = pure ()
          | otherwise = write index (I# (T.offset# open) + 1) last groups
        fill !index !last (T.Position at rest) groups = do
          let !first = I# (T.offset# at) + 1
          write index first last groups
          fill (index - 1) (I# (T.offset# at)) rest (discard first groups)
    fill (count - 1) (I# (T.offset# close)) commas children
    lift (S.unsafeFreezeSmallArray target)

-- Lifted only because SmallArray holds lifted elements. The boundary itself
-- has unboxed coordinates and an unlifted path/structural spine.
data NodeBox = NodeBox { nodeValue :: Node }

token :: Node -> Build s B.ByteString
token node = do
  state <- get
  let bytes = source state
      !limit = I# (T.offset# (end node))
      byte = B.unsafeIndex bytes
  first <- trivia node (I# (T.offset# (begin node)))
  whenEmpty first limit
  -- Controls within a token require normalization; controls following its
  -- final graphic byte are trivia, not part of the spelling to be copied.
  let plain !p !stop
        | p == limit = stop
        | physical (byte p) = plain (p + 1) stop
        | byte p == 32 || byte p == 47 || byte p == 92 = stop
        | otherwise = plain (p + 1) (p + 1)
  last <- if byte first == 39 || byte first == 34
    then case quoted bytes limit (byte first) first (first + 1) of
      (# T.ScanError at message | #) -> lift $ throwSTE (BuildError at (path (accessors node)) message)
      (# | after #) -> pure (I# after)
    else pure (plain first first)
  after <- trivia node last
  unless (after == limit) (failure node "one scalar token")
  let slice = B.take (last - first) (B.drop first bytes)
  pure $ if B.any physical slice then B.filter (not . physical) slice else slice
  where whenEmpty first limit = unless (first < limit) (failure node "scalar value")

isSymbol :: B.ByteString -> Node -> Build s Bool
isSymbol symbol node = (== symbol) <$> token node

symbol :: B.ByteString -> Node -> Build s ()
symbol required node = do
  matches <- isSymbol required node
  unless matches (failure node (show required))

-- Prefix test does not demand a scalar token: a supplied OPTIONAL can be an
-- aggregate or a named SELECT. Full-token validation only applies on the '$' arm.
startsWith :: Word8 -> Node -> Build s Bool
startsWith wanted node = do
  state <- get
  first <- trivia node (I# (T.offset# (begin node)))
  pure (first < I# (T.offset# (end node)) && B.unsafeIndex (source state) first == wanted)

integer64 :: Node -> Build s Int64
integer64 node = do
  bytes <- token node
  Scalar.decodeIntegerWith (failure node "INTEGER within Int64") pure
    (const (failure node "INTEGER within Int64")) bytes

reference :: Node -> Build s (M.Ref a)
reference node = do
  bytes <- token node
  Scalar.decodeReference64With (failure node "positive reference within Int64") (pure . M.Ref) bytes

real :: Node -> Build s Double
real node = do
  bytes <- token node
  if B.elem 46 bytes
    then either (const (failure node "REAL")) pure (Decimal.decodeReal bytes)
    else Scalar.decodeIntegerWith (failure node "REAL or INTEGER")
      (pure . fromIntegral) (pure . fromInteger) bytes

integralNumber :: Node -> Build s Int64
integralNumber node = do
  bytes <- token node
  if B.elem 46 bytes
    then maybe (failure node "integral NUMBER within Int64") pure (Decimal.decodeIntegralReal bytes)
    else integer64 node

number :: Node -> Build s M.Number
number node = do
  bytes <- token node
  if B.elem 46 bytes then M.RealNumber <$> real node else M.IntegralNumber <$> integer64 node

logical :: Node -> Build s M.Logical
logical node = do
  bytes <- token node
  case bytes of
    ".F." -> pure M.FalseValue
    ".U." -> pure M.UnknownValue
    ".T." -> pure M.TrueValue
    _ -> failure node "LOGICAL"

boolean :: Node -> Build s Bool
boolean node = do
  bytes <- token node
  case bytes of
    ".F." -> pure False
    ".T." -> pure True
    _ -> failure node "BOOLEAN"

-- SELECT's label and its one argument are known before decoding that argument.
-- Return data, not a decoder stored in a table.
namedPayload :: Node -> Build s (B.ByteString, NodeBox)
namedPayload node = case groupOf node of
  T.NoGroups -> failure node "named SELECT value"
  group@(T.Group open close _ _ _ _) -> do
    let nameNode = node { end = open, nested = T.NoGroups }
        payload = groupNode (accessors node) group
    label <- token nameNode
    arguments 1 payload
    after <- trivia node (I# (T.offset# close) + 1)
    unless (after == I# (T.offset# (end node))) (failure node "end of SELECT")
    pure (label, NodeBox (fieldAt "value" 0 payload))

-- Useful for component laws; the exchange loader uses the same state and only
-- materializes after the whole typed WIP exchange has been constructed.
buildValue :: (forall s. Node -> Build s a) -> B.ByteString
           -> Either BuildError (a, Span.RenderedStrings)
buildValue builder bytes = do
  tree <- either (\(T.ScanError at why) -> Left (BuildError at [] why)) Right (T.scan bytes)
  handleSTE id $ do
    let node = case B.length bytes of I# n -> Node (T.Offset 0#) (T.Offset n) (T.rootGroups tree) Root
    (value, final) <- runStateT (builder node)
      BuildState { source = bytes, destination = Span.DestinationOffset 0#, spans = Span.NoSpans }
    strings <- Span.materialize bytes (destination final) (spans final)
    pure (value, strings)
