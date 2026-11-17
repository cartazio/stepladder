{-# LANGUAGE GADTs, RankNTypes, ScopedTypeVariables #-}
-- Author: Carter Schonwald
-- Codec dictionaries for the existing indexed schema interface. These are not
-- semantic names or a replacement for symbol-indexed references/query tags.
module Stepladder.Model.Codec
  ( Codec(..), SomeCodec(..), Registry, schema, checks, declarationName, scalarField, nativeScalarField, unrepresentedFields ) where
import qualified Data.ByteString as B
import qualified Data.Map.Strict as Map
import Data.Typeable (Typeable, eqT)
import Data.Type.Equality (TestEquality(..))
import qualified Stepladder.Model.Decoder as D
import qualified Stepladder.Model.EventDecoder as Event
import qualified Stepladder.Model.Encoder as E
import qualified Stepladder.Model.Recovery as R
import qualified Stepladder.Model.Schema as S
import qualified Stepladder.Model.Types as M

data Codec edition a where
  Codec :: Typeable a =>
    B.ByteString ->
    (forall result. edition -> M.ScalarAlgebra result -> (B.ByteString,B.ByteString) -> a -> Either String result) ->
    (edition -> D.Decoder a) ->
    (forall s. edition -> Event.Decoder s a) ->
    (edition -> a -> Either String E.Builder) ->
    (edition -> [R.Field]) ->
    (forall result. M.ScalarAlgebra result -> (B.ByteString,B.ByteString) -> a -> Either String result) ->
    (edition -> a -> Either String [(B.ByteString,B.ByteString)]) -> Codec edition a

data SomeCodec edition where
  SomeCodec :: Codec edition a -> SomeCodec edition

type Registry edition = Map.Map B.ByteString (SomeCodec edition)

instance TestEquality (Codec edition) where
  testEquality (Codec _ _ _ _ _ _ _ _) (Codec _ _ _ _ _ _ _ _) = eqT

lookupCodec :: Registry edition -> B.ByteString -> r
            -> (forall a. Codec edition a -> r) -> r
lookupCodec registry name missing found = case Map.lookup name registry of
  Nothing -> missing
  Just (SomeCodec codec) -> found codec

schema :: edition -> Registry edition -> Registry edition
       -> S.Schema (Codec edition) (Codec edition)
schema edition entities components = S.Schema
  (lookupCodec entities)
  (\(Codec _ _ decoder _ _ _ _ _) -> decoder edition)
  (\(Codec _ _ _ decoder _ _ _ _) -> decoder edition)
  (\(Codec _ _ _ _ encoder _ _ _) -> encoder edition)
  (lookupCodec components)
  (\(Codec _ _ decoder _ _ _ _ _) -> decoder edition)
  (\(Codec _ _ _ decoder _ _ _ _) -> decoder edition)
  (\(Codec _ _ _ _ encoder _ _ _) -> encoder edition)

checks :: forall edition. edition -> R.Checks (Codec edition) (Codec edition)
checks edition = R.Checks fields fields
  where
    fields :: forall a. Codec edition a -> [R.Field]
    fields (Codec _ _ _ _ _ getFields _ _) = getFields edition

declarationName :: Codec edition a -> B.ByteString
declarationName (Codec name _ _ _ _ _ _ _) = name

scalarField :: Codec edition a -> edition -> M.ScalarAlgebra result -> (B.ByteString,B.ByteString) -> a -> Either String result
scalarField (Codec _ access _ _ _ _ _ _) = access

-- Observe shared storage without applying an edition's field remapping.
nativeScalarField :: Codec edition a -> M.ScalarAlgebra result -> (B.ByteString,B.ByteString) -> a -> Either String result
nativeScalarField (Codec _ _ _ _ _ _ access _) = access

-- Supplied fields the edition cannot represent; uses the exact storage absence
-- patterns used by generated encoder retention guards, not scalar indeterminacy.
unrepresentedFields :: Codec edition a -> edition -> a -> Either String [(B.ByteString,B.ByteString)]
unrepresentedFields (Codec _ _ _ _ _ _ _ fields) = fields
