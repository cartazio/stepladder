{-# LANGUAGE BangPatterns, RankNTypes, ScopedTypeVariables, OverloadedStrings #-}
-- Author: Carter Schonwald
-- Schema constructors driven by committed structure events. The chunk runner
-- handles one parenthesized argument group, not a complete exchange document.
module Stepladder.Model.EventDecoder
  ( Decoder, DecodeError(..), decodeCompleteArgumentChunks
  , text, textValue, real, integer64, integralNumber, reference, optional, derivedOr, packedArray, array, singletonArray, arguments
  , failure, symbol, enumeration, select, boolean, logical, number, binary, real1To3
  ) where

import Control.Monad (foldM)
import Control.Monad.STE
import qualified Data.ByteString as B
import Data.Primitive.SmallArray (sizeofSmallArray, indexSmallArray)
import Stepladder.Internal.EventDecoder
import qualified Stepladder.Internal.Structure as S
import qualified Stepladder.Internal.Incremental as I

data Construction s a = Opening !(Construction s a)
                      | Reading !S.Structure (S.Event -> STE DecodeError s (Construction s a))
                      | Complete !a

decodeCompleteArgumentChunks :: forall a. (forall s. Decoder s a) -> [B.ByteString] -> Either DecodeError a
decodeCompleteArgumentChunks decoder chunks = handleSTE id $ do
  ready <- run decoder (pure . Reading S.initial) (pure . Complete)
  (lexer, state) <- foldM chunk (I.initial, Opening ready) chunks
  ended <- I.finishSpansM token state lexer >>= either (throwSTE . Expected . show) pure
  case ended of
    Complete value -> pure value
    _ -> throwSTE (Expected "complete argument group")
  where
    chunk :: (I.Lexer, Construction s a) -> B.ByteString -> STE DecodeError s (I.Lexer, Construction s a)
    chunk (lexer, state) bytes = I.feedSpansM token state lexer bytes
      >>= either (throwSTE . Expected . show) pure
    token :: Construction s a -> Int -> B.ByteString -> Int -> Int -> STE DecodeError s (Construction s a)
    token state offset bytes begin count = case state of
      Opening ready
        | count == 1 && B.index bytes begin == 40 -> pure ready
        | otherwise -> throwSTE (Expected "argument opening parenthesis")
      Reading structure resume -> S.stepWith (throwSTE . Expected . show)
        (\next updated -> case (S.complete next, updated) of
          (True, Complete value) -> pure (Complete value)
          (False, Reading _ following) -> pure (Reading next following)
          _ -> throwSTE (Expected "decoder completion at argument closure"))
        consume (Reading structure resume) structure offset bytes begin count
      Complete _ -> throwSTE (Expected "end of argument input")
    consume (Reading _ resume) event = resume event
    consume _ _ = throwSTE (Expected "end of decoded value")

singletonArray :: Decoder s a -> Decoder s a
singletonArray element = do
  values <- array element
  if sizeofSmallArray values == 1
    then pure (indexSmallArray values 0)
    else failure ("exactly one aggregate element; actual count: " ++ show (sizeofSmallArray values))
