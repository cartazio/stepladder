{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.Monad (unless)
import Data.Either (isLeft)
import Data.List (sort)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Map.Strict as M
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import Stepladder
import System.Directory (listDirectory)
import System.FilePath ((</>))

main :: IO ()
main = do
  let source = T.unlines
        [ "ISO-10303-21;"
        , "HEADER;"
        , "FILE_DESCRIPTION(('round trip'),'2;1');"
        , "FILE_NAME('test','',('Carter Schonwald'),(''),'stepladder','','');"
        , "FILE_SCHEMA(('AUTOMOTIVE_DESIGN'));"
        , "ENDSEC;DATA;"
        , "#1=CARTESIAN_POINT('it''s a point',(1.234567890123456789,0.,-2.E-3));"
        , "#2=(LENGTH_UNIT() NAMED_UNIT(*) SI_UNIT($,.METRE.));"
        , "#3=EXAMPLE((#1,#2),LENGTH_MEASURE(1.E2),\"0ABC\",.U.,$,*);"
        , "ENDSEC;END-ISO-10303-21;"
        ]
  model <- either (fail . show) pure (parseStep "example" source)
  let output = writeStep model
  unless (parseStep "roundtrip" output == Right model) (fail "round-trip failed")
  unless (null (validateReferences model)) (fail "unexpected reference diagnostic")
  putStrLn "example round-trip passed"
  mapM_ corpus . sort =<< listDirectory "test/corpus"
  mapM_ roundtrip
    [ "#1=A(+3,-4,0,+1.0E+2,1.E0);"
    , "#1=A('connec\r\ntivities','a\\N\\b\\F\\c');"
    , "#1=!CUSTOM_2('\\X2\\0041D83DDE0000E9\\X0\\');"
    , "#1=A('\\X4\\0001F600\\X0\\','\\X\\E9','\\S\\i','\\PA\\abc','a\\\\b');"
    , "/* first */ #1=A(((),(#2)),A(#2)); #2=B(); /* last */"
    ]
  mapM_ reject
    [ "#0=A();", "#1=A('\\X4\\00110000\\X0\\');"
    , "#1=A('\\X2\\D800\\X0\\');", "#1=A('\\X2\\DC00\\X0\\');"
    , "#1=A('\\X2\\D8000041\\X0\\');", "#1=A('\\X2\\0041D800\\X0\\');"
    , "#1=A('\\X4\\0000DFFF\\X0\\');", "#1=A(1.E);"
    , "#1=A('unterminated);", "#1=A(/* unterminated);"
    ]
  bad <- decode (wrap "#1=A(#2);#1=B();")
  assert "reference diagnostics" (validateReferences bad == [DuplicateId (EntityId 1), MissingReference (EntityId 1) (EntityId 2)])
  assert "duplicate index" (isLeft (entityIndex bad))
  assert "counts" (entityCounts bad == M.fromList [("A",1),("B",1)])
  repeated <- decode (wrap "#1=A();#1=B();#2=C(#1);#1=D();#2=E();#3=F(#2);")
  let expectedDuplicates = [DuplicateId (EntityId 1), DuplicateId (EntityId 1), DuplicateId (EntityId 2)]
  assert "index continues after duplicates in source order" (entityIndex repeated == Left expectedDuplicates)
  assert "duplicates preserve subsequent reference targets" (validateReferences repeated == expectedDuplicates)
  index <- either (fail . show) pure (entityIndex model)
  assert "index preserves instances" (M.elems index == entities model)
  assert "diagnostics printable" (not (null (show (validateReferences bad))))
  let mk v = StepFile [] (DataSection Nothing [Entity (EntityId 1) (Record "A" [v] :| [])] :| [])
  assert "writing does not run validation" ("A(oops);" `T.isInfixOf` writeStep (mk (RealValue "oops")))
  writerReject (mk (RealValue "oops"))
  writerReject (mk (RealValue "1"))
  mapM_ (writerReject . mk . BinaryValue) ["", "F", "4", "40", "1", "2", "3", "18", "24", "32", "0a"]
  mapM_ (\name -> do
    writerReject (mk (Typed name (IntegerValue 1)))
    writerReject (StepFile [] (DataSection Nothing [Entity (EntityId 1) (Record name [] :| [])] :| [])))
    ["!", "!1"]
  let multi = StepFile [] (DataSection (Just [StringValue "one", Aggregate [StringValue "S"]]) [] :| [DataSection Nothing []])
  let encoded = writeStep multi
  assert "multiple sections" (parseStep "multi" encoded == Right multi)
  putStrLn "syntax and negative examples passed"

assert :: String -> Bool -> IO ()
assert label ok = unless ok (fail label)

wrap :: T.Text -> T.Text
wrap body = "ISO-10303-21;HEADER;ENDSEC;DATA;" <> body <> "ENDSEC;END-ISO-10303-21;"

decode :: T.Text -> IO StepFile
decode = either (fail . show) pure . parseStep "example"

roundtrip :: T.Text -> IO ()
roundtrip body = do
  file <- decode (wrap body)
  let encoded = writeStep file
  assert "syntax roundtrip" (parseStep "encoded" encoded == Right file)

reject :: T.Text -> IO ()
reject body = case parseStep "bad" (wrap body) of
  Right _ -> fail ("must reject: " ++ T.unpack body)
  Left err -> assert "parse diagnostic" (not (null (show err)))

writerReject :: StepFile -> IO ()
writerReject f = case validateEncoding f of
  Right _ -> fail "encoding validator accepted malformed value"
  Left err -> assert "encoding diagnostic" (T.length err > 0)

corpus :: FilePath -> IO ()
corpus name = do
  source <- TIO.readFile ("test/corpus" </> name)
  file <- either (fail . show) pure (parseStep name source)
  let output = writeStep file
  assert (name ++ " roundtrip") (parseStep name output == Right file)
  assert (name ++ " references") (null (validateReferences file))
  putStrLn (name ++ ": " ++ show (length (entities file)) ++ " instances, " ++ show (M.size (entityCounts file)) ++ " entity kinds; roundtrip and references passed")
