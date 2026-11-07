{-# LANGUAGE OverloadedStrings #-}
module Differential (checkExamples) where

import Control.Monad (forM_, unless)
import Control.DeepSeq (force)
import Control.Exception (evaluate)
import Data.List (isInfixOf)
import Data.Char (chr)
import Data.IORef
import qualified Data.Text as Unicode
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.ByteString as Bytes
import qualified Data.ByteString.Builder as Builder
import qualified Data.ByteString.Builder.Extra as BuilderExtra
import qualified Data.ByteString.Lazy as Lazy
import qualified Data.ByteString.Char8 as ASCII
import qualified Data.Text.Encoding as Text
import Stepladder
import Stepladder.Core
import Stepladder.Codec (parseStepValue)
import Stepladder.Reader
import Stepladder.Reader.Stream (readCoreChunks, readCoreFrom)
import System.Mem (performMajorGC)

checkExamples :: IO ()
checkExamples = do
  checkChunkState
  let input = wrap "#1=A('a''b',(1.,2.,3.));"
      expectedInput = fmap expand (readCoreChunks [input])
  forM_ [1,7,64,1024] $ \width -> do
    let pieces bytes | Bytes.null bytes = [Just Bytes.empty, Nothing]
                     | otherwise = Just Bytes.empty : Just (Bytes.take width bytes) : pieces (Bytes.drop width bytes)
    pending <- newIORef (pieces input)
    let next = do
          items <- readIORef pending
          case items of
            [] -> fail "reader requested input after EOF"
            item:rest -> writeIORef pending rest >> pure item
    actual <- readCoreFrom next
    unless (fmap expand actual == expectedInput) (fail "effectful source changed model across chunk boundaries")
  checkPackedEncoding
  checkCodePages
  checkCommentBoundaries
  checkPageBoundaries
  checkPrintControls
  checkUtf8
  checkPhysicalLayout
  forM_ (zip ['A'..'F'] [10..15]) $ \(digit, codepoint) ->
    forM_ [("\\X\\0", ""), ("\\X2\\000", "\\X0\\"), ("\\X4\\0000000", "\\X0\\")] $ \(prefix, suffix) -> do
      let literal = "'" <> prefix <> ASCII.singleton digit <> suffix <> "'"
          expectedValue = StringValue (Unicode.singleton (chr codepoint))
          expected = StepFile [] (DataSection Nothing
            [Entity (EntityId 1) (Record "A" [expectedValue] :| [])] :| [])
      unless (parseStepValue "uppercase hex" (Text.decodeUtf8 literal) == Right expectedValue
           && readStepBytes (wrap ("#1=A(" <> literal <> ");")) == Right expected)
        (fail "uppercase hexadecimal escape changed meaning")
  let namedDocument = StepFile [] (DataSection Nothing
        [Entity (EntityId 1) (Record "_A" [Enumeration "_", Enumeration "A1", Typed "!_B" (IntegerValue 1)] :| [])] :| [])
      namedSource = wrap "#1=_A(._.,.A1.,!_B(1));"
  unless (parseStep "underscore names" (Text.decodeLatin1 namedSource) == Right namedDocument)
    (fail "reference reader changed underscore names")
  unless (readStepBytes namedSource == Right namedDocument)
    (fail "byte reader changed underscore names")
  checkDocument namedSource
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
        ,"#1=A(.lower.);", "#1=A(.1.);", "#1=A(.!A.);"
        ,"#1=A(. T .);", "#1=A(.T .);", "#1=A(.T/*comment*/.);"
        ,"#1=!();", "#1=A(!(1));", "#1=!1();", "#1=A(!1(1));"]
      invalidBinaries = ["", "F", "4", "40", "1", "2", "3", "18", "24", "32", "0a"]
      invalidStrings = ["'\\X2\\\\X0\\'", "'\\X4\\\\X0\\'"
        ,"'\\X4\\00110000\\X0\\'", "'\\X4\\0000D800\\X0\\'"
        ,"'\\X2\\D800\\X0\\'", "'\\X2\\D8000041\\X0\\'", "'\\X2\\DC00\\X0\\'"
        ,"'\\X\\GG'", "'\\Q\\'", "'\\X2\\0041'", "'\\X4\\0000000G\\X0\\'"]
        ++ ["'" <> prefix <> ASCII.singleton digit <> suffix <> "'"
           | digit <- ['a'..'f']
           , (prefix, suffix) <- [("\\X\\0", ""), ("\\X2\\000", "\\X0\\"), ("\\X4\\0000000", "\\X0\\")]]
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
    case readCoreChunks [source] of
      Left diagnostic -> checkDiagnostic diagnostic
      Right _ -> fail "malformed document accepted by streaming core reader"
  putStrLn (show (length examples + 6 + length validBinaries) ++ " library differential/expansion examples and " ++ show (length malformedDocuments) ++ " malformed examples passed")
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
      let encoded = writeStep candidate
      reparsed <- either (fail . show) pure (readStepBytes (Text.encodeUtf8 encoded))
      unless (reparsed == candidate) (fail "writer/byte-reader roundtrip changed meaning")
      core <- either (fail . show) pure (readCoreBytes source)
      _ <- evaluate (force core)
      unless (expand core == reference) (fail "shared core changed document meaning")
      forM_ [1, 7, 64, max 1 (Bytes.length source)] $ \size -> do
        streamed <- either (fail . show) pure (readCoreChunks (chunks size source))
        _ <- evaluate (force streamed)
        unless (expand streamed == reference && coreStats streamed == coreStats core)
          (fail "streaming Core changed document content or sharing")
      unless (Lazy.toStrict (Builder.toLazyByteString (encodeCore core)) == Text.encodeUtf8 encoded)
        (fail "Core builder differs from surface encoding")
    chunks size source
      | Bytes.null source = []
      | otherwise = let (prefix, suffix) = Bytes.splitAt size source
                    in prefix : chunks size suffix

