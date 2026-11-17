{-# LANGUAGE GADTs, RankNTypes, ScopedTypeVariables, TypeOperators #-}
-- Author: Carter Schonwald
-- Codec dictionaries for the existing indexed schema interface. These are not
-- semantic names or a replacement for symbol-indexed references/query tags.
module Stepladder.Model.Codec
  ( Codec(..), SomeCodec(..), Registry, TypeRegistry, indexTypes, lookupType, schema, checks, declarationName, scalarField, nativeScalarField, unrepresentedFields ) where
import qualified Data.ByteString as B
import qualified Data.Map.Strict as Map
import Data.Typeable (Typeable, TypeRep, eqT, typeRep)
import Data.Proxy (Proxy(..))
import Data.Type.Equality (TestEquality(..), (:~:)(Refl))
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

-- Keep every entry: a duplicate type registration must not silently choose a
-- codec. TypeRep indexes the search; eqT supplies the equality witness.
newtype TypeRegistry edition = TypeRegistry (Map.Map TypeRep [SomeCodec edition])

indexTypes :: Registry edition -> TypeRegistry edition
indexTypes = TypeRegistry . Map.fromListWith (++) . map entry . Map.elems
  where
    entry some@(SomeCodec (codec :: Codec edition a)) = case codec of
      Codec {} -> (typeRep (Proxy :: Proxy a), [some])

lookupType :: forall edition a. Typeable a => TypeRegistry edition -> Either String (Codec edition a)
lookupType (TypeRegistry entries) = case Map.lookup requested entries of
  Nothing -> Left ("no entity codec registered for Haskell type " ++ show requested)
  Just [SomeCodec (codec :: Codec edition b)] -> case codec of
    Codec {} -> case eqT :: Maybe (a :~: b) of
      Just Refl -> Right codec
      Nothing -> Left ("codec type index disagrees with equality witness for " ++ show requested)
  Just _ -> Left ("multiple entity codecs registered for Haskell type " ++ show requested)
  where
    requested = typeRep (Proxy :: Proxy a)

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
