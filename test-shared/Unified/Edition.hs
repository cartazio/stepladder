{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module Unified.Edition (Edition(..), projectionRestrictions, schemaIdentifier) where
import Data.Text (Text)
data Edition = Old | Modern deriving (Eq, Ord, Show, Enum, Bounded)
schemaIdentifier :: Edition -> Text
schemaIdentifier Old = "SHARED_OLD"
schemaIdentifier Modern = "SHARED_MODERN"

-- Values outside these partial edition projections remain readable through recovery,
-- but strict/direct decoding or encoding that edition reports the stated error.
projectionRestrictions :: [(Edition,String,String)]
projectionRestrictions = []