-- Every publication boundary must retain the active roots: headers, sections,
-- entity components, typed/aggregate parents and partially collected children.
checkChunkState :: IO ()
checkChunkState = do
  let source = "ISO-10303-21;HEADER;H(('a''b'),1);ENDSEC;"
        <> "DATA('first');#1=(A((1,TYPE(2)),#2) B('x'));#2=C();ENDSEC;"
        <> "DATA;#3=D(TYPE((3,4)),(),$,*);ENDSEC;END-ISO-10303-21;"
  expected <- either (fail . show) pure (readStepBytes source)
  forM_ [0..Bytes.length source] $ \cut -> do
    let (prefix, suffix) = Bytes.splitAt cut source
    actual <- either (fail . show) pure
      (readCoreChunks [Bytes.empty, prefix, Bytes.empty, suffix, Bytes.empty])
    unless (expand actual == expected) (fail ("construction snapshot changed at byte " ++ show cut))
  -- Each input callback runs outside the parser's STE region. Collect while
  -- the suspended reader is rooted, and run another reader before resuming it:
  -- field storage must neither disappear nor be shared between reader instances.
  forM_ [1,17] $ \width -> do
    pending <- newIORef source
    let next = do
          remaining <- readIORef pending
          performMajorGC
          let nestedSource = wrap ("#" <> ASCII.pack (show (Bytes.length remaining + 1)) <> "=OTHER('nested');")
          nested <- either (fail . show) pure (readCoreChunks [nestedSource])
          _ <- evaluate (force nested)
          if Bytes.null remaining then pure Nothing else do
            let (chunk, rest) = Bytes.splitAt width remaining
            writeIORef pending rest
            pure (Just chunk)
    actual <- readCoreFrom next >>= either (fail . show) pure
    unless (expand actual == expected) (fail "construction state changed across GC or nested reader")
  calls <- newIORef (0 :: Int)
  let next = do
        count <- readIORef calls
        writeIORef calls (count+1)
        if count == 0 then pure (Just (wrap "#1=A(,);"))
          else fail "input requested after construction abort"
  result <- readCoreFrom next
  case result of
    Left _ -> pure ()
    Right _ -> fail "malformed first chunk produced a model"
  count <- readIORef calls
  unless (count == 1) (fail "abort did not stop input acquisition")

