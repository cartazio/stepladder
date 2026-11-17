{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Generated codec lookup composition; entity implementations stay in their owning files.
module Unified.Registry.Internal.SAMPLE (entities, components) where
import qualified Data.Map.Strict as Map
import qualified Stepladder.Model.Codec as Codec
import Unified.Edition (Edition)
import qualified Unified.Internal.SAMPLE as Leaf0
entities :: Codec.Registry Edition
entities = Map.unions [Map.fromList [("SAMPLE", Codec.SomeCodec Leaf0.entityCodec_Sample)]]
components :: Codec.Registry Edition
components = Map.unions [Map.fromList [("SAMPLE", Codec.SomeCodec Leaf0.componentCodec_Sample)]]
