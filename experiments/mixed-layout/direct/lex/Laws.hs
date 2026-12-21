{-# LANGUAGE OverloadedStrings #-}
module Main (main) where
import Control.Monad (forM_, unless)
import qualified Data.ByteString as B
import Data.Primitive.PrimArray (primArrayToList)
import qualified Stepladder.Internal.Scanner as S
import TokenCount

main :: IO ()
main = do
  let tokens = ["ABC", "-1.2E+3", "'it''s'", "\"0ABC\"", "#12", "@12", ".T.",
                "(", ")", ",", ";", "=", "$", "*", "<", ">"]
      source = B.intercalate " /*ignored*/\r\n " tokens
      chunks n bytes | B.null bytes = []
                     | otherwise = B.take n bytes : chunks n (B.drop n bytes)
  forM_ (zip [0..] tokens) $ \(k, token) -> do
    actual <- either (fail . show) (pure . primArrayToList) (countChunks [token])
    unless (actual == [if i == k then 1 else 0 | i <- [0..15]])
      (fail ("wrong lexical category: " ++ show token))
  forM_ [1..B.length source] $ \width -> do
    actual <- either (fail . show) (pure . primArrayToList) (countChunks (chunks width source))
    unless (actual == replicate 16 1) (fail "chunk partition changed category census")
  forM_ ["'unterminated", "/*unterminated", "?"] $ \bad ->
    case countChunks [bad] of
      Left _ -> pure ()
      Right _ -> fail "lexically invalid input accepted"
  census <- either (fail . show) (pure . primArrayToList)
    (stringCensus ["'abc' '' 'it''s' 'xyz'"])
  unless (census == [1,2,1,11]) (fail "string census categories or body lengths changed")
  bytes <- B.readFile "test/corpus/voron-manta.step"
  tape <- either (fail . show) pure (S.scan bytes)
  expected <- either (fail . show) (pure . primArrayToList) (countChunks [bytes])
  unless (sum expected == S.tokenCount tape) (fail "token count differs from independent tape scanner")
  forM_ [7,32768] $ \width -> do
    actual <- either (fail . show) (pure . primArrayToList) (countChunks (chunks width bytes))
    unless (actual == expected) (fail "corpus counts changed at chunk boundaries")
  putStrLn "16 lexical categories, all fixture chunk widths, malformed inputs and Voron Manta token-tape counts passed"
