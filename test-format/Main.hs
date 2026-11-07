{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.Monad (forM_, unless)
import Control.DeepSeq (force)
import Control.Exception (evaluate)
import Data.Foldable (toList)
import Data.Char (chr)
import Data.Maybe (mapMaybe)
import Data.List (group, sort)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Map.Strict as Map
import qualified Data.ByteString as Bytes
import qualified Data.Text.Encoding as Encoding
import qualified Data.Text as Text
import Text.Read (readMaybe)
import Stepladder
import Stepladder.Core
import Stepladder.Reader
import System.Environment (getArgs)
import System.Directory (listDirectory)
import System.FilePath ((</>), takeExtension)
import System.IO (hSetBuffering, stdout, BufferMode (LineBuffering))
import Differential (checkExamples)

main :: IO ()
main = do
  hSetBuffering stdout LineBuffering
  arguments <- getArgs
  case arguments of
    ["--differential-only"] -> checkExamples
    ["--laws-only"] -> checkLaws
    ["--code-pages-only"] -> checkPageMappings
    ["--upstream-only"] -> checkUpstream
    "--corpus-only" : paths -> checkCorpus paths
    paths -> checkLaws >> checkPageMappings >> checkUpstream >> checkCorpus paths

checkLaws :: IO ()
checkLaws = checkExamples

checkCorpus :: [FilePath] -> IO ()
checkCorpus arguments = do
  paths <- if null arguments
    then map ("test/corpus" </>) . sort . filter (\path -> takeExtension path `elem` [".step", ".stp", ".ifc", ".p21"])
      <$> listDirectory "test/corpus"
    else pure arguments
  mapM_ (checkFile []) paths

checkUpstream :: IO ()
checkUpstream = do
  checkFile [] "test/upstream/steputils/archicad.step"
  let nestedPath = "test/upstream/steputils/nested-typed.step"
      nested parameter = Typed "TYPE1" (Typed "TYPE2" (Typed "TYPE3" parameter))
      expectedNested =
        [ Entity (EntityId 101) (Record "SIMPLE_ENTITY" [nested (IntegerValue 1)] :| [])
        , Entity (EntityId 102) (Record "SIMPLE_ENTITY"
            [nested (Aggregate (map IntegerValue [1,2,3]))] :| [])
        ]
  nestedBytes <- Bytes.readFile nestedPath
  nestedDocument <- either (fail . show) pure (readStepBytes nestedBytes)
  unless (filter (\entity -> entityId entity `elem` [EntityId 101, EntityId 102])
            (entities nestedDocument) == expectedNested)
    (fail "upstream nested typed parameters changed structure")
  -- The upstream CATIA excerpt deliberately omits these referenced records.
  checkFile [MissingReference (EntityId 5) (EntityId 2), MissingReference (EntityId 24) (EntityId 23)] nestedPath
  let largeId = EntityId 18446744073709551615
      extractedExamples =
        [("numbers.step", Entity (EntityId 1) (Record "NUMBERS"
          [RealValue "9007199254740993.0", RealValue "-1.25E-3", RealValue "+4.E3"
          ,IntegerValue 18446744073709551616, RealValue "1.E400", RealValue "1.E-400"] :| []))
        ,("large-reference.step", Entity largeId (Record "A" [Reference largeId] :| []))
        ,("custom.step", Entity (EntityId 1) (Record "!CUSTOM"
          [StringValue "one'two", StringValue "π", StringValue "😀", StringValue "π"
          ,BinaryValue "0", BinaryValue "12F"
          ,Enumeration "T", Enumeration "F", Enumeration "U", Enumeration "UNSPECIFIED"] :| []))]
  forM_ extractedExamples $ \(filename, expectedEntity) -> do
    let path = "test/upstream/csgrs" </> filename
    bytes <- Bytes.readFile path
    document <- either (fail . show) pure (readStepBytes bytes)
    unless (dataSections document == DataSection Nothing [expectedEntity] :| [])
      (fail (path ++ ": upstream literal differs from independently specified values"))
    checkFile [] path
  let unicodePath = "test/upstream/tessstep/unicode.step"
  unicodeBytes <- Bytes.readFile unicodePath
  unicodeDocument <- either (fail . show) pure (readStepBytes unicodeBytes)
  let expectedText = Entity (EntityId 1) (Record "TEXT"
        (map StringValue ["\\", "é", "Ωλ", "🙂", "Ą", "árvíz"]) :| [])
  unless (dataSections unicodeDocument == DataSection Nothing [expectedText] :| [])
    (fail "upstream Unicode fixture differs from independently decoded strings")
  checkFile [] unicodePath
  let multiplePath = "test/upstream/tessstep/multiple.step"
      section label entries = DataSection
        (Just [StringValue label, Aggregate [StringValue "TESSSTEP_TEST"]]) entries
      expectedNamedSections = section "one"
        [Entity (EntityId 2) (Record "A" [Reference (EntityId 1)] :| [])]
        :| [section "two" [Entity (EntityId 1) (Record "B" [] :| [])]]
  multipleBytes <- Bytes.readFile multiplePath
  multipleDocument <- either (fail . show) pure (readStepBytes multipleBytes)
  unless (dataSections multipleDocument == expectedNamedSections)
    (fail "upstream multi-section parameters or cross-section reference changed")
  checkFile [] multiplePath
  let lexicalFailures = ["test/upstream/tessstep/comment.step"
        ,"test/upstream/csgrs/invalid-unterminated-string.step"
        ,"test/upstream/csgrs/invalid-unterminated-comment.step"]
  forM_ lexicalFailures $ \path -> do
    bytes <- Bytes.readFile path
    input <- either (fail . show) pure (Encoding.decodeUtf8' bytes)
    case parseStep path input of
      Left _ -> pure ()
      Right _ -> fail (path ++ ": reference reader accepted unterminated token")
    forM_ [fmap (const ()) (readStepBytes bytes), fmap (const ()) (readCoreBytes bytes)] $ \result ->
      case result of
        Left (LexicalError diagnostic) -> do
          rendered <- evaluate (force diagnostic)
          unless (not (null rendered)) (fail "empty upstream lexical diagnostic")
        _ -> fail (path ++ ": byte/core reader did not lexically reject unterminated token")
    putStrLn (path ++ ": lexical rejection passed")
  let texturePath = "test/upstream/web-ifc/pixel-texture.ifc"
  textureBytes <- Bytes.readFile texturePath
  textureDocument <- either (fail . show) pure (readStepBytes textureBytes)
  let textureRecords = [record | Entity (EntityId 9000) (record :| []) <- entities textureDocument]
      expectedTexture = Record "IFCPIXELTEXTURE"
        [Enumeration "T", Enumeration "T", Omitted, Omitted, Omitted
        ,IntegerValue 1, IntegerValue 1, IntegerValue 3, Aggregate [BinaryValue "0FF00AA"]]
  unless (textureRecords == [expectedTexture])
    (fail "upstream RGB texture dimensions/components/binary value changed")
  checkFile [] texturePath
  let grammarFailures =
        map ("test/upstream/ifcopenshell" </>)
          ["fail_double_comma.ifc", "fail_double_semi.ifc"
          ,"fail_reverse_string.ifc", "fail_invalid_0.ifc", "fail_utf_encoding.ifc"]
        ++ map ("test/upstream/tessstep" </>)
          ["binary-padding.step", "unicode-surrogate.step", "truncated.step"]
        ++ ["test/upstream/csgrs" </> ("invalid-" ++ name ++ ".step")
           | name <- ["leading-comma", "trailing-comma", "empty-typed", "multiple-typed"
                     ,"missing-comma", "complex-comma", "empty-complex", "leading-dot-real"
                     ,"missing-decimal-point", "missing-exponent", "sign-only", "binary-tag"
                     ,"empty-padded-binary", "unterminated-enumeration", "hyphenated-record"
                     ,"hyphenated-end-record", "hyphenated-type", "hyphenated-end-type"]]
  forM_ grammarFailures $ \path -> do
    bytes <- Bytes.readFile path
    input <- either (fail . show) pure (Encoding.decodeUtf8' bytes)
    case parseStep path input of
      Left diagnostic -> do
        rendered <- evaluate (force (show diagnostic))
        unless (not (null rendered)) (fail "empty upstream reference diagnostic")
      Right _ -> fail (path ++ ": reference reader accepted invalid syntax")
    case readStepBytes bytes of
      Left (GrammarError diagnostic) -> do
        rendered <- evaluate (force diagnostic)
        unless (not (null rendered)) (fail "empty upstream byte-reader diagnostic")
      result -> fail (path ++ ": expected grammar rejection, got " ++ show result)
    case readCoreBytes bytes of
      Left (GrammarError _) -> pure ()
      _ -> fail (path ++ ": core reader did not reject invalid syntax")
    putStrLn (path ++ ": grammar rejection passed")
  pageBytes <- Bytes.readFile "test/upstream/ifcopenshell/page-encoding.ifc"
  pageDocument <- either (fail . show) pure (readStepBytes pageBytes)
  let pageLabels = [label | Entity (EntityId 1) (Record "IFCPERSON" (_ : _ : StringValue label : _) :| []) <- entities pageDocument]
  unless (pageLabels == ["abc§def"])
    (fail "upstream page directive consumed its quote payload incorrectly")
  checkFile [] "test/upstream/ifcopenshell/page-encoding.ifc"
  duplicateBytes <- Bytes.readFile "test/upstream/ifcopenshell/duplicate-ids.ifc"
  duplicateDocument <- either (fail . show) pure (readStepBytes duplicateBytes)
  let duplicates = [DuplicateId (EntityId 18), DuplicateId (EntityId 19)]
  unless (entityIndex duplicateDocument == Left duplicates)
    (fail "upstream duplicate IDs were silently overwritten")
  unless (validateReferences duplicateDocument == duplicates ++ [MissingReference (EntityId 18) (EntityId 17)])
    (fail "upstream duplicate/missing-reference diagnostics changed")
  duplicateCore <- either (fail . show) pure (readCoreBytes duplicateBytes)
  unless (expand duplicateCore == duplicateDocument)
    (fail "core discarded upstream duplicate occurrences")
  let duplicateOutput = writeStep duplicateDocument
  unless (readStepBytes (Encoding.encodeUtf8 duplicateOutput) == Right duplicateDocument)
    (fail "writer discarded upstream duplicate occurrences")
  forM_ [("03_astral_occt801.stp", "Part 😀 𠀋")
        ,("04_quote_backslash_occt801.stp", "It's \"a\" C:\\temp")
        -- The exporter failed to escape a directive-looking source label.
        -- Decode the actual file; do not repair it to the intended label.
        ,("05_directive_like_occt801.stp", "ア")
        ,("06_long_hangul_occt801.stp", "아주긴이름을가진부품의예시로줄바꿈이글자중간에서일어나는지확인함")] $ \(filename, label) -> do
    let path = "test/upstream/occt-1686" </> filename
    bytes <- Bytes.readFile path
    document <- either (fail . show) pure (readStepBytes bytes)
    let productLabels = [take 2 parameters | Entity (EntityId 29) (Record "PRODUCT" parameters :| []) <- entities document]
    unless (productLabels == [[StringValue label, StringValue label]])
      (fail (path ++ ": PRODUCT labels differ from independently decoded file contents"))
    checkFile [] path
  malformed <- Bytes.readFile "test/upstream/occt-1686/03_astral_sld2026sp32.STEP"
  case readStepBytes malformed of
    Left (GrammarError _) -> pure ()
    result -> fail ("malformed SolidWorks Unicode escape accepted: " ++ show result)
  let encodingPath = "test/upstream/ifcopenshell/encoding.ifc"
  encodedPerson <- Bytes.readFile encodingPath
  personDocument <- either (fail . show) pure (readStepBytes encodedPerson)
  let expectedPerson = Entity (EntityId 1)
        (Record "IFCPERSON" (StringValue "'a' 1m³ ≤ 5m³ ≥ 10m³" : replicate 7 Omitted) :| [])
  unless (dataSections personDocument == DataSection Nothing [expectedPerson] :| [])
    (fail "IfcOpenShell encoding fixture differs from independently decoded text")
  checkFile [] encodingPath
  checkFile [] "test/upstream/ifcopenshell/pass_reverse_comment.ifc"
  checkFile [] "test/upstream/stepcode/comments.p21"
  source <- Bytes.readFile "test/upstream/stepcode/lazy_index.stp"
  decoded <- either (fail . show) pure (readStepBytes source)
  let ref = Reference . EntityId
      expectedSections =
        DataSection (Just [StringValue "second", Aggregate [StringValue "LAZY_TEST_SCHEMA"]])
          [ Entity (EntityId 1) (Record "A"
              [Omitted, StringValue "escaped quote ' and unicode \x03A9", ref 2] :| [])
          , Entity (EntityId 2) (Record "B" [] :| []) ]
        :| [DataSection Nothing
          [ Entity (EntityId 3) (Record "C" [] :| [Record "D" [ref 1]])
          , Entity (EntityId 4) (Record "E" [ref 3, Omitted] :| [])
          , Entity (EntityId 5) (Record "E" [ref 99, Omitted] :| []) ]]
  unless (dataSections decoded == expectedSections)
    (fail "upstream lazy-index fixture differs from independently specified sections")
  -- Upstream deliberately leaves #99 undefined: parsing and writing must
  -- preserve the graph, and reference validation must identify the exact edge.
  checkFile [MissingReference (EntityId 5) (EntityId 99)]
    "test/upstream/stepcode/lazy_index.stp"

-- Generate exchange strings from upstream mapping data, not from the library
-- table. These are conformance cases, not downloaded CAD model fixtures.
checkPageMappings :: IO ()
checkPageMappings = do
  forM_ [1..9 :: Int] $ \page -> do
    bytes <- Bytes.readFile ("test/upstream/unicode/8859-" ++ show page ++ ".TXT")
    let mappingLine line = case words (takeWhile (/= '#') line) of
          [byte, codepoint] -> (,) <$> readMaybe byte <*> readMaybe codepoint
          _ -> Nothing
        mappings = Map.fromList (mapMaybe mappingLine (lines (Text.unpack (Encoding.decodeLatin1 bytes))))
    forM_ [32..126] $ \payload -> do
      let source = Text.pack ("ISO-10303-21;HEADER;ENDSEC;DATA;#1=A('\\P"
            ++ [chr (page + 64)] ++ "\\\\S\\" ++ [chr payload]
            ++ "');ENDSEC;END-ISO-10303-21;")
          encoded = Encoding.encodeUtf8 source
      case Map.lookup (payload + 128) mappings of
        Just codepoint -> do
          let expected = StepFile [] (DataSection Nothing
                [Entity (EntityId 1) (Record "A" [StringValue (Text.singleton (chr codepoint))] :| [])] :| [])
          unless (parseStep "Unicode mapping" source == Right expected && readStepBytes encoded == Right expected)
            (fail ("upstream page mapping differs: " ++ show (page, payload)))
          core <- either (fail . show) pure (readCoreBytes encoded)
          unless (expand core == expected) (fail "page mapping changed shared core")
          let written = writeStep expected
          unless (readStepBytes (Encoding.encodeUtf8 written) == Right expected)
            (fail "page mapping changed on writing")
        Nothing -> do
          case parseStep "unassigned mapping" source of
            Left _ -> pure ()
            Right _ -> fail "reference accepted unassigned page position"
          case readCoreBytes encoded of
            Left (GrammarError _) -> pure ()
            _ -> fail "core reader accepted unassigned page position"
  putStrLn "855 generated page/payload cases checked against upstream Unicode mapping data"

checkFile :: [Diagnostic] -> FilePath -> IO ()
checkFile expectedDiagnostics path = do
  putStrLn (path ++ ": checking reader agreement")
  source <- Bytes.readFile path
  -- Physical controls may split a UTF-8 sequence in exporter output.
  input <- either (fail . show) pure
    (Encoding.decodeUtf8' (Bytes.filter (\byte -> byte >= 32 && byte /= 127) source))
  document <- either (fail . show) pure (parseStep path input)
  candidate <- either (fail . show) pure (readStepBytes source)
  unless (candidate == document) (fail (path ++ ": reader mismatch"))
  putStrLn (path ++ ": readers agree; checking forced core expansion")
  core <- either (fail . show) pure (readCoreBytes source)
  -- Match the load benchmark's evaluation boundary before inspecting the graph.
  -- Expansion alone does not call the canonical-table NFData traversal.
  _ <- evaluate (force core)
  unless (expand core == document) (fail (path ++ ": expansion law failed"))
  putStrLn (path ++ ": core expansion agrees; checking writer roundtrip")
  let encoded = writeStep candidate
  reparsed <- either (fail . show) pure (readStepBytes (Encoding.encodeUtf8 encoded))
  unless (reparsed == document) (fail (path ++ ": writer roundtrip changed meaning"))
  -- Count component records, including each component of complex instances.
  -- Sorting/grouping is an independent oracle for the query's map accumulation.
  let recordNames = sort [recordName record | entity <- entities document
                                           , record <- toList (entityRecords entity)]
      expectedCounts = [(name, length names) | names@(name:_) <- group recordNames]
  unless (Map.toAscList (entityCounts candidate) == expectedCounts
       && entityCounts reparsed == entityCounts candidate)
    (fail (path ++ ": entity-kind counts changed or omitted complex components"))
  putStrLn (path ++ ": writer roundtrip agrees; checking references")
  unless (validateReferences document == expectedDiagnostics)
    (fail (path ++ ": unexpected reference diagnostics: " ++ show (validateReferences document)))
  putStrLn (path ++ ": file meaning, writer roundtrip and reference diagnostics passed")
