{-# LANGUAGE MagicHash, UnboxedTuples, OverloadedStrings, BangPatterns #-}
module Main where

import Control.Exception (IOException, bracket, evaluate, try)
import Control.Monad (forM_, unless)
import Data.Functor.Identity (runIdentity)
import qualified Data.ByteString as B
import qualified Data.ByteString.Internal as BI
import GHC.Exts (Int(I#))
import System.Directory (getTemporaryDirectory, removeFile)
import System.IO (openBinaryTempFile, hClose)
import System.Environment (getArgs)
import System.Mem (performGC)
import qualified MappedFile
import qualified Stepladder.Internal.WholeLexer as W
import qualified Stepladder.Internal.Incremental as I
import Stepladder.Internal.Scanner (ScanError)

whole :: B.ByteString -> Either ScanError [(Int, B.ByteString)]
whole bytes = fmap reverse $ runIdentity (W.scanSpansM# keep () [] bytes)
  where keep (# _, acc, offset, source, begin, width #) =
          pure ((offset,B.take (I# width) (B.drop (I# begin) source)):acc)

old :: B.ByteString -> Either ScanError [(Int, B.ByteString)]
old bytes = runIdentity $ do
  fed <- I.feedM keep [] I.initial bytes
  case fed of
    Left e -> pure (Left e)
    Right (lexer, acc) -> fmap (fmap reverse) (I.finishM keep acc lexer)
  where keep acc token = pure ((I.tokenOffset token,I.tokenBytes token):acc)

check :: B.ByteString -> IO ()
check bytes = unless (whole bytes == old bytes)
  (fail ("whole-file lexical disagreement: " ++ show (bytes,whole bytes,old bytes)))

data Census = Census {-# UNPACK #-} !Int {-# UNPACK #-} !Int {-# UNPACK #-} !Int
  deriving Show

-- A separate diagnostic, never part of the timed semantic loader.
census :: B.ByteString -> Either ScanError Census
census bytes = runIdentity (W.scanSpansM# count () (Census 0 0 0) bytes)
  where
    (owner,_,_) = BI.toForeignPtr bytes
    count (# _, Census tokens copies copied, _, buffer, _, width #) =
      let (actual,_,_) = BI.toForeignPtr buffer
          !same = owner == actual
      in pure (Census (tokens+1) (copies + if same then 0 else 1)
             (copied + if same then 0 else I# width))

main :: IO ()
main = do
  -- Complete enumeration, no hand-picked PRNG seed.
  forM_ ([] : [[a] | a <- [0..255]] ++ [[a,b] | a <- [0..255], b <- [0..255]])
    (check . B.pack)
  let alphabet = [0,10,32,39,34,47,42,92,78,70,83,88,80,65,50,46,49,35,59]
  forM_ [[a,b,c] | a <- alphabet, b <- alphabet, c <- alphabet] (check . B.pack)
  let examples = ["A", "AB", "1.2E-3", "#12=POINT('it''s',.T.);", "'\\S\\''", "'\\\\'",
        "'\\PA\\\\S\\''", "'\\X2\\0027\\X0\\'", "/*/**/*/", "/*comment*/A", "/*",
        "\\N\\", "\\F\\", "ISO-10303-21;", "''", "''''", "\"0ABC\"", "'unterminated"]
  forM_ examples $ \source -> do
    check source
    forM_ [0..B.length source] $ \offset ->
      forM_ ([0..31] ++ [127]) $ \control ->
        check (B.take offset source <> B.singleton control <> B.drop offset source)
    check (B.intercalate "\r\n" (map B.singleton (B.unpack source)))
  bytes <- B.readFile "test/corpus/voron-manta.step"
  check bytes
  -- Pure inter-token controls must retain the same source owner for every span.
  let source = "A\r\n;#1\t=POINT('name',1.);\n"
      (owner,_,_) = BI.toForeignPtr source
      sameOwner (# _, acc, _, buffer, _, _ #) =
        let (actual,_,_) = BI.toForeignPtr buffer in pure (acc && owner == actual)
  unless (runIdentity (W.scanSpansM# sameOwner () True source) == Right True)
    (fail "inter-token controls caused a source copy")
  temp <- getTemporaryDirectory
  forM_ [0,1,4095,4096,4097,65537] $ \size ->
    bracket (do (path,h) <- openBinaryTempFile temp "stepladder-mmap-laws"; hClose h; pure path)
      removeFile $ \path -> do
        let contents = B.pack (take size (cycle [0..255]))
        B.writeFile path contents
        mapped <- MappedFile.readFile path
        performGC
        same <- evaluate (mapped == contents)
        unless same (fail "mmap contents/lifetime/size")
  absent <- try (MappedFile.readFile "/nonexistent/stepladder-mmap-laws") :: IO (Either IOException B.ByteString)
  case absent of Left _ -> pure (); Right _ -> fail "missing mapping was accepted"
  putStrLn "whole-file lexer: exhaustive short inputs, embedded controls, unchanged input owner; mmap: empty/page boundaries/lifetime/errors passed"
  inputs <- getArgs
  forM_ inputs $ \path -> do
    source <- MappedFile.readFile path
    result <- either (fail . show) pure (census source)
    putStrLn ("input=" ++ path)
    putStrLn ("tokens_token-local-copies_copied-bytes=" ++ show result)
