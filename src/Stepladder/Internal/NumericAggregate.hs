{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Direct typed aggregate construction over the shared token tape. No Core
-- values, boxed-number list, or retained decimal spelling is constructed.
module Stepladder.Internal.NumericAggregate (realArrayAt, AggregateError(..)) where

import Control.Monad.STE
import qualified Data.ByteString as B
import Data.Primitive.PrimArray (PrimArray)
import qualified Stepladder.Internal.Arena as A
import Stepladder.Internal.Decimal (decodeReal)
import Stepladder.Internal.Label (decimalLabelCases)
import qualified Stepladder.Internal.Scanner as L

-- | Token indices; callers retain the tape's mapping to logical byte offsets.
data AggregateError = ExpectedOpen !Int | ExpectedNumber !Int | ExpectedSeparator !Int
  deriving (Eq, Show)

-- | Consume one parenthesized aggregate and return its first unconsumed token.
-- INTEGER tokens are admitted as REAL values and rounded once to binary64.
-- Empty aggregates are syntactically valid; schema cardinality and finite-value
-- checks are separate. Construction aborts on the first invalid token.
realArrayAt :: L.TokenTape -> Int -> Either AggregateError (PrimArray Double, Int)
realArrayAt tape start = A.buildPrimWith $ \buffer ->
  if L.tokenAt tape start /= Just "(" then throwSTE (ExpectedOpen start)
  else if L.tokenAt tape (start+1) == Just ")" then pure (start+2)
  else numbers buffer (start+1)
  where
    numbers :: A.Buffer s Double -> Int -> STE AggregateError s Int
    numbers buffer !index = case L.tokenAt tape index of
      Nothing -> throwSTE (ExpectedNumber index)
      Just token -> do
        value <- numeric index token
        _ <- A.append buffer value
        case L.tokenAt tape (index+1) of
          Just ")" -> pure (index+2)
          Just "," -> numbers buffer (index+2)
          _ -> throwSTE (ExpectedSeparator (index+1))
    numeric :: Int -> B.ByteString -> STE AggregateError s Double
    numeric index token
      | B.elem 46 token = case decodeReal token of
          Left _ -> throwSTE (ExpectedNumber index)
          Right !value -> pure value
      | otherwise = case B.uncons token of
          Just (45, digits) -> integer (negate . fromIntegral) (negate . fromInteger) digits
          Just (43, digits) -> integer fromIntegral fromInteger digits
          _ -> integer fromIntegral fromInteger token
      where
        integer small large = decimalLabelCases (throwSTE (ExpectedNumber index))
          (\n -> let !value = small n in pure value)
          (\n -> let !value = large n in pure value)
