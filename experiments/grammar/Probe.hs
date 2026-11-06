{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Data.ByteString as B
import Data.Time.Clock (diffUTCTime, getCurrentTime)
import Grammar
import Scanner
import System.Environment (getArgs)
import System.Exit (die)
import Text.Printf (printf)

main :: IO ()
main = do
  let sample = "ISO-10303-21;HEADER;ENDSEC;DATA;#1=A((#2),.T.,'abc');#2=(A() B($));ENDSEC;END-ISO-10303-21;"
      check s = scan s >>= either (Left . const (Unterminated 0)) Right . structure
  example <- either (die . show) pure (check sample)
  unless (instanceCount example == 2) (die "incorrect structural count")
  case check (sample <> "EXTRA") of
    Left _ -> pure ()
    Right _ -> die "trailing input accepted"
  args <- getArgs
  case args of
    [path] -> do
      source <- B.readFile path
      begin <- getCurrentTime
      tape <- either (die . show) pure (scan source)
      graph <- either (die . show) pure (structure tape)
      n <- evaluate (instanceCount graph)
      end <- getCurrentTime
      let seconds = realToFrac (diffUTCTime end begin) :: Double
      printf "structural grammar ONLY: %d bytes, %d instances, %.6f s, %.2f MB/s\n"
        (B.length source) n seconds (fromIntegral (B.length source)/1000000/seconds)
    [] -> putStrLn "structural grammar tests passed"
    _ -> die "Usage: grammar-probe [FILE.step]"