-- Compare encoding independently of format validation: even raw spellings
-- containing zero/high bytes must survive the packed storage path unchanged.
checkPackedEncoding :: IO ()
checkPackedEncoding = do
  let spellings = [Unicode.take count source | count <- [0..9],
        source <- ["123456789", "A\NULBCDEFGH", "ééééé", "😀😀😀"]]
      fields = concatMap (\spelling -> [RealValue spelling, BinaryValue spelling,
        Enumeration spelling, StringValue spelling]) spellings
      document = StepFile [] (DataSection Nothing
        [Entity (EntityId identifier) (Record label fields :| [])
        | (identifier, label) <- zip [1..] spellings] :| [])
      expected = Text.encodeUtf8 (writeStep document)
  core <- either (fail . show) pure (share document)
  forM_ [1..32] $ \bufferSize -> do
    let actual = Lazy.toStrict (BuilderExtra.toLazyByteStringWith
          (BuilderExtra.safeStrategy bufferSize bufferSize) Lazy.empty (encodeCore core))
    unless (actual == expected) (fail "packed encoding changed bytes at a buffer boundary")

wrap :: Bytes.ByteString -> Bytes.ByteString
wrap body = "ISO-10303-21;HEADER;ENDSEC;DATA;" <> body <> "ENDSEC;END-ISO-10303-21;"

checkCodePages :: IO ()
checkCodePages = do
  -- Independent anchors, including the Cyrillic example in Part 21 6.4.3.2.
  let cases = [("\\PB\\\\S\\!", "Ą"), ("\\PC\\\\S\\!", "Ħ")
              ,("\\PD\\\\S\\!", "Ą"), ("\\PE\\\\S\\*\\S\\U\\S\\b", "Њет")
              ,("\\PF\\\\S\\G", "ا"), ("\\PG\\\\S\\A", "Α")
              ,("\\PH\\\\S\\`", "א"), ("\\PI\\\\S\\P", "Ğ")
              ,("\\PB\\\\S\\!\\PA\\\\S\\!", "Ą¡")
              ,("\\PB\\\\X\\A1\\S\\!", "¡Ą")
              ,("\\X2\\0041\\X0\\\\S\\'", "A§")
              ,("\\X4\\00000041\\X0\\\\S\\'", "A§")
              ,("\\X\\41\\S\\'", "A§")
              ,("\\N\\\\S\\'", "§"), ("\\F\\\\S\\'", "§")]
  forM_ cases $ \(encoded, label) -> do
    let source = wrap ("#1=A('" <> encoded <> "','\\S\\!');")
        expected = StepFile [] (DataSection Nothing
          [Entity (EntityId 1) (Record "A" [StringValue label, StringValue "¡"] :| [])] :| [])
    unless (readStepBytes source == Right expected) (fail ("page selection/reset failed: " ++ show encoded))
    unless (parseStep "page selection" (Text.decodeUtf8 source) == Right expected)
      (fail "reference page selection/reset failed")
    core <- either (fail . show) pure (readCoreBytes source)
    unless (expand core == expected) (fail "page decoding changed shared core")
    let written = writeStep expected
    unless (readStepBytes (Text.encodeUtf8 written) == Right expected)
      (fail "page-decoded string failed writer roundtrip")
  forM_ ["\\PJ\\", "\\PZ\\", "\\PF\\\\S\\!", "\\PC\\\\S\\%"] $ \encoded -> do
    let source = wrap ("#1=A('" <> encoded <> "');")
    case readStepBytes source of
      Left _ -> pure ()
      Right _ -> fail "invalid page or undefined page position accepted"
    case parseStep "invalid page" (Text.decodeUtf8 source) of
      Left _ -> pure ()
      Right _ -> fail "reference accepted invalid page or undefined position"
  putStrLn "legacy page selection, switching, string-local reset and rejection checks passed"
  case readStepBytes (wrap "#1=A('\\PF\\\\S\\!');") of
    Left (GrammarError diagnostic) -> do
      rendered <- evaluate (force diagnostic)
      unless ("unassigned character in selected ISO-8859 page" `isInfixOf` rendered)
        (fail "unassigned-page diagnostic explanation was lost")
    _ -> fail "unassigned page position did not produce a grammar error"

