module Main (main) where

import qualified Data.ByteString as Bytes
import Data.ByteString.Builder (hPutBuilder)
import qualified Data.Map.Strict as M
import Stepladder
import Stepladder.Reader (readStepBytes, readCoreBytes)
import Stepladder.Core (encodeCore)
import System.IO (withBinaryFile, IOMode (WriteMode))
import System.Environment (getArgs)
import System.Exit (die)

main :: IO ()
main = do
  args <- getArgs
  case args of
    [input] -> do
      source <- Bytes.readFile input
      file <- either (die . show) pure (readStepBytes source)
      mapM_ print (M.toAscList (entityCounts file))
      mapM_ print (validateReferences file)
    [input, output] -> do
      source <- Bytes.readFile input
      core <- either (die . show) pure (readCoreBytes source)
      withBinaryFile output WriteMode (\handle -> hPutBuilder handle (encodeCore core))
    _ -> die "Usage: stepladder INPUT.step [OUTPUT.step]"
