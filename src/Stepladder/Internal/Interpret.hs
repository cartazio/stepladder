{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE ScopedTypeVariables #-}
-- Author: Carter Schonwald
-- One grammar, folded into either the exchange AST or the shared Core.
module Stepladder.Internal.Interpret (interpret, interpretCore, Failure (..)) where

import Control.Monad (unless)
import Control.Monad.STE
import Control.Monad.Trans.State.Strict (runStateT)
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import qualified Data.Map.Strict as M
import Data.Primitive.MutVar
import Data.Primitive.PrimArray
import qualified Data.Text as T
import qualified Data.Text.Encoding as TE
import Stepladder.Internal.Scanner
import Stepladder.Types
import Stepladder.Codec (parseStepValue)
import qualified Stepladder.Internal.Core as Core

data Failure = Failure !Int !String | StorageFailure !Core.CapacityError
  deriving (Eq, Show)

-- One grammar, with construction performed as each syntax node completes.
-- The Core algebra returns handles instead of intermediate recursive trees.
data Algebra s name value record entity = Algebra
  { nameValue :: T.Text -> STE Failure s name
  , scalarValue :: Value -> STE Failure s value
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
    , scalarValue = pure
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
    { nameValue = lowerBuilder tables . Core.internName
    , scalarValue = lowerBuilder tables . Core.internValue
    , aggregateValue = lowerBuilder tables . Core.internAggregate
    , typedValue = \symbol parameter -> lowerBuilder tables (Core.internTyped symbol parameter)
    , recordValue = \symbol parameters -> lowerBuilder tables (Core.internRecordIds symbol parameters)
    , entityValue = \identifier records -> lowerBuilder tables (Core.internEntityIds identifier records)
    } tape
  finalTables <- readMutVar tables
  pure (Core.assembleCore finalTables headers sections)

lowerBuilder :: MutVar s Core.Build -> Core.Builder a -> STE Failure s a
lowerBuilder tables action = do
  previous <- readMutVar tables
  case runStateT action previous of
    Left failure -> throwSTE (StorageFailure failure)
    Right (result, updated) -> writeMutVar tables updated >> pure result
{-# INLINE lowerBuilder #-}

interpretWith :: forall s label value record entity. Algebra s label value record entity -> TokenTape
  -> STE Failure s ([record], NonEmpty (Maybe [value], [entity]))
interpretWith algebra tape = do
  cursor <- newPrimArray 1
  writePrimArray cursor 0 0
  symbolTable <- newMutVar M.empty
  special cursor "ISO-10303-21"
  special cursor "HEADER"
  hs <- recordsUntil cursor symbolTable
  parameters <- sectionParametersAt cursor symbolTable
  let initial = DocumentBuilder hs [] parameters []
  first <- instances cursor symbolTable initial
  final <- sections cursor symbolTable first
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
    -- Resolve each spelling once, in this document's construction scope.
    -- Core uses canonical symbols here; the surface algebra keeps Text.
    intern :: MutVar s (M.Map B.ByteString label) -> B.ByteString -> STE Failure s label
    intern table key = do
      m <- readMutVar table
      case M.lookup key m of
        Just token -> pure token
        Nothing -> do
          token <- nameValue algebra (TE.decodeLatin1 key)
          writeMutVar table (M.insert (B.copy key) token m)
          pure token
    name :: Cursor s -> MutVar s (M.Map B.ByteString label) -> STE Failure s label
    name cursor symbolTable = do
      token <- peek cursor
      let upper x = x >= 65 && x <= 90 || x == 95
          rest x = upper x || x >= 48 && x <= 57
          body = if B.take 1 token == "!" then B.drop 1 token else token
      case B.uncons body of
        Just (x,xs) | upper x && B.all rest xs -> step cursor >> intern symbolTable token
        _ -> bad cursor "record name"
    record :: Cursor s -> MutVar s (M.Map B.ByteString label) -> STE Failure s record
    record cursor symbolTable = do
      n <- name cursor symbolTable
      exact cursor "("
      parameters <- values cursor symbolTable
      recordValue algebra n parameters
    values :: Cursor s -> MutVar s (M.Map B.ByteString label) -> STE Failure s [value]
    values cursor symbolTable = do
      token <- peek cursor
      if token == ")" then step cursor >> pure [] else do
        v <- value cursor symbolTable
        moreValues cursor symbolTable [v]
    moreValues :: Cursor s -> MutVar s (M.Map B.ByteString label) -> [value] -> STE Failure s [value]
    moreValues cursor symbolTable reversedValues = do
      token <- peek cursor
      case token of
        ")" -> step cursor >> pure (reverse reversedValues)
        "," -> step cursor >> value cursor symbolTable >>= \v -> moreValues cursor symbolTable (v:reversedValues)
        _ -> bad cursor "comma or closing parenthesis"
    value :: Cursor s -> MutVar s (M.Map B.ByteString label) -> STE Failure s value
    value cursor symbolTable = do
      token <- peek cursor
      case B.uncons token of
        Just (40,_) -> step cursor >> values cursor symbolTable >>= aggregateValue algebra
        Just (36,xs) | B.null xs -> step cursor >> scalarValue algebra Omitted
        Just (42,xs) | B.null xs -> step cursor >> scalarValue algebra Derived
        Just (35,_) -> reference cursor >>= scalarValue algebra . Reference
        Just (46,xs) -> do
          unless (B.length xs >= 2 && B.last xs == 46) (bad cursor "enumeration terminator")
          let body = B.init xs
              upper x = x >= 65 && x <= 90 || x == 95
          unless (upper (B.head body) && B.all (\x -> upper x || x >= 48 && x <= 57) body)
            (bad cursor "enumeration name")
          step cursor
          scalarValue algebra (Enumeration (TE.decodeLatin1 body))
        Just (39,_) -> do
          -- Common empty/plain strings bypass the compatibility decoder.
          let inside = B.drop 1 (B.take (B.length token-1) token)
              plain x = x >= 32 && x <= 126 && x /= 39 && x /= 92
          v <- if B.all plain inside
               then pure (StringValue (TE.decodeLatin1 inside))
               else literal cursor token
          step cursor
          scalarValue algebra v
        Just (34,_) -> (literal cursor token >>= scalarValue algebra) <* step cursor
        Just (x,_) | x == 43 || x == 45 || x >= 48 && x <= 57 -> do
          v <- if B.elem 46 token
               then if validReal token then pure (RealValue (TE.decodeLatin1 token)) else bad cursor "real"
               else IntegerValue <$> integer cursor token
          step cursor
          scalarValue algebra v
        Just (x,_) | x >= 65 && x <= 90 || x == 33 || x == 95 -> do
          n <- name cursor symbolTable
          exact cursor "("
          v <- value cursor symbolTable
          exact cursor ")"
          typedValue algebra n v
        _ -> bad cursor "parameter"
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
    validReal :: B.ByteString -> Bool
    validReal input =
      let digit x = x >= 48 && x <= 57
          signed token = case B.uncons token of
            Just (x,xs) | x == 43 || x == 45 -> xs
            _ -> token
          (whole,rest) = B.span digit (signed input)
          exponentOK token = case B.uncons token of
            Nothing -> True
            Just (69,xs) -> let ds = signed xs in not (B.null ds) && B.all digit ds
            _ -> False
      in not (B.null whole) && case B.uncons rest of
           Just (46,xs) -> exponentOK (B.dropWhile digit xs)
           _ -> False
    -- Escaped literals share the reference codec, so reader equivalence is
    -- not an independent conformance oracle for those literals.
    literal :: Cursor s -> B.ByteString -> STE Failure s Value
    literal cursor token = case TE.decodeUtf8' token of
      Left diagnostic -> bad cursor (show diagnostic)
      Right text -> case parseStepValue "literal" text of
        Right decoded -> pure decoded
        Left diagnostic -> bad cursor (show diagnostic)
    recordsUntil :: Cursor s -> MutVar s (M.Map B.ByteString label) -> STE Failure s [record]
    recordsUntil cursor symbolTable = do
      token <- peek cursor
      if token == "ENDSEC" then special cursor "ENDSEC" >> pure [] else do
        r <- record cursor symbolTable
        exact cursor ";"
        (r:) <$> recordsUntil cursor symbolTable
    sectionParametersAt :: Cursor s -> MutVar s (M.Map B.ByteString label) -> STE Failure s (Maybe [value])
    sectionParametersAt cursor symbolTable = do
      exact cursor "DATA"
      token <- peek cursor
      ps <- if token == "(" then step cursor >> Just <$> values cursor symbolTable else pure Nothing
      exact cursor ";"
      pure ps
    sections :: Cursor s -> MutVar s (M.Map B.ByteString label) -> DocumentBuilder value record entity -> STE Failure s (DocumentBuilder value record entity)
    sections cursor symbolTable !builder = do
      token <- peek cursor
      if token == "DATA" then do
        parameters <- sectionParametersAt cursor symbolTable
        let DocumentBuilder headers previous oldParameters es = builder
            started = DocumentBuilder headers ((oldParameters, reverse es):previous) parameters []
        populated <- instances cursor symbolTable started
        sections cursor symbolTable populated
      else pure builder
    instances :: Cursor s -> MutVar s (M.Map B.ByteString label) -> DocumentBuilder value record entity -> STE Failure s (DocumentBuilder value record entity)
    instances cursor symbolTable !builder = do
      token <- peek cursor
      if token == "ENDSEC" then special cursor "ENDSEC" >> pure builder else do
        eid <- reference cursor
        exact cursor "="
        next <- peek cursor
        rs <- if next == "(" then do
          step cursor
          r <- record cursor symbolTable
          (r :|) <$> components cursor symbolTable
          else (:| []) <$> record cursor symbolTable
        exact cursor ";"
        entry <- entityValue algebra eid rs
        let DocumentBuilder headers previous parameters es = builder
            updated = DocumentBuilder headers previous parameters (entry:es)
        instances cursor symbolTable updated
    components :: Cursor s -> MutVar s (M.Map B.ByteString label) -> STE Failure s [record]
    components cursor symbolTable = do
      token <- peek cursor
      if token == ")" then step cursor >> pure [] else (:) <$> record cursor symbolTable <*> components cursor symbolTable
{-# INLINE interpretWith #-}
