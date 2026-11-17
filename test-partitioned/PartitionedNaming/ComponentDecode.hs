{-# LANGUAGE GADTs #-}
-- Author: Carter Schonwald
module PartitionedNaming.ComponentDecode (decode, fields) where
import qualified Stepladder.Model.Decoder as D
import qualified Stepladder.Model.Recovery as R
import qualified PartitionedNaming.Components as Parts
import qualified PartitionedNaming as Local
decode :: Parts.Tag a -> D.Decoder a
decode Parts.IsVector = Local.decodeComponentToken_Vector
decode Parts.IsNumericParent = Local.decodeComponentToken_NumericParent
decode Parts.IsIntegerChild = Local.decodeComponentToken_IntegerChild
fields :: Parts.Tag a -> [R.Field]
fields Parts.IsVector = Local.componentFields_Vector
fields Parts.IsNumericParent = Local.componentFields_NumericParent
fields Parts.IsIntegerChild = Local.componentFields_IntegerChild
