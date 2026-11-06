{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Token-driven comparison implementation. Produces the current public AST;
-- this isolates parser allocation from a later packed graph representation.
module Fast (interpret, Failure (..)) where

import Control.Monad (unless)
import Control.Monad.STE
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Map.Strict as M
import Data.Primitive.MutVar
import qualified Data.Text as T
import qualified Data.Text.Encoding as TE
import Scanner
import Stepladder

data Failure = Failure !Int !String deriving (Eq, Show)

interpret :: TokenTape -> Either Failure StepFile
interpret tape = handleSTE id $ do
  cursor <- newMutVar 0
  names <- newMutVar M.empty
  exact cursor "ISO-10303-21"
  exact cursor ";"
  exact cursor "HEADER"
  exact cursor ";"
  hs <- recordsUntil cursor names
  first <- section cursor names
  rest <- sections cursor names
  exact cursor "END-ISO-10303-21"
  exact cursor ";"
  i <- readMutVar cursor
  unless (i == tokenCount tape) (bad cursor "end of input")
  pure (StepFile hs (first :| rest))
  where
    peek :: MutVar s Int -> STE Failure s B.ByteString
    peek c = do
      i <- readMutVar c
      pure (maybe B.empty id (tokenAt tape i))
    step :: MutVar s Int -> STE Failure s ()
    step c = modifyMutVar' c (+1)
    bad :: MutVar s Int -> String -> STE Failure s a
    bad c msg = readMutVar c >>= \i -> throwSTE (Failure i msg)
    exact :: MutVar s Int -> B.ByteString -> STE Failure s ()
    exact c wanted = do
      t <- peek c
      if t == wanted then step c else bad c ("expected " ++ C.unpack wanted)
    intern :: MutVar s (M.Map B.ByteString T.Text) -> B.ByteString -> STE Failure s T.Text
    intern table key = do
      m <- readMutVar table
      case M.lookup key m of
        Just t -> pure t
        Nothing -> do
          let t = TE.decodeLatin1 key
          writeMutVar table (M.insert (B.copy key) t m)
          pure t
    name :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s T.Text
    name c names = do
      t <- peek c
      let upper x = x >= 65 && x <= 90
          rest x = upper x || x >= 48 && x <= 57 || x == 95
      case B.uncons t of
        Just (x,xs) | (upper x || x == 33) && B.all rest xs -> step c >> intern names t
        _ -> bad c "record name"
    record :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s Record
    record c names = do
      n <- name c names
      exact c "("
      Record n <$> values c names
    values :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s [Value]
    values c names = do
      t <- peek c
      if t == ")" then step c >> pure [] else do
        v <- value c names
        moreValues c names [v]
    moreValues :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> [Value] -> STE Failure s [Value]
    moreValues c names acc = do
      t <- peek c
      case t of
        ")" -> step c >> pure (reverse acc)
        "," -> step c >> value c names >>= \v -> moreValues c names (v:acc)
        _ -> bad c "comma or closing parenthesis"
    value :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s Value
    value c names = do
      t <- peek c
      case B.uncons t of
        Just (40,_) -> step c >> Aggregate <$> values c names
        Just (36,xs) | B.null xs -> step c >> pure Omitted
        Just (42,xs) | B.null xs -> step c >> pure Derived
        Just (35,xs) -> do
          n <- integer c xs
          unless (n > 0) (bad c "positive entity reference")
          step c
          pure (Reference (EntityId n))
        Just (46,xs) -> do
          -- Scanner leaves the terminating dot as a separate token.
          v <- literal c (t <> ".")
          unless (not (B.null xs)) (bad c "enumeration name")
          step c
          exact c "."
          pure v
        Just (39,_) -> do
          -- Common empty/plain strings bypass the compatibility decoder.
          let inside = B.drop 1 (B.take (B.length t-1) t)
              plain x = x >= 32 && x <= 126 && x /= 39 && x /= 92
          v <- if B.all plain inside
               then pure (StringValue (TE.decodeLatin1 inside))
               else literal c t
          step c
          pure v
        Just (34,_) -> literal c t <* step c
        Just (x,_) | x == 43 || x == 45 || x >= 48 && x <= 57 -> do
          v <- if B.elem 46 t
               then if validReal t then pure (RealValue (TE.decodeLatin1 t)) else bad c "real"
               else IntegerValue <$> integer c t
          step c
          pure v
        Just (x,_) | x >= 65 && x <= 90 || x == 33 -> do
          n <- name c names
          exact c "("
          v <- value c names
          exact c ")"
          pure (Typed n v)
        _ -> bad c "parameter"
    integer :: MutVar s Int -> B.ByteString -> STE Failure s Integer
    integer c t = case C.readInteger t of
      Just (n,rest) | B.null rest -> pure n
      _ -> bad c "integer"
    validReal :: B.ByteString -> Bool
    validReal input =
      let digit x = x >= 48 && x <= 57
          signed t = case B.uncons t of
            Just (x,xs) | x == 43 || x == 45 -> xs
            _ -> t
          (whole,rest) = B.span digit (signed input)
          exponentOK t = case B.uncons t of
            Nothing -> True
            Just (69,xs) -> let ds = signed xs in not (B.null ds) && B.all digit ds
            _ -> False
      in not (B.null whole) && case B.uncons rest of
           Just (46,xs) -> exponentOK (B.dropWhile digit xs)
           _ -> False
    -- Temporary semantic decoder reused from the production reader. Therefore
    -- this experiment is not an independent conformance oracle.
    literal :: MutVar s Int -> B.ByteString -> STE Failure s Value
    literal c t =
      let input = "ISO-10303-21;HEADER;ENDSEC;DATA;#1=A(" <> TE.decodeLatin1 t <> ");ENDSEC;END-ISO-10303-21;"
      in case parseStep "literal" input of
        Right (StepFile _ (DataSection _ [Entity _ (Record _ [v] :| [])] :| [])) -> pure v
        _ -> bad c "literal"
    recordsUntil :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s [Record]
    recordsUntil c names = do
      t <- peek c
      if t == "ENDSEC" then step c >> exact c ";" >> pure [] else do
        r <- record c names
        exact c ";"
        (r:) <$> recordsUntil c names
    section :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s DataSection
    section c names = do
      exact c "DATA"
      t <- peek c
      ps <- if t == "(" then step c >> Just <$> values c names else pure Nothing
      exact c ";"
      DataSection ps <$> instances c names []
    sections :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s [DataSection]
    sections c names = do
      t <- peek c
      if t == "DATA" then (:) <$> section c names <*> sections c names else pure []
    instances :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> [Entity] -> STE Failure s [Entity]
    instances c names acc = do
      t <- peek c
      if t == "ENDSEC" then step c >> exact c ";" >> pure (reverse acc) else do
        ident <- value c names
        eid <- case ident of
          Reference i -> pure i
          _ -> bad c "entity identifier"
        exact c "="
        next <- peek c
        rs <- if next == "(" then do
          step c
          r <- record c names
          (r :|) <$> components c names
          else (:| []) <$> record c names
        exact c ";"
        instances c names (Entity eid rs:acc)
    components :: MutVar s Int -> MutVar s (M.Map B.ByteString T.Text) -> STE Failure s [Record]
    components c names = do
      t <- peek c
      if t == ")" then step c >> pure [] else (:) <$> record c names <*> components c names
