{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Generated codec lookup composition; entity implementations stay in their owning files.
module Unified.Registry (entities, components) where
import qualified Data.Map.Strict as Map
import qualified Stepladder.Model.Codec as Codec
import Unified.Edition (Edition)
import qualified Unified.Registry.Internal as Child0
entities :: Codec.Registry Edition
entities = Map.unions [Map.fromList [],Child0.entities]
components :: Codec.Registry Edition
components = Map.unions [Map.fromList [],Child0.components]
