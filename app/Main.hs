module Main (main) where

import qualified Data.Text.IO as T
import qualified Data.Map.Strict as M
import Stepladder
import System.Environment (getArgs)
import System.Exit (die)

main :: IO ()
main = do
  args <- getArgs
  case args of
    [input] -> do
      source <- T.readFile input
      file <- either (die . show) pure (parseStep input source)
      mapM_ print (M.toAscList (entityCounts file))
      mapM_ print (validateReferences file)
    [input, output] -> do
      source <- T.readFile input
      file <- either (die . show) pure (parseStep input source)
      rendered <- either (die . show) pure (writeStep file)
      T.writeFile output rendered
    _ -> die "Usage: stepladder INPUT.step [OUTPUT.step]"
