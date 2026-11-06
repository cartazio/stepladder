module Main (main) where

import Control.Monad (unless)
import qualified Data.ByteString as B
import qualified Data.Text.IO as T
import Fast
import Scanner
import Stepladder
import System.Environment (getArgs)
import System.Exit (die)

main :: IO ()
main = do
  paths <- getArgs
  unless (not (null paths)) (die "Usage: interpret-probe FILE.step ...")
  mapM_ check paths
  where
    check path = do
      source <- B.readFile path
      tape <- either (die . show) pure (scan source)
      candidate <- either (die . show) pure (interpret tape)
      text <- T.readFile path
      reference <- either (die . show) pure (parseStep path text)
      unless (candidate == reference) (die (path ++ ": FULL VALUE MISMATCH"))
      putStrLn (path ++ ": full StepFile equality passed; " ++ show (length (entities candidate)) ++ " instances")