-- Derived regression property, not an unmodified exporter fixture.
-- OCCT issue 0030053 reports odd apostrophe counts inside comments:
-- https://occt3d.com/dev/tickets/0030053/
-- Parentheses and escape-looking payloads additionally guard structural scans.
checkCommentBoundaries :: IO ()
checkCommentBoundaries = do
  let tokens = ["ISO-10303-21;", "HEADER;", "ENDSEC;"
               ,"DATA", ";", "#1", "=", "(", "A", "("
               ,"'/*not a comment*/(''x'')'", ",", "(", "1", ",", "#1", ")", ")"
               ,"B", "(", "\"0AB\"", ")", ")", ";", "ENDSEC;", "END-ISO-10303-21;"]
      comments = ["/**/", "/*'*/", "/*'''*/", "/*\"*/", "/*(((*/", "/*)))*/"
                 ,"/*\\S\\'\\X2\\0041\\X0\\*/", "/*/* nested opener is inert */"
                 ,"/***\r\n * ' ' '\r\n */", "/*ENDSEC;#999=A();*/"]
      expected = StepFile [] (DataSection Nothing
        [Entity (EntityId 1)
          (Record "A" [StringValue "/*not a comment*/('x')"
                      ,Aggregate [IntegerValue 1, Reference (EntityId 1)]]
           :| [Record "B" [BinaryValue "0AB"]])] :| [])
  forM_ comments $ \comment ->
    forM_ [0 .. length tokens] $ \boundary -> do
      let (before, after) = splitAt boundary tokens
          source = Bytes.concat before <> comment <> Bytes.concat after
      unless (parseStep "comment boundary" (Text.decodeUtf8 source) == Right expected)
        (fail ("reference comment boundary changed meaning: " ++ show (boundary, comment)))
      unless (readStepBytes source == Right expected)
        (fail ("scanner comment boundary changed meaning: " ++ show (boundary, comment)))
      core <- either (fail . show) pure (readCoreBytes source)
      _ <- evaluate (force core)
      unless (expand core == expected) (fail "comment boundary changed shared core")
  putStrLn (show (length comments * (length tokens + 1)) ++ " comment/token-boundary cases passed")
  forM_ ["ISO-10303-21", "HEADER", "ENDSEC", "END-ISO-10303-21"] $ \special ->
    forM_ [" ", "/**/", "\\N\\"] $ \separator -> do
      let base = Text.decodeUtf8 (Bytes.concat tokens)
          source = Unicode.replace (special <> ";") (special <> separator <> ";") base
      case parseStep "split special token" source of
        Left _ -> pure ()
        Right _ -> fail "reference accepted a separator within a special token"
      case readStepBytes (Text.encodeUtf8 source) of
        Left _ -> pure ()
        Right _ -> fail ("byte reader accepted a split special token: " ++ show (special, separator))
      case readCoreBytes (Text.encodeUtf8 source) of
        Left _ -> pure ()
        Right _ -> fail "core reader accepted a split special token"

checkPageBoundaries :: IO ()
checkPageBoundaries = do
  let cases = [("\\S\\" <> Bytes.singleton byte, Unicode.singleton (chr (fromIntegral byte + 128)))
              | byte <- [32..126]]
        ++ [("\\\\S\\\\", "\\S\\"), ("\\\\S\\\\''", "\\S\\'")]
  forM_ cases $ \(encoded, decoded) -> do
    let source = wrap ("#1=A('" <> encoded <> "');")
        expected = StepFile [] (DataSection Nothing
          [Entity (EntityId 1) (Record "A" [StringValue decoded] :| [])] :| [])
    unless (parseStep "page boundary" (Text.decodeLatin1 source) == Right expected)
      (fail "page payload changed reference decoding")
    unless (readStepBytes source == Right expected)
      (fail ("page payload changed scanner boundaries: " ++ show encoded))
  putStrLn "95 page payloads and escaped-backslash boundaries passed"

checkPrintControls :: IO ()
checkPrintControls = do
  let source = wrap "\\N\\#1\\F\\=\\N\\A\\F\\(\\N\\\"\\N\\0\\F\\A\\N\\B\\F\\\"\\N\\, 'a\\N\\b\\F\\c');\\F\\"
      expected = StepFile [] (DataSection Nothing
        [Entity (EntityId 1) (Record "A" [BinaryValue "0AB", StringValue "abc"] :| [])] :| [])
  unless (readStepBytes source == Right expected)
    (fail "print controls changed byte-reader meaning")
  unless (parseStep "print controls" (Text.decodeUtf8 source) == Right expected)
    (fail "print controls changed reference-reader meaning")
  forM_ ["#1=A(1\\N\\2);", "#1=A(.T\\F\\.);", "#1=A(\"0A\\Q\\B\");"] $ \body -> do
    case readStepBytes (wrap body) of
      Left _ -> pure ()
      Right _ -> fail "print directive accepted within forbidden token or malformed directive accepted"
    case parseStep "invalid print control" (Text.decodeUtf8 (wrap body)) of
      Left _ -> pure ()
      Right _ -> fail "reference accepted forbidden print directive"

