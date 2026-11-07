-- Author: Carter Schonwald
-- One abort domain for recognition and construction. Values are built on failure.
module Stepladder.Internal.Diagnostic (LoadFailure(..)) where

import qualified Stepladder.Internal.Scanner as Scanner
import qualified Stepladder.Internal.DocumentStream as Document
import Stepladder.Internal.Table (CapacityError)

data LoadFailure
  = LexicalFailure !Scanner.ScanError
  | StructureFailure !Document.Error
  | Failure !Int !String
  | ValueFailure !String
  | StorageFailure !CapacityError
  deriving (Eq, Show)
