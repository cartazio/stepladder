{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE PatternSynonyms #-}
{-# LANGUAGE ViewPatterns #-}
{-# LANGUAGE RankNTypes #-}
-- Author: Carter Schonwald
-- Part 21 document framing over committed lexical spans. Scalar spelling and
-- schema checking are consumer responsibilities. This covers the same section
-- forms as Reader; it does not add Edition 3 anchors, references or signatures.
module Stepladder.Internal.DocumentStream
  ( Document, initial, step, stepWith, stepC, stepParametersC, finish, Event(..), pattern BeginEntity, RecordKind(..), Error(..) ) where

import qualified Data.ByteString as B
import Stepladder.Internal.Label
import qualified Stepladder.Internal.Structure as S

data RecordKind = HeaderRecord | SimpleRecord | ComplexRecord deriving (Eq, Show)
data Event
  = BeginData | BeginDataParameters | EndData
  | BeginEntityLabel !Label | EndEntity
  | BeginRecord !RecordKind !B.ByteString | EndRecord
  | Parameter !S.Event | EndDocument
  deriving (Eq, Show)

pattern BeginEntity :: Integer -> Event
pattern BeginEntity n <- BeginEntityLabel (labelInteger -> n) where
  BeginEntity n = BeginEntityLabel (fromIntegerLabel n)
{-# COMPLETE BeginData, BeginDataParameters, EndData, BeginEntity, EndEntity, BeginRecord, EndRecord, Parameter, EndDocument #-}

-- Record mode stays in the constructor tag throughout parameter parsing, rather
-- than occupying a field in every state and transition continuation.
data Document
  = Magic | Header | Headers | FirstData | DataSuffix | Entities | AfterData
  | SpecialSemi !Int !Document | EntityEquals | EntityBody
  | ComplexFirst | ComplexMore | EntitySemi
  | RecordOpen !RecordKind
  | HeaderParameters !S.Structure | SimpleParameters !S.Structure | ComplexParameters !S.Structure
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

stepWith :: Monad m
         => (Error -> m r) -> (Document -> a -> m r)
         -> (a -> Event -> m a) -> a -> Document
         -> Int -> B.ByteString -> Int -> Int -> m r
stepWith failure success consume = stepC failure success
  (\acc event next -> consume acc event >>= next)

stepC :: (Error -> m r) -> (Document -> a -> m r)
      -> (forall q. a -> Event -> (a -> m q) -> m q)
      -> a -> Document -> Int -> B.ByteString -> Int -> Int -> m r
stepC failure success consume =
  stepParametersC failure success consume (forwardParameter consume)

-- | Route structural parameters directly to their consumer. The ordinary
-- document event interface above wraps them only when its caller needs that sum.
stepParametersC :: (Error -> m r) -> (Document -> a -> m r)
                -> (forall q. a -> Event -> (a -> m q) -> m q)
                -> (forall q. a -> S.Event -> (a -> m q) -> m q)
                -> a -> Document -> Int -> B.ByteString -> Int -> Int -> m r
stepParametersC failure success consume consumeParameter !acc state offset buffer start count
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
        | B.head token == 35 -> decimalLabelWith (bad "expected entity instance or ENDSEC")
            (\label -> emit (BeginEntityLabel label) EntityEquals) (B.tail token)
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
        | token == "(" -> accept $ case kind of
            HeaderRecord -> HeaderParameters S.initial
            SimpleRecord -> SimpleParameters S.initial
            ComplexRecord -> ComplexParameters S.initial
        | otherwise -> bad "expected record opening parenthesis"
      HeaderParameters arguments -> recordParameters arguments HeaderParameters (RecordSemi HeaderRecord)
      SimpleParameters arguments -> recordParameters arguments SimpleParameters (RecordSemi SimpleRecord)
      ComplexParameters arguments -> recordParameters arguments ComplexParameters ComplexMore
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
    emit !event !next = consume acc event (continue next)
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
      S.stepC (failure . ParameterError)
        (\updated output -> continue (if S.complete updated then next else resume updated) output)
        consumeParameter acc arguments offset buffer start count
    recordParameters arguments resume next =
      S.stepC (failure . ParameterError)
        (\updated output -> if S.complete updated
          then consume output EndRecord (continue next)
          else continue (resume updated) output)
        consumeParameter acc arguments offset buffer start count

forwardParameter :: (forall q. a -> Event -> (a -> m q) -> m q)
                 -> a -> S.Event -> (a -> m r) -> m r
forwardParameter consume acc event next =
  let !wrapped = Parameter event in consume acc wrapped next

validName :: B.ByteString -> Bool
validName spelling = case B.uncons body of
  Just (first, rest) -> upper first && B.all (\c -> upper c || c >= 48 && c <= 57) rest
  Nothing -> False
  where
    body = if B.take 1 spelling == "!" then B.drop 1 spelling else spelling
    upper c = c >= 65 && c <= 90 || c == 95
