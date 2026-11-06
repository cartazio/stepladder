{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Part 21 document framing over committed lexical spans. Scalar spelling and
-- schema checking are consumer responsibilities. This covers the same section
-- forms as Reader; it does not add Edition 3 anchors, references or signatures.
module Stepladder.Internal.DocumentStream
  ( Document, initial, step, stepWith, finish, Event(..), RecordKind(..), Error(..) ) where

import qualified Data.ByteString as B
import Data.Word (Word64)
import qualified Stepladder.Internal.Structure as S

data RecordKind = HeaderRecord | SimpleRecord | ComplexRecord deriving (Eq, Show)
data Event
  = BeginData | BeginDataParameters | EndData
  | BeginEntity !Integer | EndEntity
  | BeginRecord !RecordKind !B.ByteString | EndRecord
  | Parameter !S.Event | EndDocument
  deriving (Eq, Show)

data Document
  = Magic | Header | Headers | FirstData | DataSuffix | Entities | AfterData
  | SpecialSemi !Int !Document | EntityEquals | EntityBody
  | ComplexFirst | ComplexMore | EntitySemi
  | RecordOpen !RecordKind | RecordParameters !RecordKind !S.Structure
  | RecordSemi !RecordKind | DataParameters !S.Structure | DataSemi | Done

data Error = FramingError !Int !String | ParameterError !S.StructureError
  deriving (Eq, Show)

initial :: Document
initial = Magic

finish :: Int -> Document -> Either Error ()
finish _ Done = Right ()
finish offset _ = Left (FramingError offset "unfinished STEP document")

step :: Monad m
     => (a -> Event -> m a) -> a -> Document
     -> Int -> B.ByteString -> Int -> Int
     -> m (Either Error (Document, a))
step = stepWith (pure . Left) (\state acc -> pure (Right (state, acc)))
{-# INLINE step #-}

stepWith :: Monad m
         => (Error -> m r) -> (Document -> a -> m r)
         -> (a -> Event -> m a) -> a -> Document
         -> Int -> B.ByteString -> Int -> Int -> m r
stepWith failure success consume !acc state offset buffer start count
  | start < 0 || count <= 0 || start > B.length buffer - count = bad "invalid token span"
  | otherwise = case state of
      Magic -> special "ISO-10303-21" Header
      Header -> special "HEADER" Headers
      SpecialSemi end next
        | token == ";" && offset == end -> case next of
            Done -> emit EndDocument Done
            _ -> accept next
        | otherwise -> bad "expected adjacent semicolon"
      Headers
        | token == "ENDSEC" -> accept (SpecialSemi (offset+count) FirstData)
        | otherwise -> record HeaderRecord
      FirstData -> dataSection
      DataSuffix
        | token == ";" -> accept Entities
        | token == "(" -> emit BeginDataParameters (DataParameters S.initial)
        | otherwise -> bad "expected DATA parameters or semicolon"
      DataParameters arguments -> parameters arguments DataParameters DataSemi
      DataSemi
        | token == ";" -> accept Entities
        | otherwise -> bad "expected semicolon after DATA parameters"
      Entities
        | token == "ENDSEC" -> emit EndData (SpecialSemi (offset+count) AfterData)
        | B.head token == 35 && count > 1 && B.all digit (B.tail token) ->
            emit (BeginEntity (decimalLabel (B.tail token))) EntityEquals
        | otherwise -> bad "expected entity instance or ENDSEC"
      EntityEquals
        | token == "=" -> accept EntityBody
        | otherwise -> bad "expected entity assignment"
      EntityBody
        | token == "(" -> accept ComplexFirst
        | otherwise -> record SimpleRecord
      ComplexFirst -> record ComplexRecord
      ComplexMore
        | token == ")" -> accept EntitySemi
        | otherwise -> record ComplexRecord
      EntitySemi
        | token == ";" -> emit EndEntity Entities
        | otherwise -> bad "expected entity terminator"
      RecordOpen kind
        | token == "(" -> accept (RecordParameters kind S.initial)
        | otherwise -> bad "expected record opening parenthesis"
      RecordParameters kind arguments ->
        S.stepWith (failure . ParameterError)
          (\next updated -> if S.complete next then do
              ended <- consume updated EndRecord
              continue (case kind of ComplexRecord -> ComplexMore; _ -> RecordSemi kind) ended
            else continue (RecordParameters kind next) updated)
          (\a event -> consume a (Parameter event)) acc arguments offset buffer start count
      RecordSemi kind
        | token == ";" -> case kind of
            HeaderRecord -> accept Headers
            _ -> emit EndEntity Entities
        | otherwise -> bad "expected record terminator"
      AfterData
        | token == "END-ISO-10303-21" -> accept (SpecialSemi (offset+count) Done)
        | otherwise -> dataSection
      Done -> bad "trailing input after STEP document"
  where
    -- Do not allocate an updateable slice thunk at every token. ByteString's
    -- total slice operations are safe even when the span guard rejects input.
    !token = B.take count (B.drop start buffer)
    -- Publish evaluated state and accumulator, not a suspended transition.
    continue !next !updated = success next updated
    accept next = continue next acc
    bad message = failure (FramingError offset message)
    emit event !next = do
      updated <- consume acc event
      continue next updated
    special name next
      | token == name = accept (SpecialSemi (offset+count) next)
      | otherwise = bad "unexpected section delimiter"
    dataSection
      | token == "DATA" = emit BeginData DataSuffix
      | otherwise = bad "expected DATA section"
    record kind
      | validName token = emit (BeginRecord kind (B.copy token)) (RecordOpen kind)
      | otherwise = bad "expected record name"
    parameters arguments resume next =
      S.stepWith (failure . ParameterError)
        (\updated output -> continue (if S.complete updated then next else resume updated) output)
        (\a event -> consume a (Parameter event)) acc arguments offset buffer start count
    digit c = c >= 48 && c <= 57
{-# INLINE stepWith #-}

-- Digits have already been checked. Eighteen decimal digits fit in Word64;
-- convert once rather than allocating Integer arithmetic at every digit.
-- Longer source labels remain arbitrary precision, including leading zeros.
decimalLabel :: B.ByteString -> Integer
decimalLabel digits
  | B.length digits <= 18 = toInteger (B.foldl' stepDigit (0 :: Word64) digits)
  | otherwise = B.foldl' stepDigit 0 digits
  where
    stepDigit n b = n*10 + fromIntegral (b-48)

validName :: B.ByteString -> Bool
validName spelling = case B.uncons body of
  Just (first, rest) -> upper first && B.all (\c -> upper c || c >= 48 && c <= 57) rest
  Nothing -> False
  where
    body = if B.take 1 spelling == "!" then B.drop 1 spelling else spelling
    upper c = c >= 65 && c <= 90 || c == 95
