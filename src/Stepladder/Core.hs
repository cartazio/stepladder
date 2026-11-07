-- | Packed STEP occurrence storage. Explicit references retain source identity;
-- equal small payloads are not deduplicated during construction.
module Stepladder.Core
  ( Core, CoreBuilder, CoreStats (..), CapacityError (..), LoadFailure(..)
  , beginCore, appendEntities, beginSection, freezeCore
  , share, expand, coreStats, payloadClasses, encodeCore
  , CoreRecord, CoreValue, CoreValues, RecordForm(..), ValueView(..)
  , foldCoreRecords, foldCoreRecordsM, coreRecordName, coreRecordForm, coreRecordValues
  , coreRecordHasName
  , coreValuesLength, coreValueAt, viewCoreValue
  ) where

import Stepladder.Internal.Core
