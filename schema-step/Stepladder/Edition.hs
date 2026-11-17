{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module Stepladder.Edition (Edition(..), adapterGaps, schemaIdentifier) where
import Data.Text (Text)
data Edition = AP203 | AP214 | AP242 deriving (Eq, Ord, Show, Enum, Bounded)
schemaIdentifier :: Edition -> Text
schemaIdentifier AP203 = "CONFIG_CONTROL_DESIGN"
schemaIdentifier AP214 = "AUTOMOTIVE_DESIGN"
schemaIdentifier AP242 = "AP242_MANAGED_MODEL_BASED_3D_ENGINEERING_MIM_LF"

adapterGaps :: [(Edition,String,String)]
adapterGaps = [(AP203,"AREA_UNIT","field needs an explicit value/derived adapter: (TypeName \"NAMED_UNIT\",TypeName \"DIMENSIONS\")"),(AP203,"VOLUME_UNIT","field needs an explicit value/derived adapter: (TypeName \"NAMED_UNIT\",TypeName \"DIMENSIONS\")"),(AP214,"CONVERSION_BASED_UNIT","field needs an explicit value/derived adapter: (TypeName \"NAMED_UNIT\",TypeName \"DIMENSIONS\")"),(AP214,"INTERPOLATED_CONFIGURATION_SEQUENCE","field needs an explicit value/derived adapter: (TypeName \"INTERPOLATED_CONFIGURATION_SEQUENCE\",TypeName \"INTERPOLATION\")"),(AP214,"MODIFIED_PATTERN","common field needs an absence-capable representation or an explicit adapter: (TypeName \"SHAPE_ASPECT\",TypeName \"OF_SHAPE\")"),(AP214,"PLANAR_CURVE_PAIR_RANGE","field needs an explicit value/derived adapter: (TypeName \"SIMPLE_PAIR_RANGE\",TypeName \"APPLIES_TO_PAIR\")"),(AP214,"RESULTING_PATH","field needs an explicit value/derived adapter: (TypeName \"REPRESENTATION_RELATIONSHIP\",TypeName \"DESCRIPTION\")")]
