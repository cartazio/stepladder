module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Data.Map.Strict as M
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import Data.Time.Clock (diffUTCTime, getCurrentTime)
import Stepladder
import System.Environment (getArgs)
import System.Exit (die)
import System.IO (hFlush, stdout)

-- A real-file acceptance run. Force each result before stopping its clock.
-- The equality check traverses all values, including geometry and references.
main :: IO ()
main = do
  args <- getArgs
  case args of
    [path] -> do
      source <- timed "read" (TIO.readFile path)
      putStrLn ("input characters: " ++ show (T.length source))
      file <- timed "parse and traverse" $ do
        f <- either (die . show) pure (parseStep path source)
        _ <- evaluate (sum (M.elems (entityCounts f)))
        pure f
      putStrLn ("instances: " ++ show (length (entities file)))
      putStrLn ("entity kinds: " ++ show (M.size (entityCounts file)))
      timed "validate references" $
        unless (null (validateReferences file)) (die "reference validation failed")
      output <- timed "write (including writer validation)" $ do
        t <- either (die . show) pure (writeStep file)
        _ <- evaluate (T.length t)
        pure t
      timed "reparse and full equality" $
        unless (parseStep "roundtrip" output == Right file) (die "roundtrip mismatch")
      putStrLn "PASS: complete graph roundtrip and reference validation"
    _ -> die "Usage: stepladder-large FILE.step +RTS -s"

timed :: String -> IO a -> IO a
timed label action = do
  putStrLn (label ++ "...")
  hFlush stdout
  start <- getCurrentTime
  result <- action
  end <- getCurrentTime
  putStrLn (label ++ ": " ++ show (diffUTCTime end start))
  hFlush stdout
  pure result
