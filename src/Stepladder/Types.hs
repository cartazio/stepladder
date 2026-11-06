-- | The schema-independent Part 21 graph. Real numbers retain their exact
-- decimal spelling: importing a file never rounds geometry through Double.
module Stepladder.Types
  ( EntityId (..), Value (..), Record (..), Entity (..)
  , DataSection (..), StepFile (..), Diagnostic (..)
  ) where

import Data.List.NonEmpty (NonEmpty)
import Data.Text (Text)

newtype EntityId = EntityId Integer deriving (Eq, Ord, Show)

data Value
  = IntegerValue Integer
  | RealValue Text
  | StringValue Text
  | Enumeration Text
  | BinaryValue Text
  | Reference EntityId
  | Aggregate [Value]
  | Typed Text Value
  | Omitted
  | Derived
  deriving (Eq, Show)

data Record = Record { recordName :: Text, recordValues :: [Value] }
  deriving (Eq, Show)

-- | A complex instance has multiple component records, not multiple identities.
data Entity = Entity { entityId :: EntityId, entityRecords :: NonEmpty Record }
  deriving (Eq, Show)

data DataSection = DataSection
  { sectionParameters :: Maybe [Value], sectionEntities :: [Entity] }
  deriving (Eq, Show)

data StepFile = StepFile
  { header :: [Record], dataSections :: NonEmpty DataSection }
  deriving (Eq, Show)

data Diagnostic
  = DuplicateId EntityId
  | MissingReference EntityId EntityId
  deriving (Eq, Ord, Show)
