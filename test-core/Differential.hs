{-# LANGUAGE OverloadedStrings #-}
module Differential (checkExamples) where

import Control.Monad (forM_, unless)
import Control.DeepSeq (force)
import Control.Exception (evaluate)
import Data.List (isInfixOf)
import qualified Data.ByteString as Bytes
import qualified Data.ByteString.Char8 as ASCII
import qualified Data.Text.Encoding as Text
import Stepladder
import Stepladder.Core
import Stepladder.Codec (parseStepValue)
import Stepladder.Reader

checkExamples :: IO ()
checkExamples = do
  unless (parseStepValue "single" " /*before*/ +17 /*after*/ " == Right (IntegerValue 17))
    (fail "single-value parser lost whitespace/comment handling")
  case parseStepValue "single" "1 2" of
    Left _ -> pure ()
    Right _ -> fail "single-value parser ignored trailing input"
  case readStepBytes (wrap "#1=A('\\X4\\00110000\\X0\\');") of
    Left (GrammarError diagnostic) -> unless ("invalid Unicode scalar" `isInfixOf` diagnostic)
      (fail "literal decoder explanation was discarded")
    _ -> fail "invalid Unicode scalar did not produce a grammar error"
  let atoms = ["$", "*", "#1", "0", "-42", "+17", "1.", "-0.00001", "+1.2E+17", "1.E-100"
              ,"''", "'it''s'", "'wrapped\r\ntext'", "'\\X2\\D83DDE000041\\X0\\'"
              ,"'\\X4\\0001F60000000041\\X0\\'", "'\\X\\E9'", "'\\S\\i'"
              ,"'\\PA\\abc'", "'a\\N\\b\\F\\c'", "'a\\\\b'"
              ,".T.", ".UNSPECIFIED.", "\"0ABC\"", "()", "LENGTH_MEASURE(1.)"]
      aggregates = ["(" <> first <> "," <> second <> ")" | first <- atoms, second <- atoms]
      examples = atoms ++ aggregates ++ map (\parameter -> "LENGTH_MEASURE(" <> parameter <> ")") atoms
  forM_ examples $ \parameter -> checkDocument (wrap ("#1=A(" <> parameter <> ");"))
  checkDocument "ISO-10303-21;HEADER;H('test');ENDSEC;DATA('one',('S'));#1=A();ENDSEC;DATA;#2=A(#1);ENDSEC;END-ISO-10303-21;"
  checkDocument "ISO-10303-21;HEADER;ENDSEC;DATA;ENDSEC;DATA('two');/* comment */#1=!CUSTOM_2(!MEASURE(+3));ENDSEC;END-ISO-10303-21;"
  checkDocument "ISO-10303-21;HEADER;ENDSEC;DATA(SECTION_NAME('one'));#1=A(OUTER(INNER(1.)));ENDSEC;DATA(SECTION_NAME('two'));#2=B((INNER(2.),OUTER(INNER(3.))));ENDSEC;DATA(SECTION_NAME('three'));#3=C(INNER(#1),INNER(#2));ENDSEC;END-ISO-10303-21;"
  checkDocument (wrap "#1=A(0,1,LENGTH_MEASURE(2.),(0,1,LENGTH_MEASURE(3.)));")
  let validBinaries = ["0", "00", "0F", "10", "17", "20", "23", "30", "31", "23B"]
  forM_ validBinaries $ \literal -> checkDocument (wrap ("#1=A(\"" <> literal <> "\");"))
  let malformedBodies = ["#0=A();", "#1=A(1.E);", "#1=A(1E2);", "#1=A((1,));", "#1=A(A());"
        ,"#1=A(.);", "#1=A(#);", "#1=A('unterminated);", "#1=();", "#1=A(?);", "/*"
        ,"#1 A();", "#1=lower();", "#1=A(1.2.3);", "#1=A(1E2.);", "#1=A($ $);"
        ,"#1=A(\"GG\");", "#1=A(#BAD);", "#1=A(1.);$=A();", "#1=A(@1);", "#1=A(/);"
        ,"#1=A(.lower.);", "#1=A(.1.);", "#1=A(._.);"
        ,"#1=!();", "#1=A(!(1));", "#1=!1();", "#1=A(!1(1));"]
      invalidBinaries = ["", "F", "4", "40", "1", "2", "3", "18", "24", "32", "0a"]
      invalidStrings = ["'\\X4\\00110000\\X0\\'", "'\\X4\\0000D800\\X0\\'"
        ,"'\\X2\\D800\\X0\\'", "'\\X2\\D8000041\\X0\\'", "'\\X2\\DC00\\X0\\'"
        ,"'\\X\\GG'", "'\\Q\\'", "'\\X2\\0041'", "'\\X4\\0000000G\\X0\\'"]
      completeDocument = "ISO-10303-21;HEADER;H('test');ENDSEC;DATA('section');/* comment */#1=(A('it''s',\"0ABC\") B((1.,#1),LENGTH_MEASURE(2.)));ENDSEC;END-ISO-10303-21;"
      incompletePrefixes = [Bytes.take count completeDocument | count <- [0 .. Bytes.length completeDocument - 1]]
      malformedDocuments = map wrap (malformedBodies ++ map (\literal -> "#1=A(" <> literal <> ");") invalidStrings
        ++ map (\literal -> "#1=A(\"" <> literal <> "\");") invalidBinaries)
        ++ [wrap "" <> "EXTRA"] ++ incompletePrefixes
  checkDocument completeDocument
  forM_ malformedDocuments $ \source -> do
    case parseStep "malformed reference" (Text.decodeLatin1 source) of
      Left diagnostic -> checkDiagnostic diagnostic
      Right _ -> fail ("reference reader accepted malformed document: " ++ ASCII.unpack source)
    case readStepBytes source of
      Left diagnostic -> checkDiagnostic diagnostic
      Right _ -> fail ("malformed document accepted: " ++ ASCII.unpack source)
    case readCoreBytes source of
      Left diagnostic -> checkDiagnostic diagnostic
      Right _ -> fail "malformed document accepted by core reader"
  putStrLn (show (length examples + 5 + length validBinaries) ++ " library differential/expansion examples and " ++ show (length malformedDocuments) ++ " malformed examples passed")
  where
    -- Checking only the first character leaves token positions and grammar
    -- expectations unevaluated. Exercise the complete diagnostic instead.
    checkDiagnostic diagnostic = do
      rendered <- evaluate (force (show diagnostic))
      unless (not (null rendered)) (fail "empty diagnostic")
    checkDocument source = do
      reference <- either (fail . show) pure (parseStep "reference" (Text.decodeLatin1 source))
      candidate <- either (fail . show) pure (readStepBytes source)
      unless (candidate == reference) (fail "library reader differs from reference")
      encoded <- either (fail . show) pure (writeStep candidate)
      reparsed <- either (fail . show) pure (readStepBytes (Text.encodeUtf8 encoded))
      unless (reparsed == candidate) (fail "writer/byte-reader roundtrip changed meaning")
      core <- either (fail . show) pure (readCoreBytes source)
      _ <- evaluate (force core)
      unless (expand core == reference) (fail "shared core changed document meaning")

wrap :: Bytes.ByteString -> Bytes.ByteString
wrap body = "ISO-10303-21;HEADER;ENDSEC;DATA;" <> body <> "ENDSEC;END-ISO-10303-21;"
