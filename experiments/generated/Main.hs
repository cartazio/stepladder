{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (forM_, unless)
import qualified Data.ByteString as B
import qualified GeneratedScanner as A
import qualified Stepladder.Internal.Scanner as S
import GHC.Clock (getMonotonicTimeNSec)
import System.Environment (getArgs)
import System.Exit (die)
import Text.Printf (printf)

check :: B.ByteString -> IO ()
check source = case (S.scan source, A.scan source) of
  (Left expected, Left actual) -> unless (expected == actual) (bad (show (expected, actual)))
  (Right expected, Right actual) -> do
    unless (S.tokenCount expected == A.tokenCount actual) (bad "token count")
    forM_ [-1 .. S.tokenCount expected] $ \i -> do
      unless (S.tokenAt expected i == A.tokenAt actual i) (bad ("token " ++ show i))
      unless (S.tokensAdjacent expected i == A.tokensAdjacent actual i) (bad ("adjacency " ++ show i))
  (Left err, Right _) -> bad ("accepted: " ++ show err)
  (Right _, Left err) -> bad ("rejected: " ++ show err)
  where bad detail = die (detail ++ " on " ++ show (B.take 100 source))

main :: IO ()
main = getArgs >>= \args -> case args of
  "check" : paths -> do
    -- Exhaust every byte and byte pair, including physical controls and EOF.
    check B.empty
    forM_ [0..255] $ \a -> do
      check (B.singleton a)
      forM_ [0..255] $ \b -> check (B.pack [a,b])
    forM_ ["'it''s'", "'\\S\\''", "'\\PA\\\\S\\''", "'\\\\'", "/* **/A", "/*/", "#1=A(1.2E-3,.T.,\"0AB\");", "A\nB", "\\N\\A"] check
    forM_ paths $ \path -> B.readFile path >>= check >> putStrLn (path ++ ": exact token/error/adjacency agreement")
    putStrLn "byte-pair and lexical edge checks passed"
  [backend, path] -> do
    source <- B.readFile path
    begin <- getMonotonicTimeNSec
    count <- case backend of
      "native" -> either (die . show) (evaluate . S.tokenCount) (S.scan source)
      "alex" -> either (die . show) (evaluate . A.tokenCount) (A.scan source)
      _ -> die "backend: native | alex"
    end <- getMonotonicTimeNSec
    let seconds = fromIntegral (end-begin) / 1e9 :: Double
    printf "%s scan: %d bytes, %d tokens, %.6f seconds, %.2f MB/s\n" backend (B.length source) count seconds (fromIntegral (B.length source)/1e6/seconds)
  _ -> die "generated-probe check [FILE...] | {native,alex} FILE +RTS -s"
