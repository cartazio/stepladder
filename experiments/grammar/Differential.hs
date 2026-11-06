{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import Data.Either (isLeft)
import qualified Data.Text.Encoding as TE
import Fast
import Scanner
import Stepladder
import System.Environment (getArgs)

main :: IO ()
main = do
  let atoms = ["$", "*", "#1", "0", "-42", "+17", "1.", "-0.00001", "+1.2E+17", "1.E-100"
              ,"''", "'it''s'", "'wrapped\r\ntext'", "'\\X2\\D83DDE000041\\X0\\'"
              ,".T.", ".UNSPECIFIED.", "\"0ABC\"", "()"]
      nested = ["(" <> a <> "," <> b <> ")" | a <- atoms, b <- atoms]
      samples = atoms ++ nested ++ map (\a -> "LENGTH_MEASURE(" <> a <> ")") atoms
  forM_ samples $ \v -> do
    let source = wrap ("#1=A(" <> v <> ");")
    reference <- either (fail . show) pure (parseStep "reference" (TE.decodeLatin1 source))
    tape <- either (fail . show) pure (scan source)
    candidate <- either (fail . show) pure (interpret tape)
    unless (candidate == reference) (fail ("differential mismatch: " ++ C.unpack v))
  forM_ ["#0=A();", "#1=A(1.E);", "#1=A(1E2);", "#1=A((1,));", "#1=A(A());"
        ,"#1=A(.);", "#1=A(#);", "#1=A('unterminated);", "#1=();"] $ \body -> do
    let source = wrap body
    unless (isLeft (parseStep "reference" (TE.decodeLatin1 source)))
      (fail "negative fixture unexpectedly accepted by reference")
    case scan source of
      Left _ -> pure ()
      Right tape -> unless (isLeft (interpret tape)) (fail ("negative fixture accepted: " ++ C.unpack body))
  putStrLn (show (length samples) ++ " full-value differential examples and 9 malformed examples passed")
  paths <- getArgs
  forM_ paths $ \path -> do
    source <- B.readFile path
    reference <- either (fail . show) pure (parseStep path (TE.decodeLatin1 source))
    tape <- either (fail . show) pure (scan source)
    candidate <- either (fail . show) pure (interpret tape)
    unless (candidate == reference) (fail (path ++ ": full-value mismatch"))
    output <- either (fail . show) pure (writeStep candidate)
    unless (parseStep "written" output == Right reference) (fail (path ++ ": writer mismatch"))
    putStrLn (path ++ ": full-value equality and writer roundtrip passed")

wrap :: B.ByteString -> B.ByteString
wrap body = "ISO-10303-21;HEADER;ENDSEC;DATA;" <> body <> "ENDSEC;END-ISO-10303-21;"
