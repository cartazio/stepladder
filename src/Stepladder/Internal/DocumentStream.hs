{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE PatternSynonyms #-}
{-# LANGUAGE ViewPatterns #-}
{-# LANGUAGE RankNTypes #-}
{-# LANGUAGE UnboxedTuples #-}
{-# LANGUAGE UnboxedSums #-}
{-# LANGUAGE MagicHash #-}
{-# LANGUAGE CPP #-}
-- Author: Carter Schonwald
-- Part 21 document framing over committed lexical spans. Scalar spelling and
-- schema checking are consumer responsibilities. This covers the same section
-- forms as Reader; it does not add Edition 3 anchors, references or signatures.
module Stepladder.Internal.DocumentStream
  ( Document, initial, step, stepWith, stepC, stepParametersC, finish, Event(..), pattern BeginEntity, RecordKind(..), Error(..)
  , recognize, Transition, pattern Rejected, pattern Advanced, pattern Emitted
  , pattern ParameterEmitted, pattern RecordClosed ) where

import qualified Data.ByteString as B
import Stepladder.Internal.Label
import qualified Stepladder.Internal.Structure as S
#ifdef RECORD_EVENTS
import Debug.Trace (traceEvent)
#endif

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
-- Prioritize steady-state parameter/record/entity dispatch in the direct pointer
-- tags. This is an importance ordering, not a measured census of every state.
-- The shared-handoff generator copies this declaration without changing it.
data Document
  = SimpleParameters !S.Structure | ComplexParameters !S.Structure
  | RecordOpen !RecordKind
  | Entities | EntityEquals | EntityBody
  | RecordSemi !RecordKind | ComplexMore | EntitySemi | ComplexFirst
  | HeaderParameters !S.Structure | Headers
  | DataParameters !S.Structure | DataSuffix | DataSemi | AfterData
  | SpecialSemi !Int !Document | FirstData | Header | Magic | Done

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
stepParametersC failure success consume consumeParameter !acc document offset buffer start count =
  case recognize document offset buffer start count of
    Rejected err -> failure err
    Advanced next -> success next acc
    Emitted event next -> consume acc event (\ !updated -> success next updated)
    ParameterEmitted event next -> consumeParameter acc event (\ !updated -> success next updated)
    RecordClosed event next -> consumeParameter acc event
      (\ !updated -> consume updated EndRecord (\ !final -> success next final))

-- A token either advances silently, emits a document event, emits a parameter,
-- or emits a final parameter followed by EndRecord. Adapters sequence effects.
type Transition = (# Error | Document | (# Event, Document #)
                   | (# S.Event, Document #) | (# S.Event, Document #) #)

pattern Rejected :: Error -> Transition
pattern Rejected err <- (# err | | | | #) where
  Rejected !err = (# err | | | | #)

pattern Advanced :: Document -> Transition
pattern Advanced next <- (# | next | | | #) where
  Advanced !next = (# | next | | | #)

pattern Emitted :: Event -> Document -> Transition
pattern Emitted event next <- (# | | (# event, next #) | | #) where
  Emitted !event !next = (# | | (# event, next #) | | #)

pattern ParameterEmitted :: S.Event -> Document -> Transition
pattern ParameterEmitted event next <- (# | | | (# event, next #) | #) where
  ParameterEmitted !event !next = (# | | | (# event, next #) | #)

pattern RecordClosed :: S.Event -> Document -> Transition
pattern RecordClosed event next <- (# | | | | (# event, next #) #) where
  RecordClosed !event !next = (# | | | | (# event, next #) #)
{-# COMPLETE Rejected, Advanced, Emitted, ParameterEmitted, RecordClosed #-}

recognize :: Document -> Int -> B.ByteString -> Int -> Int -> Transition
recognize state offset buffer start count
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
      FirstData -> dataSection ()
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
        | B.head token == 35 -> case decimalLabel# (B.tail token) of
            (# (# #) | | #) -> bad "expected entity instance or ENDSEC"
            (# | small | #) -> emit (BeginEntityLabel (SmallLabel small)) EntityEquals
            (# | | large #) -> emit (BeginEntityLabel (LargeLabel large)) EntityEquals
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
            HeaderRecord ->
#ifdef RECORD_EVENTS
              case traceEvent ("cad.header.record.end byte=" ++ show offset) () of
                () -> accept Headers
#else
              accept Headers
#endif
            _ -> emit EndEntity Entities
        | otherwise -> bad "expected record terminator"
      AfterData
        | token == "END-ISO-10303-21" -> accept (SpecialSemi (offset+count) Done)
        | otherwise -> dataSection ()
      Done -> bad "trailing input after STEP document"
  where
    failure = Rejected
    accept = Advanced
    emit = Emitted
    -- Do not allocate an updateable slice thunk at every token. ByteString's
    -- total slice operations are safe even when the span guard rejects input.
    !token = B.take count (B.drop start buffer)
    bad message = failure (FramingError offset message)
    special name next
      | token == name = accept (SpecialSemi (offset+count) next)
      | otherwise = bad "unexpected section delimiter"
    dataSection ()
      | token == "DATA" = emit BeginData DataSuffix
      | otherwise = bad "expected DATA section"
    record kind
      | validName token = emit (BeginRecord kind (B.copy token)) (RecordOpen kind)
      | otherwise = bad "expected record name"
    parameters arguments resume next =
      case S.transition arguments offset buffer start count of
        S.Rejected err -> failure (ParameterError err)
        S.Advanced updated -> accept (if S.complete updated then next else resume updated)
        S.Emitted event updated -> ParameterEmitted event (if S.complete updated then next else resume updated)
    recordParameters arguments resume next =
      case S.transition arguments offset buffer start count of
        S.Rejected err -> failure (ParameterError err)
        S.Advanced updated -> accept (resume updated)
        S.Emitted event updated -> if S.complete updated
          then RecordClosed event next
          else ParameterEmitted event (resume updated)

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
