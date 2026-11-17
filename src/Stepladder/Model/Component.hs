{-# LANGUAGE GADTs, RankNTypes, OverloadedStrings #-}
-- Author: Carter Schonwald
-- Typed component contributions share one surrounding source identity. This
-- representation does not assert that a component set is an EXPRESS instance.
module Stepladder.Model.Component
  ( Field(..), Component(..), decode, encode, encodeWith, encodeField, lookupComponent ) where

import qualified Data.ByteString as B
import Data.Primitive.SmallArray
import Data.Type.Equality (TestEquality(..), (:~:)(Refl))
import qualified Stepladder.Model.EventDecoder as D
import qualified Stepladder.Model.RecordDecoder as R
import qualified Stepladder.Model.Encoder as E

-- Only generated fields that can be derived need this distinction. Optional
-- supplied fields use Field (Maybe a), preserving '*' versus '$'.
data Field a = Derived | Supplied !a
  deriving (Eq, Show)

data Component tag where
  Component :: !(tag a) -> !a -> Component tag

decode :: (forall r. B.ByteString -> r -> (forall a. tag a -> r) -> r)
       -> (forall a. tag a -> D.Decoder s a)
       -> R.Records s (SmallArray (Component tag))
decode lookupTag decoder = R.collect $ \name ->
  lookupTag name Nothing (\tag -> Just (Component tag <$> decoder tag))

encode :: (forall a. tag a -> a -> E.Builder) -> SmallArray (Component tag) -> E.Builder
encode encoder = E.components (\(Component tag value) -> encoder tag value)

-- | Effectful component encoding: checked edition writers can report failure
-- before publishing an exchange, without changing component identity/storage.
encodeWith :: Applicative f => (forall a. tag a -> a -> f E.Builder)
           -> SmallArray (Component tag) -> f E.Builder
encodeWith encoder values = E.components id <$> traverse
  (\(Component tag value) -> encoder tag value) values

encodeField :: (a -> E.Builder) -> Field a -> E.Builder
encodeField _ Derived = E.symbol "*"
encodeField encoder (Supplied value) = encoder value

lookupComponent :: TestEquality tag => tag a -> SmallArray (Component tag) -> Maybe a
lookupComponent wanted values = go 0
  where
    go index
      | index == sizeofSmallArray values = Nothing
      | otherwise = case indexSmallArray values index of
          Component tag value -> case testEquality wanted tag of
            Just Refl -> Just value
            Nothing -> go (index + 1)