checkUtf8 :: IO ()
checkUtf8 = do
  forM_ ["日本語🙂", "Part 😀 𠀋", "مرحبا שלום", "Grüße ±5°"] $ \label -> do
    let source = wrap ("#1=A('" <> Text.encodeUtf8 label <> "');")
        expected = StepFile [] (DataSection Nothing
          [Entity (EntityId 1) (Record "A" [StringValue label] :| [])] :| [])
        variants = source : [Bytes.take offset source <> "\r\n" <> Bytes.drop offset source
                            | offset <- [0 .. Bytes.length source]]
    unless (parseStep "raw Unicode" (Text.decodeUtf8 source) == Right expected)
      (fail "reference reader changed raw Unicode")
    forM_ variants $ \variant -> do
      unless (readStepBytes variant == Right expected)
        (fail "byte reader changed raw or physically split UTF-8")
      core <- either (fail . show) pure (readCoreBytes variant)
      unless (expand core == expected) (fail "core changed raw Unicode")
    let rendered = writeStep expected
    unless (readStepBytes (Text.encodeUtf8 rendered) == Right expected)
      (fail "Unicode writer roundtrip changed meaning")
  forM_ [[0x80], [0xc0,0xaf], [0xed,0xa0,0x80], [0xf4,0x90,0x80,0x80], [0xe3,0x81]] $ \invalid ->
    case readStepBytes (wrap ("#1=A('" <> Bytes.pack invalid <> "');")) of
      Left (GrammarError diagnostic) -> do
        rendered <- evaluate (force diagnostic)
        unless (not (null rendered)) (fail "empty UTF-8 diagnostic")
      result -> fail ("invalid UTF-8 was not rejected: " ++ show result)
  putStrLn "raw Unicode, every physical byte split, and malformed UTF-8 checks passed"

checkPhysicalLayout :: IO ()
checkPhysicalLayout = do
  let source = wrap "/*layout*/#12=A('a''b\\X\\0A',\"0ABC\",.T.,-12.5E+2,#12);"
      expected = StepFile [] (DataSection Nothing
        [Entity (EntityId 12) (Record "A"
          [StringValue "a'b\n", BinaryValue "0ABC", Enumeration "T"
          ,RealValue "-12.5E+2", Reference (EntityId 12)] :| [])] :| [])
      atEveryBoundary = Bytes.intercalate (Bytes.pack ([0..31] ++ [127]))
        (map Bytes.singleton (Bytes.unpack source))
      variants = atEveryBoundary :
        [Bytes.take index source <> "\r\n" <> Bytes.drop index source
        | index <- [0 .. Bytes.length source]]
  forM_ variants $ \variant -> do
    unless (readStepBytes variant == Right expected)
      (fail "physical layout changed byte-reader meaning")
    unless (parseStep "physical layout" (Text.decodeLatin1 variant) == Right expected)
      (fail "physical layout changed reference-reader meaning")
  case parseStep "physical diagnostic" (Text.decodeLatin1 (wrap "#1=A();\n?")) of
    Left diagnostic -> unless ("(line 2, column 1)" `isInfixOf` show diagnostic)
      (fail "physical source position was lost during normalization")
    Right _ -> fail "invalid physical-layout document accepted"
  case parseStep "physical EOF" "\r\n" of
    Left diagnostic -> unless ("(line 2, column 1)" `isInfixOf` show diagnostic)
      (fail "physical EOF source position was lost")
    Right _ -> fail "control-only document accepted"
  unless (readStepBytes " \r\n?" == Left (LexicalError "Unexpected 3 63"))
    (fail "reader lost physical unexpected-byte offset")
  unless (readStepBytes "\r\n'abc" == Left (LexicalError "Unterminated 2"))
    (fail "reader lost physical unterminated-token offset")
  putStrLn (show (length variants) ++ " physical-layout cases passed against an independent expected graph")
