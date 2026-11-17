{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Generated codec lookup composition; entity implementations stay in their owning files.
module Unified.Registry.Internal (entities, components) where
import qualified Data.Map.Strict as Map
import qualified Stepladder.Model.Codec as Codec
import Unified.Edition (Edition)
import qualified Unified.Registry.Internal.CHOICE_BOX as Child0
import qualified Unified.Registry.Internal.COMMON_BASE as Child1
import qualified Unified.Registry.Internal.COMMON_WIDE_BASE as Child2
import qualified Unified.Registry.Internal.COMPUTED_BASE as Child3
import qualified Unified.Registry.Internal.COMPUTED_SAMPLE as Child4
import qualified Unified.Registry.Internal.EMPTY as Child5
import qualified Unified.Registry.Internal.NARROWED as Child6
import qualified Unified.Registry.Internal.NEW_NAME as Child7
import qualified Unified.Registry.Internal.NUMERIC_PARENT as Child8
import qualified Unified.Registry.Internal.REFERENCE_TARGET as Child9
import qualified Unified.Registry.Internal.SAMPLE as Child10
import qualified Unified.Registry.Internal.SETTING as Child11
import qualified Unified.Registry.Internal.WIDE as Child12
entities :: Codec.Registry Edition
entities = Map.unions [Map.fromList [],Child0.entities,Child1.entities,Child2.entities,Child3.entities,Child4.entities,Child5.entities,Child6.entities,Child7.entities,Child8.entities,Child9.entities,Child10.entities,Child11.entities,Child12.entities]
components :: Codec.Registry Edition
components = Map.unions [Map.fromList [],Child0.components,Child1.components,Child2.components,Child3.components,Child4.components,Child5.components,Child6.components,Child7.components,Child8.components,Child9.components,Child10.components,Child11.components,Child12.components]
