-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString as B
import Data.Foldable (toList)
import Data.List (sortOn, inits, partition, nub, transpose)
import Data.List.NonEmpty (NonEmpty(..))
import qualified Data.ByteString.Char8 as C
import Data.Ord (Down(..))
import Data.Primitive.SmallArray (smallArrayFromList)
import qualified Data.Map.Strict as Map
import System.Environment (getArgs)
import System.IO (readFile', hPutStrLn, stderr)
import System.Directory (createDirectoryIfMissing, doesFileExist)
import System.FilePath ((</>), takeDirectory, pathSeparator)
import Stepladder.Express.Lexer (lexExpress)
import Stepladder.Express.Extract (SchemaLayout(..), extractLayout)
import Stepladder.Express.Haskell (generateTypes, generateDecoders, generateEventDecoders, generateEncoders, generateExternalEncoders, generateExternalDecoders, generateComposite, generateRecordDispatch, generateComponents, SchemaModules(..), generateDispatch)
import Stepladder.Express.Type (TypeName(..), TypeExpr(..), Presence(..))
import Stepladder.Express.Haskell (generateComponentDecoders)
import Stepladder.Express.Haskell (generatePartitionInventory, generatePartitionedSchema, generateSharedTypes, generateMappedCodecs, generateUnifiedEntityImplementations)
import qualified Stepladder.Express.Plan as Plan
import Stepladder.Express.Source (parseSchemaSource)
import qualified Stepladder.Express.Entity as Entity
import Stepladder.Express.Schema
import Stepladder.Express.Entity (entityExplicitAttributes, attributePresence, attributeType)
import Stepladder.Express.Layout (ExternalComponent(..), externalComponents)

data LayoutMatch = Matching | Changed | Missing deriving (Eq, Show)

main :: IO ()
main = do
  arguments <- getArgs
  case arguments of
    "unified" : commonSource : ownership : outputRoot : moduleName : editionArgs -> do
      nativeCommon <- loadPlan commonSource
      let storageChanges = Map.fromList
            [ ((TypeName (C.pack owner),TypeName (C.pack field)),change)
            | (change,fields) <-
                [(collect,[("APPLIED_NAME_ASSIGNMENT","ITEM"),
                   ("KINEMATIC_ANALYSIS_RESULT","RESULT"),("KINEMATIC_CONTROL","CONTAINED_KINEMATIC_PROGRAMS")]),
                 (allowAbsent,[("KINEMATIC_PATH","SEGMENTS"),("KINEMATIC_PATH","T_START"),
                   ("KINEMATIC_LINK_REPRESENTATION","REPRESENTED_LINK")])]
            , (owner,field) <- fields ]
          collect attribute = attribute { Entity.attributeType = SetType Nothing (Entity.attributeType attribute) }
          allowAbsent attribute = attribute { Entity.attributePresence = Optional }
          originalLayout = Plan.sourceLayout nativeCommon
          -- A computed old-edition dimension has no supplied reference ID.
          -- Widen storage only; nativeCommon retains the edition's requirement.
          retainedDerived = Map.fromList
            [(TypeName (C.pack "CONVERSION_BASED_UNIT"),
              [attribute { Entity.attributeName = Entity.RedeclaredAttribute parent field Nothing,
                           Entity.attributePresence = Optional }])
            | (parent,EntityType entity) <- toList (schemaLayoutDeclarations originalLayout),
              parent == TypeName (C.pack "NAMED_UNIT"),
              attribute <- toList (Entity.entityExplicitAttributes entity),
              Entity.DeclaredAttribute field <- [Entity.attributeName attribute],
              field == TypeName (C.pack "DIMENSIONS")]
          widen (name,EntityType entity) = (name,EntityType (entity
            { Entity.entityExplicitAttributes = smallArrayFromList (Map.findWithDefault [] name retainedDerived ++
                map (\attribute ->
                case Entity.attributeName attribute of
                  Entity.DeclaredAttribute field -> Map.findWithDefault id (name,field) storageChanges attribute
                  _ -> attribute)
                (toList (Entity.entityExplicitAttributes entity))) }))
          widen declaration = declaration
          commonPlan = Plan.withStorageLayout (originalLayout { schemaLayoutDeclarations =
            fmap widen (schemaLayoutDeclarations originalLayout) }) nativeCommon
      let common = Plan.sourceLayout commonPlan
      rows <- lines <$> readFile ownership
      assignments <- traverse (\line -> case words line of
        [name,owner] -> pure (owner,[TypeName (C.pack name)])
        _ -> fail ("expected EXPRESS_NAME Module.Part: " ++ line))
        [line | line <- rows, not (null (words line)), take 1 (dropWhile (== ' ') line) /= "#"]
      let pairs [] = Right []
          pairs (flag:source:rest) = ((flag,source):) <$> pairs rest
          pairs _ = Left "editions must be Flag input.exp pairs"
          commonNames = Map.fromList [(name,()) | (name,EntityType _) <- toList (schemaLayoutDeclarations common)]
      inputs <- either fail pure (pairs editionArgs)
      editions <- traverse (\(flag,source) -> do
        wirePlan <- loadPlan source
        let wire = Plan.sourceLayout wirePlan
            -- Explicit endpoint correspondence: AP214 FIRST/SECOND_LINK become
            -- the inherited EDGE_START/EDGE_END fields of the shared joint.
            correspondence name
              | flag == "AP214", name == TypeName (C.pack "KINEMATIC_ANALYSIS_RESULT") =
                  [((name,TypeName (C.pack "CONTAINED_KINEMATIC_RESULTS")),(name,TypeName (C.pack "RESULT")))]
              | flag == "AP214", name == TypeName (C.pack "APPLIED_NAME_ASSIGNMENT") =
                  [((name,TypeName (C.pack "ITEMS")),(name,TypeName (C.pack "ITEM")))]
              | flag == "AP214", name == TypeName (C.pack "KINEMATIC_JOINT") =
                  [((TypeName (C.pack "KINEMATIC_JOINT"),TypeName (C.pack old)),
                    (TypeName (C.pack "EDGE"),TypeName (C.pack modern)))
                  | (old,modern) <- [("FIRST_LINK","EDGE_START"),("SECOND_LINK","EDGE_END")]]
              | otherwise = []
            mappings = [(name,name,correspondence name) | (name,EntityType _) <- toList (schemaLayoutDeclarations wire),
                          Map.member name commonNames]
        let omitted = [name | (name,EntityType _) <- toList (schemaLayoutDeclarations wire),
                              Map.notMember name commonNames]
        forM_ omitted $ \name -> hPutStrLn stderr
          ("unmapped edition entity: " ++ flag ++ " " ++ show name ++
           " (source " ++ source ++ "; absent from " ++ commonSource ++ ")")
        pure (flag,wirePlan,mappings)) inputs
      outputs <- either fail pure (generateUnifiedEntityImplementations moduleName
        (Map.toAscList (Map.fromListWith (++) assignments)) commonPlan editions)
      let path name = outputRoot </> map (\c -> if c == '.' then pathSeparator else c) name
      forM_ outputs $ \(name,body) -> do
        let target = path name ++ ".hs"
        createDirectoryIfMissing True (takeDirectory target)
        writeIfChanged target body
      writeIfChanged (path moduleName ++ ".modules") (unlines (map fst outputs))
    "shared-types" : source : target : moduleName : selected -> do
      layout <- loadLayout source
      let names = if null selected then map fst (toList (schemaLayoutDeclarations layout))
            else map (TypeName . C.pack) selected
      output <- either fail pure (generateSharedTypes moduleName names layout)
      writeIfChanged target output
    "mapped-codecs" : wireSource : commonSource : target : moduleName : typesModule : selected -> do
      wire <- loadLayout wireSource
      common <- loadLayout commonSource
      let names = if null selected then [name | (name, EntityType _) <- toList (schemaLayoutDeclarations wire)]
            else map (TypeName . C.pack) selected
      output <- either fail pure (generateMappedCodecs moduleName typesModule wire common
        [(name,name,[]) | name <- names])
      writeIfChanged target output
    ["partition-inventory", source] -> do
      layout <- loadLayout source
      either fail putStr (generatePartitionInventory layout)
    ["partitioned", source, ownership, outputRoot, moduleName] -> do
      layout <- loadLayout source
      rows <- lines <$> readFile ownership
      assignments <- traverse (\line -> case words line of
        [name, owner] -> pure (owner, [TypeName (C.pack name)])
        _ -> fail ("expected EXPRESS_NAME Module.Part in ownership plan: " ++ line))
        [line | line <- rows, not (null (words line)), take 1 (dropWhile (== ' ') line) /= "#"]
      let groups = Map.toAscList (Map.fromListWith (++) assignments)
      outputs <- either fail pure (generatePartitionedSchema moduleName groups layout)
      let path name = outputRoot </> map (\c -> if c == '.' then pathSeparator else c) name
      forM_ outputs $ \(name, body) -> do
        let target = path name ++ ".hs"
        createDirectoryIfMissing True (takeDirectory target)
        writeIfChanged target body
      writeIfChanged (path moduleName ++ ".modules") (unlines (map fst outputs))
    ["component-decoders", source, target, moduleName, componentsModule, readersModule] -> do
      layout <- loadLayout source
      output <- either fail pure (generateComponentDecoders moduleName componentsModule readersModule layout)
      writeFile target output
    ["attributes", source, entity] -> do
      layout <- loadLayout source
      schema <- bindLayout layout
      declaration <- maybe (fail "unknown entity") pure
        (lookupDeclaration (TypeName (C.pack entity)) schema)
      slots <- either (fail . show) (pure . toList) (entityParameterSlots declaration)
      putStrLn "Zero-based internal-mapping slots; effective attributes, not a validation result."
      forM_ (zip [0 :: Int ..] slots) $ \(index, slot) ->
        print (index, declarationName (slotOrigin slot), slotOriginalName slot,
          attributePresence (slotAttribute slot),
          fmap declarationName (attributeType (slotAttribute slot)), slotMode slot)
    ["components", source, target, moduleName, typesModule, eventsModule, writerModule] -> do
      layout <- loadLayout source
      output <- either fail pure (generateComponents moduleName typesModule eventsModule writerModule layout)
      writeFile target output
    "record-dispatch" : source : target : moduleName : typesModule : eventsModule : writerModule : requested -> do
      layout <- loadLayout source
      selected <- case if null requested
          then [name | (name, EntityType _) <- toList (schemaLayoutDeclarations layout)]
          else map (TypeName . C.pack) requested of
        first : rest -> pure (first :| rest)
        [] -> fail "record dispatch requires at least one entity"
      output <- either fail pure (generateRecordDispatch moduleName typesModule eventsModule writerModule
        selected layout)
      writeFile target output
    ["external-prefixes", source] -> do
      layout <- loadLayout source
      schema <- bindLayout layout
      paths <- traverse (externalPath schema)
        [name | (name, EntityType _) <- toList (schemaLayoutDeclarations layout)]
      let prefixes = Map.fromListWith (++) (concat paths)
          conflicts = [(prefix, alternatives) | (prefix, choices) <- Map.toAscList prefixes,
                        let alternatives = groupFields choices, length alternatives > 1]
      putStrLn "Named-entity external prefixes only; differing signatures do not establish decoding incompatibility."
      putStrLn ("entities=" ++ show (length paths) ++ " prefixes=" ++ show (Map.size prefixes) ++
        " differing=" ++ show (length conflicts))
      forM_ conflicts $ \(prefix, alternatives) -> do
        let differing = filter ((> 1) . length) (map nub (transpose (map snd alternatives)))
        print (prefix, [(take 2 names, length names) | (names, _) <- alternatives], differing)
    "composite" : source : target : moduleName : typesModule : eventsModule : writerModule : first : rest -> do
      layout <- loadLayout source
      output <- either fail pure (generateComposite moduleName typesModule eventsModule writerModule
        (fmap (TypeName . C.pack) (first :| rest)) layout)
      writeFile target output
    ["external-decoders", source, target, moduleName, typesModule, eventsModule] -> do
      layout <- loadLayout source
      output <- either fail pure (generateExternalDecoders moduleName typesModule eventsModule layout)
      writeFile target output
    ["external-encoders", source, target, moduleName, typesModule, writerModule] -> do
      layout <- loadLayout source
      output <- either fail pure (generateExternalEncoders moduleName typesModule writerModule layout)
      writeFile target output
    ["dispatch", source, target, moduleName, typesModule, tokenModule, eventModule, writerModule] -> do
      layout <- loadLayout source
      output <- either fail pure (generateDispatch moduleName
        (SchemaModules typesModule tokenModule eventModule writerModule) layout)
      writeFile target output
    ["compare-layouts", source, target] -> do
      sourceLayout <- loadLayout source
      targetLayout <- loadLayout target
      sourceSchema <- bindLayout sourceLayout
      targetSchema <- bindLayout targetLayout
      comparisons <- traverse (compareEntity sourceSchema targetSchema)
        [name | (name, EntityType _) <- toList (schemaLayoutDeclarations sourceLayout)]
      putStrLn "Entity parameter signatures only; matching signatures do not establish schema equivalence."
      putStrLn ("matching=" ++ show (length [() | (_, Matching) <- comparisons])
        ++ " changed=" ++ show (length [() | (_, Changed) <- comparisons])
        ++ " missing=" ++ show (length [() | (_, Missing) <- comparisons]))
      mapM_ print [(name, result) | (name, result) <- comparisons, result /= Matching]
    ["event-decoders", source, target, moduleName, typesModule] -> do
      bytes <- B.readFile source
      tokens <- either (fail . show) pure (lexExpress bytes)
      layout <- either (fail . show) pure (extractLayout tokens)
      output <- either fail pure (generateEventDecoders moduleName typesModule layout)
      writeFile target output
    ["encoders", source, target, moduleName, typesModule] -> do
      bytes <- B.readFile source
      tokens <- either (fail . show) pure (lexExpress bytes)
      layout <- either (fail . show) pure (extractLayout tokens)
      output <- either fail pure (generateEncoders moduleName typesModule layout)
      writeFile target output
    ["arities", source] -> do
      bytes <- B.readFile source
      tokens <- either (fail . show) pure (lexExpress bytes)
      layout <- either (fail . show) pure (extractLayout tokens)
      schema <- either (fail . show) pure (bindSchema (toList (schemaLayoutDeclarations layout)))
      counts <- traverse (countEntity schema) (toList (schemaLayoutDeclarations layout))
      mapM_ print (take 30 (sortOn (Down . third) [entry | Just entry <- counts]))
    ["decoders", source, target, moduleName, typesModule] -> do
      bytes <- B.readFile source
      tokens <- either (fail . show) pure (lexExpress bytes)
      layout <- either (fail . show) pure (extractLayout tokens)
      output <- either fail pure (generateDecoders moduleName typesModule layout)
      writeFile target output
    [source, target, moduleName] -> do
      bytes <- B.readFile source
      tokens <- either (fail . show) pure (lexExpress bytes)
      layout <- either (fail . show) pure (extractLayout tokens)
      output <- either fail pure (generateTypes moduleName layout)
      writeFile target output
    _ -> fail $ unlines
      [ "usage: stepladder-schema input.exp output.hs Module.Name"
      , "  unified common.exp ownership.txt output-root Module.Name Flag input.exp [Flag input.exp ...]"
      , "  shared-types common.exp output.hs Module.Name [Declaration...]"
      , "  mapped-codecs wire.exp common.exp output.hs Module.Name Common.Types [Entity...]"
      , "  partition-inventory input.exp"
      , "  partitioned input.exp ownership.txt output-root Module.Name"
      , "  decoders|event-decoders|encoders input.exp output.hs Module.Name Types.Module"
      , "  external-encoders input.exp output.hs Module.Name Types.Module Writer.Module"
      , "  external-decoders input.exp output.hs Module.Name Types.Module Events.Module"
      , "  composite input.exp output.hs Module.Name Types.Module Events.Module Writer.Module Leaf..."
      , "  components input.exp output.hs Module.Name Types.Module Events.Module Writer.Module"
      , "  component-decoders input.exp output.hs Module.Name Components.Module Readers.Module"
      , "  record-dispatch input.exp output.hs Module.Name Types.Module Events.Module ExternalWriter.Module [Entity...] (default: all entities)"
      , "  dispatch input.exp output.hs Module.Name Types.Module Token.Module Event.Module Writer.Module"
      , "  compare-layouts source.exp target.exp"
      , "  attributes input.exp entity_name"
      , "  external-prefixes input.exp"
      ]
  where
    loadPlan path = do
      bytes <- B.readFile path
      tokens <- either (fail . show) pure (lexExpress bytes)
      source <- either (fail . show) pure (parseSchemaSource tokens)
      either fail pure (Plan.compileSource path source)
    loadLayout path = do
      bytes <- B.readFile path
      tokens <- either (fail . show) pure (lexExpress bytes)
      either (fail . show) pure (extractLayout tokens)
    bindLayout = either (fail . show) pure . bindSchema . toList . schemaLayoutDeclarations
    externalPath schema name = do
      declaration <- maybe (fail "missing external entity") pure (lookupDeclaration name schema)
      records <- either fail pure (externalComponents declaration)
      let names = [declarationName owner | ExternalComponent owner _ <- records]
          fields (ExternalComponent _ slots) =
            [(slotOriginalName slot, attributePresence (slotAttribute slot),
              fmap declarationName (attributeType (slotAttribute slot)), slotMode slot) | (_,slot) <- slots]
      pure [(prefix, [(name, fields record)]) | (prefix, record) <- zip (drop 1 (inits names)) records]
    groupFields [] = []
    groupFields ((name, fields):rest) =
      let (same, different) = partition ((== fields) . snd) rest
      in (name : map fst same, fields) : groupFields different
    signature declaration = do
      slots <- either (fail . show) (pure . toList) (entityParameterSlots declaration)
      pure [(declarationName (slotOrigin slot), slotOriginalName slot,
             fmap declarationName (slotAttribute slot), slotMode slot) | slot <- slots]
    compareEntity source target name = do
      declaration <- maybe (fail "missing source declaration") pure (lookupDeclaration name source)
      expected <- signature declaration
      case lookupDeclaration name target of
        Just other | EntityType _ <- declarationBody other -> do
          actual <- signature other
          pure (name, if expected == actual then Matching else Changed)
        _ -> pure (name, Missing)
    third (_,_,value) = value
    countEntity schema (name, body) = case body of
      DefinedType _ -> pure Nothing
      EntityType layout -> do
        declaration <- maybe (fail "missing bound entity") pure (lookupDeclaration name schema)
        slots <- either (fail . show) (pure . toList) (entityParameterSlots declaration)
        pure (Just (name, length (toList (entityExplicitAttributes layout)), length (filter ((== Supplied) . slotMode) slots)))

-- Stable source timestamps keep regeneration from invalidating unchanged files.
writeIfChanged :: FilePath -> String -> IO ()
writeIfChanged target body = do
  exists <- doesFileExist target
  same <- if exists then (== body) <$> readFile' target else pure False
  unless same (writeFile target body)
