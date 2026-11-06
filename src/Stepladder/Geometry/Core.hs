-- | Decode geometric coordinate aggregates directly from packed Core views.
-- Units and coordinate frames remain the responsibility of the containing
-- schema representation. No entity identity is inferred from equal coordinates.
module Stepladder.Geometry.Core
  ( CoordinateError(..), decodePoint1, decodePoint2, decodePoint3 ) where

import qualified Data.Text.Encoding as Text
import Stepladder.Core
import Stepladder.Geometry
import Stepladder.Numeric (RealError, decodeReal, isFiniteReal)

-- | Component indices are zero-based. Numeric range failures are explicit:
-- a finite STEP number may lie outside the binary64 representation.
data CoordinateError
  = ExpectedCoordinateAggregate
  | CoordinateDimension !Int !Int -- ^ Expected, actual.
  | ExpectedCoordinateNumber !Int
  | MalformedCoordinateReal !Int !RealError
  | CoordinateOutOfRange !Int
  deriving (Eq, Show)

decodePoint1 :: CoreValue -> Either CoordinateError Point1
decodePoint1 value = do
  fields <- coordinates 1 value
  Point1 <$> component fields 0
{-# INLINE decodePoint1 #-}

decodePoint2 :: CoreValue -> Either CoordinateError Point2
decodePoint2 value = do
  fields <- coordinates 2 value
  Point2 <$> component fields 0 <*> component fields 1
{-# INLINE decodePoint2 #-}

decodePoint3 :: CoreValue -> Either CoordinateError Point3
decodePoint3 value = do
  fields <- coordinates 3 value
  Point3 <$> component fields 0 <*> component fields 1 <*> component fields 2
{-# INLINE decodePoint3 #-}

coordinates :: Int -> CoreValue -> Either CoordinateError CoreValues
coordinates expected value = case viewCoreValue value of
  AggregateView fields
    | actual == expected -> Right fields
    | otherwise -> Left (CoordinateDimension expected actual)
    where actual = coreValuesLength fields
  _ -> Left ExpectedCoordinateAggregate
{-# INLINE coordinates #-}

component :: CoreValues -> Int -> Either CoordinateError Double
component fields index = case coreValueAt fields index of
  Just value -> case viewCoreValue value of
    IntegerView number -> finite (fromInteger number)
    RealView spelling -> case decodeReal (Text.encodeUtf8 spelling) of
      Left failure -> Left (MalformedCoordinateReal index failure)
      Right number -> finite number
    _ -> Left (ExpectedCoordinateNumber index)
  Nothing -> Left (ExpectedCoordinateNumber index)
  where
    finite number
      | isFiniteReal number = Right number
      | otherwise = Left (CoordinateOutOfRange index)
{-# INLINE component #-}
