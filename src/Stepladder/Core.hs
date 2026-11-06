-- | Shared STEP storage. Entity identity remains distinct from payload sharing.
module Stepladder.Core
  ( Core, CoreBuilder, CoreStats (..), CapacityError (..)
  , beginCore, appendEntities, beginSection, freezeCore
  , share, expand, coreStats, payloadClasses ) where

import Stepladder.Internal.Core
