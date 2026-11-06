module Main (main) where

import qualified Data.ByteString as Bytes
import qualified Data.Text.Encoding as Encoding
import qualified Data.Map.Strict as M
import Stepladder
import Stepladder.Reader (readStepBytes)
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
      file <- either (die . show) pure (readStepBytes source)
      rendered <- either (die . show) pure (writeStep file)
      Bytes.writeFile output (Encoding.encodeUtf8 rendered)
    _ -> die "Usage: stepladder INPUT.step [OUTPUT.step]"
