-- Author: Carter Schonwald
-- Construction protocols for named external STEP component records.
module Stepladder.Model.RecordDecoder
  ( Records, record, select, branch, collect, decodeComplexChunks ) where

import Stepladder.Internal.RecordDecoder
