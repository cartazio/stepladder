{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Structural grammar experiment. Recognises complete documents and records
-- entity token ranges in a flat table. Literal semantics are NOT validated by
-- this pass yet; it must not replace the production reader on that basis.
module Grammar (structure, Structure, instanceCount, Failure (..)) where

import qualified Arena as A
import Control.Monad (unless, void)
import Control.Monad.STE
import qualified Data.ByteString as B
import Data.Primitive.MutVar
import Data.Primitive.PrimArray
import Scanner

data Failure = Expected !Int !B.ByteString deriving (Eq, Show)
data Structure = Structure !TokenTape !(PrimArray Int)

instanceCount :: Structure -> Int
instanceCount (Structure _ a) = sizeofPrimArray a `quot` 2

structure :: TokenTape -> Either Failure Structure
structure tape = handleSTE id $ do
  cursor <- newMutVar 0
  ranges <- A.new
  exact cursor "ISO-10303-21"
  exact cursor ";"
  exact cursor "HEADER"
  exact cursor ";"
  headers cursor
  section cursor ranges
  sections cursor ranges
  exact cursor "END-ISO-10303-21"
  exact cursor ";"
  i <- readMutVar cursor
  unless (i == tokenCount tape) (throwSTE (Expected i "end of input"))
  Structure tape <$> A.snapshot ranges
  where
    peek :: MutVar s Int -> STE Failure s B.ByteString
    peek c = do
      i <- readMutVar c
      pure (maybe B.empty id (tokenAt tape i))
    step :: MutVar s Int -> STE Failure s ()
    step c = modifyMutVar' c (+1)
    bad :: MutVar s Int -> B.ByteString -> STE Failure s a
    bad c wanted = readMutVar c >>= \i -> throwSTE (Expected i wanted)
    exact :: MutVar s Int -> B.ByteString -> STE Failure s ()
    exact c wanted = do
      t <- peek c
      if t == wanted then step c else bad c wanted
    name :: MutVar s Int -> STE Failure s ()
    name c = do
      t <- peek c
      case B.uncons t of
        Just (x,_) | x >= 65 && x <= 90 || x == 33 -> step c
        _ -> bad c "record name"
    record :: MutVar s Int -> STE Failure s ()
    record c = name c >> exact c "(" >> values c
    values :: MutVar s Int -> STE Failure s ()
    values c = do
      t <- peek c
      if t == ")" then step c else value c >> moreValues c
    moreValues :: MutVar s Int -> STE Failure s ()
    moreValues c = do
      t <- peek c
      case t of
        ")" -> step c
        "," -> step c >> value c >> moreValues c
        _ -> bad c "comma or closing parenthesis"
    value :: MutVar s Int -> STE Failure s ()
    value c = do
      t <- peek c
      case B.uncons t of
        Just (40,_) -> step c >> values c
        Just (46,_) -> step c >> exact c "."
        Just (x,_) | x >= 65 && x <= 90 || x == 33 ->
          name c >> exact c "(" >> value c >> exact c ")"
        Just (x,_) | x == 35 || x == 39 || x == 34 || x == 36 || x == 42
                     || x == 43 || x == 45 || x >= 48 && x <= 57 -> step c
        _ -> bad c "parameter"
    headers :: MutVar s Int -> STE Failure s ()
    headers c = do
      t <- peek c
      if t == "ENDSEC" then step c >> exact c ";"
      else record c >> exact c ";" >> headers c
    section :: MutVar s Int -> A.Arena s -> STE Failure s ()
    section c a = do
      exact c "DATA"
      t <- peek c
      if t == "(" then step c >> values c else pure ()
      exact c ";"
      instances c a
    sections :: MutVar s Int -> A.Arena s -> STE Failure s ()
    sections c a = do
      t <- peek c
      if t == "DATA" then section c a >> sections c a else pure ()
    instances :: MutVar s Int -> A.Arena s -> STE Failure s ()
    instances c a = do
      t <- peek c
      if t == "ENDSEC" then step c >> exact c ";" else do
        start <- readMutVar c
        unless (B.take 1 t == "#") (bad c "entity identifier")
        step c
        exact c "="
        next <- peek c
        if next == "(" then step c >> record c >> components c else record c
        exact c ";"
        end <- readMutVar c
        void (A.append a start)
        void (A.append a end)
        instances c a
    components :: MutVar s Int -> STE Failure s ()
    components c = do
      t <- peek c
      if t == ")" then step c else record c >> components c
