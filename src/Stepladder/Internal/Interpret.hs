{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE ScopedTypeVariables #-}
-- Author: Carter Schonwald
-- One grammar, folded into either the exchange AST or the shared Core.
module Stepladder.Internal.Interpret (interpret, interpretCore, Failure, LoadFailure(..)) where

import Control.Monad (unless)
import Control.Monad.STE
import Stepladder.Internal.Diagnostic (LoadFailure(..))
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Primitive.MutVar
import Data.Primitive.PrimArray
import qualified Data.Text as T
import qualified Data.Text.Encoding as TE
import Stepladder.Internal.Scanner
import Stepladder.Types
import Stepladder.Internal.Scalar (Scalar, toValue)
import Stepladder.Internal.Scalar.Decode (decodeScalar)
import qualified Stepladder.Internal.Core as Core

type Failure = LoadFailure

-- One grammar, with construction performed as each syntax node completes.
-- The Core algebra returns handles instead of intermediate recursive trees.
data Algebra s name value record entity = Algebra
  { nameValue :: T.Text -> STE Failure s name
  , scalarValue :: Scalar -> STE Failure s value
  , aggregateValue :: [value] -> STE Failure s value
  , typedValue :: name -> value -> STE Failure s value
  , recordValue :: name -> [value] -> STE Failure s record
  , entityValue :: EntityId -> NonEmpty record -> STE Failure s entity
  }

data DocumentBuilder value record entity = DocumentBuilder
  [record] [(Maybe [value], [entity])] (Maybe [value]) [entity]

-- One unboxed position cell; a MutVar Int allocates a box on every advance.
type Cursor s = MutablePrimArray s Int

interpret :: TokenTape -> Either Failure StepFile
interpret tape = handleSTE id $ do
  (headers, sections) <- interpretWith Algebra
    { nameValue = pure
    , scalarValue = pure . toValue
    , aggregateValue = pure . Aggregate
    , typedValue = \name parameter -> pure (Typed name parameter)
    , recordValue = \name parameters -> pure (Record name parameters)
    , entityValue = \identifier records -> pure (Entity identifier records)
    } tape
  pure (StepFile headers (fmap (uncurry DataSection) sections))

interpretCore :: TokenTape -> Either Failure Core.Core
interpretCore tape = handleSTE id $ do
  tables <- newMutVar Core.emptyBuild
  (headers, sections) <- interpretWith Algebra
    { nameValue = lowerBuilder tables . Core.storeName
    , scalarValue = lowerBuilder tables . Core.storeScalar
    , aggregateValue = lowerBuilder tables . Core.storeAggregate
    , typedValue = \symbol parameter -> lowerBuilder tables (Core.storeTyped symbol parameter)
    , recordValue = \symbol parameters -> lowerBuilder tables (Core.storeRecordIds symbol parameters)
    , entityValue = \identifier records -> lowerBuilder tables (Core.storeEntityIds identifier records)
    } tape
  finalTables <- readMutVar tables
  pure (Core.assembleCore finalTables headers sections)

lowerBuilder :: MutVar s Core.Build -> Core.Builder s a -> STE Failure s a
lowerBuilder tables action = do
  previous <- readMutVar tables
  Core.runBuilderWith action previous $ \result updated ->
    writeMutVar tables updated >> pure result
{-# INLINE lowerBuilder #-}

interpretWith :: forall s label value record entity. Algebra s label value record entity -> TokenTape
  -> STE Failure s ([record], NonEmpty (Maybe [value], [entity]))
interpretWith algebra tape = do
  cursor <- newPrimArray 1
  writePrimArray cursor 0 0
  special cursor "ISO-10303-21"
  special cursor "HEADER"
  hs <- recordsUntil cursor
  parameters <- sectionParametersAt cursor
  let initial = DocumentBuilder hs [] parameters []
  first <- instances cursor initial
  final <- sections cursor first
  special cursor "END-ISO-10303-21"
  i <- readPrimArray cursor 0
  unless (i == tokenCount tape) (bad cursor "end of input")
  let DocumentBuilder headers previous ps es = final
  pure (headers, NonEmpty.reverse ((ps, reverse es) :| previous))
  where
    peek :: Cursor s -> STE Failure s B.ByteString
    peek cursor = do
      i <- readPrimArray cursor 0
      pure (maybe B.empty id (tokenAt tape i))
    step :: Cursor s -> STE Failure s ()
    step cursor = do
      position <- readPrimArray cursor 0
      writePrimArray cursor 0 (position + 1)
    bad :: Cursor s -> String -> STE Failure s a
    bad cursor msg = readPrimArray cursor 0 >>= \i -> throwSTE (Failure i msg)
    exact :: Cursor s -> B.ByteString -> STE Failure s ()
    exact cursor wanted = do
      token <- peek cursor
      if token == wanted then step cursor else bad cursor ("expected " ++ C.unpack wanted)
    special :: Cursor s -> B.ByteString -> STE Failure s ()
    special cursor wanted = do
      exact cursor wanted
      i <- readPrimArray cursor 0
      unless (tokensAdjacent tape (i-1)) (bad cursor "semicolon without a token separator")
      exact cursor ";"
    name :: Cursor s -> STE Failure s label
    name cursor = do
      token <- peek cursor
      let upper x = x >= 65 && x <= 90 || x == 95
          rest x = upper x || x >= 48 && x <= 57
          body = if B.take 1 token == "!" then B.drop 1 token else token
      case B.uncons body of
        Just (x,xs) | upper x && B.all rest xs -> step cursor >> nameValue algebra (TE.decodeLatin1 token)
        _ -> bad cursor "record name"
    record :: Cursor s -> STE Failure s record
    record cursor = do
      n <- name cursor
      exact cursor "("
      parameters <- values cursor
      recordValue algebra n parameters
    values :: Cursor s -> STE Failure s [value]
    values cursor = do
      token <- peek cursor
      if token == ")" then step cursor >> pure [] else do
        v <- value cursor
        moreValues cursor [v]
    moreValues :: Cursor s -> [value] -> STE Failure s [value]
    moreValues cursor reversedValues = do
      token <- peek cursor
      case token of
        ")" -> step cursor >> pure (reverse reversedValues)
        "," -> step cursor >> value cursor >>= \v -> moreValues cursor (v:reversedValues)
        _ -> bad cursor "comma or closing parenthesis"
    value :: Cursor s -> STE Failure s value
    value cursor = do
      token <- peek cursor
      case B.uncons token of
        Just (40,_) -> step cursor >> values cursor >>= aggregateValue algebra
        Just (x,_) | x >= 65 && x <= 90 || x == 33 || x == 95 -> do
          n <- name cursor
          exact cursor "("
          v <- value cursor
          exact cursor ")"
          typedValue algebra n v
        _ -> do
          decoded <- either (bad cursor) pure (decodeScalar token)
          step cursor
          scalarValue algebra decoded
    reference :: Cursor s -> STE Failure s EntityId
    reference cursor = do
      token <- peek cursor
      case B.uncons token of
        Just (35, digits) -> do
          identifier <- integer cursor digits
          unless (identifier > 0) (bad cursor "positive entity reference")
          step cursor
          pure (EntityId identifier)
        _ -> bad cursor "entity identifier"
    integer :: Cursor s -> B.ByteString -> STE Failure s Integer
    integer cursor token = case C.readInteger token of
      Just (n,rest) | B.null rest -> pure n
      _ -> bad cursor "integer"
    recordsUntil :: Cursor s -> STE Failure s [record]
    recordsUntil cursor = do
      token <- peek cursor
      if token == "ENDSEC" then special cursor "ENDSEC" >> pure [] else do
        r <- record cursor
        exact cursor ";"
        (r:) <$> recordsUntil cursor
    sectionParametersAt :: Cursor s -> STE Failure s (Maybe [value])
    sectionParametersAt cursor = do
      exact cursor "DATA"
      token <- peek cursor
      ps <- if token == "(" then step cursor >> Just <$> values cursor else pure Nothing
      exact cursor ";"
      pure ps
    sections :: Cursor s -> DocumentBuilder value record entity -> STE Failure s (DocumentBuilder value record entity)
    sections cursor !builder = do
      token <- peek cursor
      if token == "DATA" then do
        parameters <- sectionParametersAt cursor
        let DocumentBuilder headers previous oldParameters es = builder
            started = DocumentBuilder headers ((oldParameters, reverse es):previous) parameters []
        populated <- instances cursor started
        sections cursor populated
      else pure builder
    instances :: Cursor s -> DocumentBuilder value record entity -> STE Failure s (DocumentBuilder value record entity)
    instances cursor !builder = do
      token <- peek cursor
      if token == "ENDSEC" then special cursor "ENDSEC" >> pure builder else do
        eid <- reference cursor
        exact cursor "="
        next <- peek cursor
        rs <- if next == "(" then do
          step cursor
          r <- record cursor
          (r :|) <$> components cursor
          else (:| []) <$> record cursor
        exact cursor ";"
        entry <- entityValue algebra eid rs
        let DocumentBuilder headers previous parameters es = builder
            updated = DocumentBuilder headers previous parameters (entry:es)
        instances cursor updated
    components :: Cursor s -> STE Failure s [record]
    components cursor = do
      token <- peek cursor
      if token == ")" then step cursor >> pure [] else (:) <$> record cursor <*> components cursor
{-# INLINE interpretWith #-}
