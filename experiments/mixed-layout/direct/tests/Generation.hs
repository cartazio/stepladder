module Main where
import System.Process (callProcess)

main :: IO ()
main = callProcess "python3" ["experiments/mixed-layout/direct/regenerate.py", "--check"]
