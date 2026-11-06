{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Data.ByteString as B
import Data.Either (isLeft)
import Data.Time.Clock (diffUTCTime, getCurrentTime)
import Stepladder.Internal.Scanner
import System.Environment (getArgs)
import System.Exit (die)
import Text.Printf (printf)

main :: IO ()
main = do
  let example = "/*x*/ #1=A('it''s',1.2E-3,$);"
  tape <- either (die . show) pure (scan example)
  unless (map (tokenAt tape) [0..tokenCount tape-1] == map Just
    ["#1","=","A","(","'it''s'",",","1.2E-3",",","$",")",";"])
    (die "token spans differ")
  unless (tokenAt tape (-1) == Nothing && tokenAt tape (tokenCount tape) == Nothing)
    (die "bounds check failed")
  unless (all (isLeft . scan) ["/*", "'", "?"]) (die "error check failed")
  args <- getArgs
  case args of
    [path] -> do
      source <- B.readFile path
      begin <- getCurrentTime
      result <- either (die . show) pure (scan source)
      count <- evaluate (tokenCount result)
      end <- getCurrentTime
      let seconds = realToFrac (diffUTCTime end begin) :: Double
      printf "lexical scan ONLY: %d bytes, %d tokens, %.6f seconds, %.2f MB/s\n"
        (B.length source) count seconds (fromIntegral (B.length source)/1000000/seconds)
      print (tokenAt result (count-1))
    [] -> putStrLn "scanner token-span and error tests passed"
    _ -> die "Usage: scanner-probe [FILE.step] +RTS -s"
