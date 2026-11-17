{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module Generate (main, generated, checkGenerated) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import Data.Foldable (toList)
import System.Directory (createDirectoryIfMissing)
import System.FilePath (takeDirectory)
import Stepladder.Express.Extract
import Stepladder.Express.Haskell
import Stepladder.Express.Lexer
import qualified Stepladder.Express.Plan as Plan
import Stepladder.Express.Source (parseSchemaSource)
import Stepladder.Express.Type

load :: FilePath -> IO SchemaLayout
load path = do
  bytes <- B.readFile path
  tokens <- either (fail . show) pure (lexExpress bytes)
  either (fail . show) pure (extractLayout tokens)

loadPlan :: FilePath -> IO Plan.SourcePlan
loadPlan path = do
  bytes <- B.readFile path
  tokens <- either (fail . show) pure (lexExpress bytes)
  source <- either (fail . show) pure (parseSchemaSource tokens)
  either fail pure (Plan.compileSource path source)

generated :: IO [(FilePath,String)]
generated = do
  oldPlan <- loadPlan "test-shared/old.exp"
  modernPlan <- loadPlan "test-shared/modern.exp"
  old <- load "test-shared/old.exp"
  modern <- load "test-shared/modern.exp"
  ap203 <- load "test/upstream/express/ap203.exp"
  ap214 <- load "test/upstream/express/ap214e3.exp"
  ap242 <- load "test/upstream/express/ap242.exp"
  let names = map TypeName ["SAMPLE","SETTING","EMPTY","NARROWED","CHOICE_BOX","COMPUTED_SAMPLE","WIDE"]
      unchanged = [(name,name,[]) | name <- names]
      oldMapping = unchanged ++ [(TypeName "OLD_NAME",TypeName "NEW_NAME",
        [((TypeName "OLD_NAME",TypeName "OLD_FIELD"),(TypeName "NEW_NAME",TypeName "NEW_FIELD"))])]
      modernMapping = unchanged ++ [(TypeName "NEW_NAME",TypeName "NEW_NAME",[])]
      geometry = map TypeName ["CARTESIAN_POINT","DIRECTION","VECTOR","AXIS1_PLACEMENT",
        "AXIS2_PLACEMENT_2D","AXIS2_PLACEMENT_3D","LINE","CIRCLE","ELLIPSE","PLANE",
        "CYLINDRICAL_SURFACE","CONICAL_SURFACE","SPHERICAL_SURFACE","TOROIDAL_SURFACE"]
      geometryMapping = [(name,name,[]) | name <- geometry]
      outputs =
        [ ("SharedDomain",generateSharedTypes "SharedDomain" (names ++ [TypeName "NEW_NAME"]) modern)
        , ("SharedOld",generateMappedCodecs "SharedOld" "SharedDomain" old modern oldMapping)
        , ("SharedModern",generateMappedCodecs "SharedModern" "SharedDomain" modern modern modernMapping)
        , ("SharedGeometry",generateSharedTypes "SharedGeometry" geometry ap242)
        , ("SharedAP203",generateMappedCodecs "SharedAP203" "SharedGeometry" ap203 ap242 geometryMapping)
        , ("SharedAP214",generateMappedCodecs "SharedAP214" "SharedGeometry" ap214 ap242 geometryMapping)
        , ("SharedAP242",generateMappedCodecs "SharedAP242" "SharedGeometry" ap242 ap242 geometryMapping)
        ]
  unified <- either fail pure (generateUnifiedEntityImplementations "Unified"
    [("Internal." ++ C.unpack name,[TypeName name])
    | (TypeName name,_) <- toList (schemaLayoutDeclarations modern)] modernPlan
    [("Old",oldPlan,oldMapping),("Modern",modernPlan,modernMapping)])
  baseline <- traverse (\(name,result) -> (,) ("test-shared/" ++ name ++ ".hs") <$> either fail pure result) outputs
  pure (baseline ++ [("test-shared/" ++ map (\c -> if c == '.' then '/' else c) name ++ ".hs",body)
    | (name,body) <- unified])

main :: IO ()
main = generated >>= mapM_ (\(path,body) -> do
  createDirectoryIfMissing True (takeDirectory path)
  writeFile path body)

checkGenerated :: IO ()
checkGenerated = do
  checkRejectedMappings
  outputs <- generated
  forM_ outputs $ \(path,expected) -> do
    actual <- readFile path
    unless (actual == expected) (fail ("stale shared schema output: " ++ path))
  putStrLn "Shared schema: all generated modules match current source schemas and generator"

-- Capability gaps reject generation instead of emitting an old-wire codec that
-- changes tags, loses a supplied field, or fabricates a required value.
checkRejectedMappings :: IO ()
checkRejectedMappings = do
  let parse bytes = do
        tape <- either (fail . show) pure (lexExpress bytes)
        either (fail . show) pure (extractLayout tape)
      schema body = "SCHEMA test; " <> body <> " END_SCHEMA;"
      request = [(TypeName "SAMPLE",TypeName "SAMPLE",[])]
      reject label oldBody newBody = do
        old <- parse (schema oldBody)
        modern <- parse (schema newBody)
        case generateMappedCodecs "Rejected" "Domain" old modern request of
          Left _ -> pure ()
          Right _ -> fail ("unchecked mapping accepted: " ++ label)
      a = "TYPE b = INTEGER; END_TYPE; TYPE c = REAL; END_TYPE; "
      direct = a <> "TYPE a = SELECT(b,c); END_TYPE; TYPE s = SELECT(a); END_TYPE; ENTITY sample; f:s; END_ENTITY;"
      alias = a <> "TYPE x = SELECT(b,c); END_TYPE; TYPE a = x; END_TYPE; TYPE s = SELECT(a); END_TYPE; ENTITY sample; f:s; END_ENTITY;"
  reject "direct SELECT to alias wrapper" direct alias
  reject "alias wrapper to direct SELECT" alias direct
  reject "same name, different scalar encoding"
    "TYPE measure=REAL; END_TYPE; ENTITY sample; f:measure; END_ENTITY;"
    "TYPE measure=STRING; END_TYPE; ENTITY sample; f:measure; END_ENTITY;"
  reject "unmapped old information"
    "ENTITY sample; a,b:INTEGER; END_ENTITY;" "ENTITY sample; a:INTEGER; END_ENTITY;"
  reject "missing required representation"
    "ENTITY sample; a:INTEGER; END_ENTITY;" "ENTITY sample; a,b:INTEGER; END_ENTITY;"
  reject "optional source into required representation"
    "ENTITY sample; a:OPTIONAL INTEGER; END_ENTITY;" "ENTITY sample; a:INTEGER; END_ENTITY;"
  reject "different array index meaning"
    "ENTITY sample; a:ARRAY[0:1] OF REAL; END_ENTITY;" "ENTITY sample; a:ARRAY[1:2] OF REAL; END_ENTITY;"
  reject "same-spelled bounds with different defining constants"
    "CONSTANT low:INTEGER:=1; high:INTEGER:=2; END_CONSTANT; ENTITY sample; a:ARRAY[low:high] OF INTEGER; END_ENTITY;"
    "CONSTANT low:INTEGER:=0; high:INTEGER:=1; END_CONSTANT; ENTITY sample; a:ARRAY[low:high] OF INTEGER; END_ENTITY;"
  old <- parse (schema "ENTITY sample; a,b:INTEGER; END_ENTITY;")
  modern <- parse (schema "ENTITY sample; c:INTEGER; END_ENTITY;")
  let key n = (TypeName "SAMPLE",TypeName n)
  forM_ [[(key "A",key "C"),(key "B",key "C")],[(key "MISSING",key "C")]] $ \renames ->
    case generateMappedCodecs "Rejected" "Domain" old modern [(TypeName "SAMPLE",TypeName "SAMPLE",renames)] of
      Left _ -> pure ()
      Right _ -> fail "invalid qualified field mapping accepted"
  putStrLn "Shared codec capability checks: SELECT wrappers, incompatible values, lost fields, absence, index domains and invalid mappings rejected"
