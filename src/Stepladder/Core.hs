-- | Shared STEP storage. Entity identity remains distinct from payload sharing.
module Stepladder.Core
  ( Core, CoreBuilder, CoreStats (..), CapacityError (..)
  , beginCore, appendEntities, beginSection, freezeCore
  , share, expand, coreStats, payloadClasses, encodeCore
  , CoreRecord, CoreValue, CoreValues, RecordForm(..), ValueView(..)
  , foldCoreRecords, foldCoreRecordsM, coreRecordName, coreRecordForm, coreRecordValues
  , coreRecordHasName
  , coreValuesLength, coreValueAt, viewCoreValue
  ) where

import Stepladder.Internal.Core
