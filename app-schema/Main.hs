-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (forM_)
import qualified Data.ByteString as B
import Data.Foldable (toList)
import Data.List (sortOn, inits, partition, nub, transpose)
import Data.List.NonEmpty (NonEmpty(..))
import qualified Data.ByteString.Char8 as C
import Data.Ord (Down(..))
import qualified Data.Map.Strict as Map
import System.Environment (getArgs)
import Stepladder.Express.Lexer (lexExpress)
import Stepladder.Express.Extract (SchemaLayout(..), extractLayout)
import Stepladder.Express.Haskell (generateTypes, generateDecoders, generateEventDecoders, generateEncoders, generateExternalEncoders, generateExternalDecoders, generateComposite, generateRecordDispatch, generateComponents, SchemaModules(..), generateDispatch)
import Stepladder.Express.Type (TypeName(..))
import Stepladder.Express.Haskell (generateComponentDecoders)
import Stepladder.Express.Schema
import Stepladder.Express.Entity (entityExplicitAttributes, attributePresence, attributeType)
import Stepladder.Express.Layout (ExternalComponent(..), externalComponents)

data LayoutMatch = Matching | Changed | Missing deriving (Eq, Show)

main :: IO ()
main = do
  arguments <- getArgs
  case arguments of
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
