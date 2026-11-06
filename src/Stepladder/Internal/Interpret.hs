{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Token-driven comparison implementation. Produces the current public AST;
-- this isolates parser allocation from a later packed graph representation.
module Stepladder.Internal.Interpret (interpret, Failure (..)) where

import Control.Monad (unless)
import Control.Monad.STE
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Map.Strict as M
import Data.Primitive.MutVar
import qualified Data.Text as T
import qualified Data.Text.Encoding as TE
import Stepladder.Internal.Scanner
import Stepladder.Types
import Stepladder.Codec (parseStepValue)

data Failure = Failure !Int !String deriving (Eq, Show)

interpret :: TokenTape -> Either Failure StepFile
interpret tape = handleSTE id $ do
  cursor <- newMutVar 0
  symbolTable <- newMutVar M.empty
  exact cursor "ISO-10303-21"
  exact cursor ";"
  exact cursor "HEADER"
  exact cursor ";"
  hs <- recordsUntil cursor symbolTable
  first <- section cursor symbolTable
  rest <- sections cursor symbolTable
  exact cursor "END-ISO-10303-21"
  exact cursor ";"
  i <- readMutVar cursor
  unless (i == tokenCount tape) (bad cursor "end of input")
  pure (StepFile hs (first :| rest))
  where
    peek :: MutVar s Int -> STE Failure s B.ByteString
    peek cursor = do
      i <- readMutVar cursor
      pure (maybe B.empty id (tokenAt tape i))
    step :: MutVar s Int -> STE Failure s ()
    step cursor = modifyMutVar' cursor (+1)
    bad :: MutVar s Int -> String -> STE Failure s a
    bad cursor msg = readMutVar cursor >>= \i -> throwSTE (Failure i msg)
    exact :: MutVar s Int -> B.ByteString -> STE Failure s ()
    exact cursor wanted = do
      token <- peek cursor
      if token == wanted then step cursor else bad cursor ("expected " ++ C.unpack wanted)
    intern :: MutVar s (M.Map B.ByteString T.Text) -> B.ByteString -> STE Failure s T.Text
    intern table key = do
      m <- readMutVar table
      case M.lookup key m of
        Just token -> pure token
        Nothing -> do
          let token = TE.decodeLatin1 key
          writeMutVar table (M.insert (B.copy key) token m)
          pure token
    name :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s T.Text
    name cursor symbolTable = do
      token <- peek cursor
      let upper x = x >= 65 && x <= 90
          rest x = upper x || x >= 48 && x <= 57 || x == 95
          body = if B.take 1 token == "!" then B.drop 1 token else token
      case B.uncons body of
        Just (x,xs) | upper x && B.all rest xs -> step cursor >> intern symbolTable token
        _ -> bad cursor "record name"
    record :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s Record
    record cursor symbolTable = do
      n <- name cursor symbolTable
      exact cursor "("
      Record n <$> values cursor symbolTable
    values :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s [Value]
    values cursor symbolTable = do
      token <- peek cursor
      if token == ")" then step cursor >> pure [] else do
        v <- value cursor symbolTable
        moreValues cursor symbolTable [v]
    moreValues :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> [Value] -> STE Failure s [Value]
    moreValues cursor symbolTable reversedValues = do
      token <- peek cursor
      case token of
        ")" -> step cursor >> pure (reverse reversedValues)
        "," -> step cursor >> value cursor symbolTable >>= \v -> moreValues cursor symbolTable (v:reversedValues)
        _ -> bad cursor "comma or closing parenthesis"
    value :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s Value
    value cursor symbolTable = do
      token <- peek cursor
      case B.uncons token of
        Just (40,_) -> step cursor >> Aggregate <$> values cursor symbolTable
        Just (36,xs) | B.null xs -> step cursor >> pure Omitted
        Just (42,xs) | B.null xs -> step cursor >> pure Derived
        Just (35,xs) -> do
          n <- integer cursor xs
          unless (n > 0) (bad cursor "positive entity reference")
          step cursor
          pure (Reference (EntityId n))
        Just (46,xs) -> do
          -- Scanner leaves the terminating dot as a separate token.
          unless (not (B.null xs)) (bad cursor "enumeration name")
          v <- literal cursor (token <> ".")
          step cursor
          exact cursor "."
          pure v
        Just (39,_) -> do
          -- Common empty/plain strings bypass the compatibility decoder.
          let inside = B.drop 1 (B.take (B.length token-1) token)
              plain x = x >= 32 && x <= 126 && x /= 39 && x /= 92
          v <- if B.all plain inside
               then pure (StringValue (TE.decodeLatin1 inside))
               else literal cursor token
          step cursor
          pure v
        Just (34,_) -> literal cursor token <* step cursor
        Just (x,_) | x == 43 || x == 45 || x >= 48 && x <= 57 -> do
          v <- if B.elem 46 token
               then if validReal token then pure (RealValue (TE.decodeLatin1 token)) else bad cursor "real"
               else IntegerValue <$> integer cursor token
          step cursor
          pure v
        Just (x,_) | x >= 65 && x <= 90 || x == 33 -> do
          n <- name cursor symbolTable
          exact cursor "("
          v <- value cursor symbolTable
          exact cursor ")"
          pure (Typed n v)
        _ -> bad cursor "parameter"
    integer :: MutVar s Int -> B.ByteString -> STE Failure s Integer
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
    literal :: MutVar s Int -> B.ByteString -> STE Failure s Value
    literal cursor token = case parseStepValue "literal" (TE.decodeLatin1 token) of
      Right decoded -> pure decoded
      Left diagnostic -> bad cursor (show diagnostic)
    recordsUntil :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s [Record]
    recordsUntil cursor symbolTable = do
      token <- peek cursor
      if token == "ENDSEC" then step cursor >> exact cursor ";" >> pure [] else do
        r <- record cursor symbolTable
        exact cursor ";"
        (r:) <$> recordsUntil cursor symbolTable
    section :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s DataSection
    section cursor symbolTable = do
      exact cursor "DATA"
      token <- peek cursor
      ps <- if token == "(" then step cursor >> Just <$> values cursor symbolTable else pure Nothing
      exact cursor ";"
      DataSection ps <$> instances cursor symbolTable []
    sections :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s [DataSection]
    sections cursor symbolTable = do
      token <- peek cursor
      if token == "DATA" then (:) <$> section cursor symbolTable <*> sections cursor symbolTable else pure []
    instances :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> [Entity] -> STE Failure s [Entity]
    instances cursor symbolTable reversedValues = do
      token <- peek cursor
      if token == "ENDSEC" then step cursor >> exact cursor ";" >> pure (reverse reversedValues) else do
        ident <- value cursor symbolTable
        eid <- case ident of
          Reference i -> pure i
          _ -> bad cursor "entity identifier"
        exact cursor "="
        next <- peek cursor
        rs <- if next == "(" then do
          step cursor
          r <- record cursor symbolTable
          (r :|) <$> components cursor symbolTable
          else (:| []) <$> record cursor symbolTable
        exact cursor ";"
        instances cursor symbolTable (Entity eid rs:reversedValues)
    components :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s [Record]
    components cursor symbolTable = do
      token <- peek cursor
      if token == ")" then step cursor >> pure [] else (:) <$> record cursor symbolTable <*> components cursor symbolTable
