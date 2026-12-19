module Main where
import System.Environment (getArgs)
import System.Process (callProcess)

main :: IO ()
main = do
  args <- getArgs
  callProcess "python3" ("experiments/mixed-layout/direct/regenerate.py" : args)
