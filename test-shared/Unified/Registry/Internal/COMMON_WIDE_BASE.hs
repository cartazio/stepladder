{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Generated codec lookup composition; entity implementations stay in their owning files.
module Unified.Registry.Internal.COMMON_WIDE_BASE (entities, components) where
import qualified Data.Map.Strict as Map
import qualified Stepladder.Model.Codec as Codec
import Unified.Edition (Edition)
import qualified Unified.Internal.COMMON_WIDE_BASE as Leaf0
entities :: Codec.Registry Edition
entities = Map.unions [Map.fromList [("COMMON_WIDE_BASE", Codec.SomeCodec Leaf0.entityCodec_CommonWideBase)]]
components :: Codec.Registry Edition
components = Map.unions [Map.fromList [("COMMON_WIDE_BASE", Codec.SomeCodec Leaf0.componentCodec_CommonWideBase)]]
