{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module IncrementalLaws (checkIncremental) where

import Control.Monad (foldM, forM_, unless)
import Data.Functor.Identity (runIdentity)
import qualified Data.ByteString as B
import qualified Stepladder.Internal.Incremental as I
import qualified Stepladder.Internal.Scanner as S

checkIncremental :: IO ()
checkIncremental = do
  let allBytes = B.pack [0..255]
  forM_ [B.empty, allBytes, B.drop 7 allBytes, B.take 127 allBytes,
         B.replicate 65536 0, B.replicate 65536 65,
         B.concat (replicate 256 allBytes)] $ \source -> do
    let expected = B.filter (\b -> b >= 32 && b /= 127) source
        actual = I.logicalChunk source
    unless (actual == expected && I.logicalChunk actual == actual) $
      fail "single-buffer physical-control filtering"
  forM_ examples $ \source -> do
    let expected = reference source
        partitions = [ [B.take n source, B.empty, B.drop n source]
                     | n <- [0 .. B.length source] ]
                  ++ [[B.singleton b | b <- B.unpack source]]
    forM_ partitions $ \chunks ->
      unless (collect chunks == expected) $
        fail ("incremental partition: " ++ show (source, chunks, collect chunks, expected))
  -- Every short byte input, including malformed bytes and physical controls.
  forM_ ([] : [[a] | a <- [0..255]] ++ [[a,b] | a <- [0..255], b <- [0..255]]) $ \bytes -> do
    let source = B.pack bytes
    unless (collect (map B.singleton bytes) == reference source) $
      fail ("incremental short input: " ++ show bytes)
  let first = runIdentity (I.feedM keep [] I.initial "0")
  case first of
    Right (lexer, []) -> case runIdentity (I.feedM keep [] lexer ".0,") of
      Right (_, tokens) -> unless (map I.tokenBytes (reverse tokens) == ["0.0", ","]) $
        fail "numeric prefix committed prematurely"
      Left err -> fail (show err)
    _ -> fail "numeric prefix did not suspend"
  let longString = "'" <> B.replicate 100000 65 <> "'"
  unless (collect (chunksOf 127 longString) == reference longString) $
    fail "long token across many chunks"
  putStrLn "incremental lexer: partition invariance, numeric suspension, long token and 65,793 short inputs passed"
  where
    keep tokens token = pure (token : tokens)

collect :: [B.ByteString] -> Either S.ScanError [(Int, B.ByteString)]
collect chunks = runIdentity $ do
  result <- foldM step (Right (I.initial, [])) chunks
  case result of
    Left err -> pure (Left err)
    Right (lexer, tokens) -> fmap (fmap (map pair . reverse)) (I.finishM keep tokens lexer)
  where
    keep tokens token = pure (token : tokens)
    pair token = (I.tokenOffset token, I.tokenBytes token)
    step (Left err) _ = pure (Left err)
    step (Right (lexer, tokens)) chunk = I.feedM keep tokens lexer chunk

reference :: B.ByteString -> Either S.ScanError [(Int, B.ByteString)]
reference source = do
  let logical = B.filter (\b -> b >= 32 && b /= 127) source
  tape <- S.scan logical
  let at i = case (S.tokenOffsetAt tape i, S.tokenAt tape i) of
        (Just offset, Just token) -> (offset, token)
        _ -> error "reference token bounds"
  pure (map at [0 .. S.tokenCount tape - 1])

chunksOf :: Int -> B.ByteString -> [B.ByteString]
chunksOf n bytes
  | B.null bytes = []
  | otherwise = let (prefix, rest) = B.splitAt n bytes in prefix : chunksOf n rest

examples :: [B.ByteString]
examples =
  [ "", "0", "0.0,", "1.E-12)", "#12=A('it''s',.T.,$,*);"
  , "A\r\n;B /**/ ;", "/* long * comment **/A", "/*", "/", "?"
  , "'abc", "\"0ABC\"", "''", "''''", "'\\S\\''", "'\\\\'"
  , "'\\PA\\\\S\\''", "'\\X2\\0027\\X0\\'", "A\\N\\;", "\\F\\"
  , "\\", "\\N", "'\\S", "'\\S\\", "'\\X2", "'\\PA"
  , ".FOO.", ".", "!CUSTOM(@3,+1);", "'a\r\nb'"
  , "/*A*/A", "'/* not a comment */'", "/*/**/*/", "/*\r\n*/#1"
  ]
