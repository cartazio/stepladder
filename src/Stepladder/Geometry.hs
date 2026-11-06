{-# LANGUAGE DerivingVia #-}
{-# LANGUAGE FunctionalDependencies #-}
{-# LANGUAGE TypeFamilies #-}
-- | Binary64 coordinates, distinct from STEP entity identity. Units and frames
-- belong to the containing representation context.
--
-- Small values have direct unpacked fields. Storable vectors interleave
-- coordinates; unboxed vectors store one flat array per coordinate.
-- Arithmetic vectors are displacements, not STEP VECTOR entities.
module Stepladder.Geometry
  ( Point1(..), Point2(..), Point3(..)
  , Vec1(..), Vec2(..), Vec3(..)
  , Affine(..)
  , encodePoint1, encodePoint2, encodePoint3
  ) where

import Data.ByteString.Builder (Builder, char8)
import qualified Data.Vector.Generic as G
import qualified Data.Vector.Generic.Mutable as M
import qualified Data.Vector.Unboxed as U
import Foreign.Storable (Storable(..))
import Stepladder.Numeric (encodeReal)

data Point1 = Point1 {-# UNPACK #-} !Double
  deriving (Eq, Show)

instance Storable Point1 where
  sizeOf _ = 8
  alignment _ = alignment (0 :: Double)
  peek p = Point1 <$> peekByteOff p 0
  poke p (Point1 x) = pokeByteOff p 0 x
  {-# INLINE peek #-}
  {-# INLINE poke #-}

instance U.IsoUnbox Point1 Double where
  toURepr (Point1 x) = x
  fromURepr x = Point1 x
  {-# INLINE toURepr #-}
  {-# INLINE fromURepr #-}

newtype instance U.MVector s Point1 = MV_Point1 (U.MVector s Double)
newtype instance U.Vector Point1 = V_Point1 (U.Vector Double)
deriving via (U.As Point1 Double) instance M.MVector U.MVector Point1
deriving via (U.As Point1 Double) instance G.Vector U.Vector Point1
instance U.Unbox Point1

data Point2 = Point2 {-# UNPACK #-} !Double {-# UNPACK #-} !Double
  deriving (Eq, Show)

instance Storable Point2 where
  sizeOf _ = 16
  alignment _ = alignment (0 :: Double)
  peek p = Point2 <$> peekByteOff p 0 <*> peekByteOff p 8
  poke p (Point2 x y) = pokeByteOff p 0 x >> pokeByteOff p 8 y
  {-# INLINE peek #-}
  {-# INLINE poke #-}

instance U.IsoUnbox Point2 (Double, Double) where
  toURepr (Point2 x y) = (x, y)
  fromURepr (x, y) = Point2 x y
  {-# INLINE toURepr #-}
  {-# INLINE fromURepr #-}

newtype instance U.MVector s Point2 = MV_Point2 (U.MVector s (Double, Double))
newtype instance U.Vector Point2 = V_Point2 (U.Vector (Double, Double))
deriving via (U.As Point2 (Double, Double)) instance M.MVector U.MVector Point2
deriving via (U.As Point2 (Double, Double)) instance G.Vector U.Vector Point2
instance U.Unbox Point2

data Point3 = Point3 {-# UNPACK #-} !Double {-# UNPACK #-} !Double {-# UNPACK #-} !Double
  deriving (Eq, Show)

instance Storable Point3 where
  sizeOf _ = 24
  alignment _ = alignment (0 :: Double)
  peek p = Point3 <$> peekByteOff p 0 <*> peekByteOff p 8 <*> peekByteOff p 16
  poke p (Point3 x y z) = pokeByteOff p 0 x >> pokeByteOff p 8 y >> pokeByteOff p 16 z
  {-# INLINE peek #-}
  {-# INLINE poke #-}

instance U.IsoUnbox Point3 (Double, Double, Double) where
  toURepr (Point3 x y z) = (x, y, z)
  fromURepr (x, y, z) = Point3 x y z
  {-# INLINE toURepr #-}
  {-# INLINE fromURepr #-}

newtype instance U.MVector s Point3 = MV_Point3 (U.MVector s (Double, Double, Double))
newtype instance U.Vector Point3 = V_Point3 (U.Vector (Double, Double, Double))
deriving via (U.As Point3 (Double, Double, Double)) instance M.MVector U.MVector Point3
deriving via (U.As Point3 (Double, Double, Double)) instance G.Vector U.Vector Point3
instance U.Unbox Point3

data Vec1 = Vec1 {-# UNPACK #-} !Double
  deriving (Eq, Show)

instance Storable Vec1 where
  sizeOf _ = 8
  alignment _ = alignment (0 :: Double)
  peek p = Vec1 <$> peekByteOff p 0
  poke p (Vec1 x) = pokeByteOff p 0 x
  {-# INLINE peek #-}
  {-# INLINE poke #-}

instance U.IsoUnbox Vec1 Double where
  toURepr (Vec1 x) = x
  fromURepr x = Vec1 x
  {-# INLINE toURepr #-}
  {-# INLINE fromURepr #-}

newtype instance U.MVector s Vec1 = MV_Vec1 (U.MVector s Double)
newtype instance U.Vector Vec1 = V_Vec1 (U.Vector Double)
deriving via (U.As Vec1 Double) instance M.MVector U.MVector Vec1
deriving via (U.As Vec1 Double) instance G.Vector U.Vector Vec1
instance U.Unbox Vec1

data Vec2 = Vec2 {-# UNPACK #-} !Double {-# UNPACK #-} !Double
  deriving (Eq, Show)

instance Storable Vec2 where
  sizeOf _ = 16
  alignment _ = alignment (0 :: Double)
  peek p = Vec2 <$> peekByteOff p 0 <*> peekByteOff p 8
  poke p (Vec2 x y) = pokeByteOff p 0 x >> pokeByteOff p 8 y
  {-# INLINE peek #-}
  {-# INLINE poke #-}

instance U.IsoUnbox Vec2 (Double, Double) where
  toURepr (Vec2 x y) = (x, y)
  fromURepr (x, y) = Vec2 x y
  {-# INLINE toURepr #-}
  {-# INLINE fromURepr #-}

newtype instance U.MVector s Vec2 = MV_Vec2 (U.MVector s (Double, Double))
newtype instance U.Vector Vec2 = V_Vec2 (U.Vector (Double, Double))
deriving via (U.As Vec2 (Double, Double)) instance M.MVector U.MVector Vec2
deriving via (U.As Vec2 (Double, Double)) instance G.Vector U.Vector Vec2
instance U.Unbox Vec2

data Vec3 = Vec3 {-# UNPACK #-} !Double {-# UNPACK #-} !Double {-# UNPACK #-} !Double
  deriving (Eq, Show)

instance Storable Vec3 where
  sizeOf _ = 24
  alignment _ = alignment (0 :: Double)
  peek p = Vec3 <$> peekByteOff p 0 <*> peekByteOff p 8 <*> peekByteOff p 16
  poke p (Vec3 x y z) = pokeByteOff p 0 x >> pokeByteOff p 8 y >> pokeByteOff p 16 z
  {-# INLINE peek #-}
  {-# INLINE poke #-}

instance U.IsoUnbox Vec3 (Double, Double, Double) where
  toURepr (Vec3 x y z) = (x, y, z)
  fromURepr (x, y, z) = Vec3 x y z
  {-# INLINE toURepr #-}
  {-# INLINE fromURepr #-}

newtype instance U.MVector s Vec3 = MV_Vec3 (U.MVector s (Double, Double, Double))
newtype instance U.Vector Vec3 = V_Vec3 (U.Vector (Double, Double, Double))
deriving via (U.As Vec3 (Double, Double, Double)) instance M.MVector U.MVector Vec3
deriving via (U.As Vec3 (Double, Double, Double)) instance G.Vector U.Vector Vec3
instance U.Unbox Vec3

-- | Points subtract to displacements; translation produces a point.
-- Floating-point rounding applies to these operations.
class Affine point vector | point -> vector, vector -> point where
  (.-.) :: point -> point -> vector
  (.+^) :: point -> vector -> point
  (.-^) :: point -> vector -> point

infixl 6 .-., .+^, .-^

instance Affine Point1 Vec1 where
  Point1 x .-. Point1 u = Vec1 (x-u)
  Point1 x .+^ Vec1 u = Point1 (x+u)
  Point1 x .-^ Vec1 u = Point1 (x-u)
  {-# INLINE (.-.) #-}
  {-# INLINE (.+^) #-}
  {-# INLINE (.-^) #-}

-- | Encode a coordinate aggregate. Finite-value checking is separate.
encodePoint1 :: Point1 -> Builder
encodePoint1 (Point1 x) = char8 '(' <> encodeReal x <> char8 ')'

instance Affine Point2 Vec2 where
  Point2 x y .-. Point2 u v = Vec2 (x-u) (y-v)
  Point2 x y .+^ Vec2 u v = Point2 (x+u) (y+v)
  Point2 x y .-^ Vec2 u v = Point2 (x-u) (y-v)
  {-# INLINE (.-.) #-}
  {-# INLINE (.+^) #-}
  {-# INLINE (.-^) #-}

-- | Encode a coordinate aggregate. Finite-value checking is separate.
encodePoint2 :: Point2 -> Builder
encodePoint2 (Point2 x y) = char8 '(' <> encodeReal x <> char8 ',' <> encodeReal y <> char8 ')'

instance Affine Point3 Vec3 where
  Point3 x y z .-. Point3 u v w = Vec3 (x-u) (y-v) (z-w)
  Point3 x y z .+^ Vec3 u v w = Point3 (x+u) (y+v) (z+w)
  Point3 x y z .-^ Vec3 u v w = Point3 (x-u) (y-v) (z-w)
  {-# INLINE (.-.) #-}
  {-# INLINE (.+^) #-}
  {-# INLINE (.-^) #-}

-- | Encode a coordinate aggregate. Finite-value checking is separate.
encodePoint3 :: Point3 -> Builder
encodePoint3 (Point3 x y z) = char8 '(' <> encodeReal x <> char8 ',' <> encodeReal y <> char8 ',' <> encodeReal z <> char8 ')'
