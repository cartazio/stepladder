-- | Native byte-oriented STEP reading. The exchange graph and shared core are
-- separate results so callers can choose whether to pay for canonicalisation.
module Stepladder.Reader (ReadError (..), readStepBytes, readCoreBytes) where

import Data.ByteString (ByteString)
import Stepladder.Core (Core, CapacityError, share)
import qualified Stepladder.Internal.Interpret as Interpret
import qualified Stepladder.Internal.Scanner as Scanner
import Stepladder.Types (StepFile)

data ReadError
  = LexicalError String
  | GrammarError String
  | StorageError CapacityError
  deriving (Eq, Show)

readStepBytes :: ByteString -> Either ReadError StepFile
readStepBytes source = do
  tokens <- either (Left . LexicalError . show) Right (Scanner.scan source)
  either (Left . GrammarError . show) Right (Interpret.interpret tokens)

readCoreBytes :: ByteString -> Either ReadError Core
readCoreBytes source = do
  document <- readStepBytes source
  either (Left . StorageError) Right (share document)
