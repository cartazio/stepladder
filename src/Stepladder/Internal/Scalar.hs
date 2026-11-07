-- Author: Carter Schonwald
-- A complete atomic parameter. Nesting belongs to the grammar, not this type.
module Stepladder.Internal.Scalar (Scalar(..), ScalarCases(..), scalarCases, eliminateScalar, toValue) where

import Data.Text (Text)
import Data.Int (Int64)
import Stepladder.Types (EntityId(..))
import qualified Stepladder.Types as Surface

data Scalar
  = IntegerValue !Integer
  | Integer64 {-# UNPACK #-} !Int64
  | RealValue !Text
  | StringValue !Text
  | BinaryValue !Text
  | Reference !EntityId
  | Reference64 {-# UNPACK #-} !Int64
  | Enumeration !Text
  | Omitted
  | Derived
  deriving (Eq, Show)

-- The producer chooses a case; the consumer owns its result representation.
data ScalarCases r = ScalarCases
  { integerCase :: Integer -> r
  , integer64Case :: Int64 -> r
  , realCase :: Text -> r
  , stringCase :: Text -> r
  , binaryCase :: Text -> r
  , referenceCase :: Int64 -> r
  , largeReferenceCase :: Integer -> r
  , enumerationCase :: Text -> r
  , omittedCase :: r
  , derivedCase :: r
  }

-- Push the consumer into each producer branch. Keep the mapping visible at
-- call sites so a decoder can select a continuation without building a record.
-- Result fields stay lazy: an unselected branch must not run.
instance Functor ScalarCases where
  fmap consume cases = ScalarCases
    { integerCase = consume . integerCase cases
    , integer64Case = consume . integer64Case cases
    , realCase = consume . realCase cases
    , stringCase = consume . stringCase cases
    , binaryCase = consume . binaryCase cases
    , referenceCase = consume . referenceCase cases
    , largeReferenceCase = consume . largeReferenceCase cases
    , enumerationCase = consume . enumerationCase cases
    , omittedCase = consume (omittedCase cases)
    , derivedCase = consume (derivedCase cases)
    }
  {-# INLINE fmap #-}

scalarCases :: ScalarCases Scalar
scalarCases = ScalarCases IntegerValue Integer64 RealValue StringValue BinaryValue
  Reference64 (Reference . EntityId) Enumeration Omitted Derived
{-# INLINE scalarCases #-}

eliminateScalar :: ScalarCases r -> Scalar -> r
eliminateScalar cases scalar = case scalar of
  IntegerValue n -> integerCase cases n
  Integer64 n -> integer64Case cases n
  RealValue text -> realCase cases text
  StringValue text -> stringCase cases text
  BinaryValue text -> binaryCase cases text
  Reference (EntityId n) -> largeReferenceCase cases n
  Reference64 n -> referenceCase cases n
  Enumeration text -> enumerationCase cases text
  Omitted -> omittedCase cases
  Derived -> derivedCase cases
{-# INLINE eliminateScalar #-}

-- The recursive AST is an optional consumer of scalar decoding.
toValue :: Scalar -> Surface.Value
toValue scalar = case scalar of
  IntegerValue number -> Surface.IntegerValue number
  Integer64 number -> Surface.IntegerValue (toInteger number)
  RealValue spelling -> Surface.RealValue spelling
  StringValue text -> Surface.StringValue text
  BinaryValue bits -> Surface.BinaryValue bits
  Reference identifier -> Surface.Reference identifier
  Reference64 identifier -> Surface.Reference (EntityId (toInteger identifier))
  Enumeration name -> Surface.Enumeration name
  Omitted -> Surface.Omitted
  Derived -> Surface.Derived
{-# INLINE toValue #-}
