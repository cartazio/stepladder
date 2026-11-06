{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module StructureLaws (checkStructure) where

import Control.Monad (foldM, forM_, unless)
import qualified Data.ByteString as B
import Data.Functor.Identity (runIdentity)
import qualified Stepladder.Internal.Scanner as L
import qualified Stepladder.Internal.Incremental as I
import Stepladder.Internal.Structure

checkStructure :: IO ()
checkStructure = do
  forM_ [(B.empty,0,1), ("x",-1,1), ("x",1,1), ("x",0,0), ("x",0,2)] $ \(buffer,start,count) ->
    case runIdentity (step (\() _ -> error "invalid span emitted an event") () initial 7 buffer start count) of
      Left (StructureError 7 "invalid token span") -> pure ()
      _ -> fail "invalid span did not return a structural error"
  let aggregate = AggregateAt Root 0
      typed = TypedAt aggregate 1 "LENGTH_MEASURE"
      expected = [OpenAggregate Root 0, atom aggregate 0 "1.",
                  OpenTyped aggregate 1 "LENGTH_MEASURE", atom typed 0 "2.",
                  CloseTyped aggregate 1, CloseAggregate Root 0 2,
                  OpenAggregate Root 1, CloseAggregate Root 1 0,
                  atom Root 2 "$", EndArguments 3]
  unless (parse "(1.,LENGTH_MEASURE(2.)),(),$)" == Right expected) $
    fail "shared structural paths or argument indices"
  unless (parse ")" == Right [EndArguments 0]) (fail "empty record arguments")
  forM_ [")", "(1.,LENGTH_MEASURE(2.)),(),$)", "'it''s',#42,.T.,*)",
         "'\\PA\\\\S\\'',/*split*/(1.0E-3,2.))"] $ \source -> do
    let expectedEvents = parse source
    forM_ [0 .. B.length source] $ \cut ->
      unless (parseChunks [B.take cut source, B.empty, B.drop cut source] == expectedEvents) $
        fail ("lexer/structure chunk composition: " ++ show (source, cut))
    unless (parseChunks (map B.singleton (B.unpack source)) == expectedEvents) $
      fail "bytewise lexer/structure composition"
  forM_ [",)", "1.,)", "T())", "T(1.,2.))", "(1.)) extra", "1. 2.)", "(1.)", "T", "T 1.)"] $ \source ->
    case parse source of
      Left _ -> pure ()
      Right _ -> fail ("accepted malformed argument structure: " ++ show source)
  forM_ [0..100] $ \depth -> do
    let source = B.replicate depth 40 <> "#42" <> B.replicate (depth+1) 41
    case parse source of
      Right events -> unless (length events == 2*depth+2) (fail "nested event count")
      Left err -> fail err
  putStrLn "structural stream: shared paths, nested and empty aggregates, typed arity, separators and completion passed"
  where
    atom path index spelling = Atom path index spelling 0 (B.length spelling)

-- Normalize only test events so equality compares spellings, not buffer slices.
parse :: B.ByteString -> Either String [Event]
parse source = do
  tape <- either (Left . show) Right (L.scan source)
  let consume events event = pure (normalize event : events)
      feed (state, events) index = case L.tokenAt tape index of
        Nothing -> Left "token bounds"
        Just token -> either (Left . show) Right $
          runIdentity (step consume events state index token 0 (B.length token))
  (state, events) <- foldM feed (initial, []) [0 .. L.tokenCount tape-1]
  either (Left . show) Right (finish (B.length source) state)
  pure (reverse events)

parseChunks :: [B.ByteString] -> Either String [Event]
parseChunks chunks = do
  let consume (state, events) offset buffer start count =
        either (Left . show) Right $ runIdentity $
          step (\es event -> pure (normalize event : es)) events state offset buffer start count
      feed (lexer, state) chunk = do
        result <- I.feedSpansM consume state lexer chunk
        either (Left . show) Right result
  (lexer, state) <- foldM feed (I.initial, (initial, [])) chunks
  result <- I.finishSpansM consume state lexer
  (final, events) <- either (Left . show) Right result
  either (Left . show) Right (finish 0 final)
  pure (reverse events)

normalize :: Event -> Event
normalize (Atom path index buffer start count) = Atom path index (B.copy (B.take count (B.drop start buffer))) 0 count
normalize other = other
