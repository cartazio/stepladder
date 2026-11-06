{-# LANGUAGE PatternSynonyms #-}
-- | Binary64 coordinates for geometric fields. These are values, not entity
-- identities: identical coordinates do not imply identical STEP entities.
-- Units and coordinate systems belong to the containing representation context.
--
-- The underlying @linear@ types provide affine operations, lenses, @Storable@
-- and unboxed-vector instances. A storable array uses 8, 16 or 24 bytes per
-- point; no list or per-coordinate pointer is stored in either packed layout.
-- This does not describe boxed collections: a SmallArray Point3 retained 88
-- bytes per point in the storage probe, versus 24 for either packed vector.
-- Keep bulk coordinates in packed arrays; these patterns are their value view.
-- Arithmetic vectors here are displacements, not the STEP VECTOR entity
-- (whose attributes are an orientation reference and a magnitude).
module Stepladder.Geometry
  ( Point1, pattern Point1, Point2, pattern Point2, Point3, pattern Point3
  , Point(..), V1(..), V2(..), V3(..)
  , (.-.), (.+^), (.-^)
  , encodePoint1, encodePoint2, encodePoint3
  ) where

import Data.ByteString.Builder (Builder, char8)
import Linear.Affine (Point(..), (.-.), (.+^), (.-^))
import Linear.V1 (V1(..))
import Linear.V2 (V2(..))
import Linear.V3 (V3(..))
import Stepladder.Numeric (encodeReal)

type Point1 = Point V1 Double
type Point2 = Point V2 Double
type Point3 = Point V3 Double

pattern Point1 :: Double -> Point1
pattern Point1 x = P (V1 x)
{-# COMPLETE Point1 #-}

pattern Point2 :: Double -> Double -> Point2
pattern Point2 x y = P (V2 x y)
{-# COMPLETE Point2 #-}

pattern Point3 :: Double -> Double -> Double -> Point3
pattern Point3 x y z = P (V3 x y z)
{-# COMPLETE Point3 #-}

-- | Encode the coordinate aggregate, without an entity name or identifier.
-- As with 'encodeReal', finite-value checking is a separate operation.
encodePoint1 :: Point1 -> Builder
encodePoint1 (Point1 x) = char8 '(' <> encodeReal x <> char8 ')'

-- | Encode a two-coordinate aggregate directly into the output builder.
encodePoint2 :: Point2 -> Builder
encodePoint2 (Point2 x y) = char8 '(' <> encodeReal x <> char8 ','
  <> encodeReal y <> char8 ')'

-- | Encode a three-coordinate aggregate directly into the output builder.
encodePoint3 :: Point3 -> Builder
encodePoint3 (Point3 x y z) = char8 '(' <> encodeReal x <> char8 ','
  <> encodeReal y <> char8 ',' <> encodeReal z <> char8 ')'
