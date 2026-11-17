{-# LANGUAGE DerivingStrategies #-}
{-# LANGUAGE GeneralizedNewtypeDeriving #-}
{-# LANGUAGE RoleAnnotations #-}
{-# LANGUAGE DerivingVia #-}
{-# LANGUAGE TypeFamilies #-}
{-# LANGUAGE DataKinds, KindSignatures #-}
-- Author: Carter Schonwald
module Stepladder.Model.Types (Ref(..), TextValue(..), Logical(..), Number(..), Binary(..), ScalarAlgebra(..)) where

import Data.Int (Int64)
import Data.ByteString (ByteString)
import GHC.TypeLits (Symbol)
import Data.String (IsString(..))
import Data.Text (Text)
import qualified Data.Text as Text
import Data.ByteString.Short (ShortByteString)
import Data.Primitive.Types (Prim)
import Foreign.Storable (Storable)
import qualified Data.Vector.Generic as G
import qualified Data.Vector.Generic.Mutable as GM
import qualified Data.Vector.Unboxed as U

-- | Source identity, not geometry equality. Reference resolution and target
-- subtype checking are separate from parsing. Nominal role prevents coercing
-- an edge reference into a point reference merely because both use Int64.
type role Ref nominal
newtype Ref (entity :: Symbol) = Ref Int64
  deriving stock (Eq, Ord, Show)
  deriving newtype (Prim, Storable)

instance U.IsoUnbox (Ref entity) Int64 where
  toURepr (Ref identity) = identity
  fromURepr = Ref
newtype instance U.MVector s (Ref entity) = MutableRefs (U.MVector s Int64)
newtype instance U.Vector (Ref entity) = Refs (U.Vector Int64)
deriving via (U.As (Ref entity) Int64) instance GM.MVector U.MVector (Ref entity)
deriving via (U.As (Ref entity) Int64) instance G.Vector U.Vector (Ref entity)
instance U.Unbox (Ref entity)

-- | Text supplied by the exchange, or its explicit absence ('$'). An empty
-- string is supplied text. Loading an entity does not require naming it;
-- operations which need text and schema validation check presence separately.
-- Unpacking keeps supplied text in this constructor rather than a second box.
data TextValue = MissingText | SuppliedText {-# UNPACK #-} !Text
  deriving (Eq, Ord, Show)

instance IsString TextValue where
  fromString = SuppliedText . Text.pack

data Logical = FalseValue | UnknownValue | TrueValue
  deriving (Eq, Ord, Show, Enum, Bounded)

-- | NUMBER preserves integer values beyond binary64's exact-integer range.
data Number = IntegralNumber {-# UNPACK #-} !Int64
            | RealNumber {-# UNPACK #-} !Double
  deriving (Eq, Show)

-- | Bit count and packed bytes. No hexadecimal text is retained.
data Binary = Binary {-# UNPACK #-} !Int !ShortByteString
  deriving (Eq, Show)

-- Read-only projection of native scalar fields into a caller's result domain.
-- Reference observations carry existing IDs, never copied entities.
-- Schema rules and reference lookup remain in the validation environment.
data ScalarAlgebra result = ScalarAlgebra
  { scalarInteger :: Integer -> result
  , scalarReal :: Rational -> result
  , scalarFloat64 :: Double -> result
  , scalarLogical :: Logical -> result
  , scalarBinary :: Int -> ShortByteString -> result
  , scalarSingleton :: result -> result
  , scalarEnumeration :: ByteString -> ByteString -> result
  , scalarSelected :: ByteString -> result -> result
  , scalarAggregate :: [result] -> result
  , scalarReference :: Int64 -> result
  , scalarText :: Text -> result
  , scalarIndeterminate :: result
  }
