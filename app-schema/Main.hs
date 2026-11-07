-- Author: Carter Schonwald
module Main (main) where

import qualified Data.ByteString as B
import Data.Foldable (toList)
import Data.List (sortOn)
import Data.List.NonEmpty (NonEmpty(..))
import qualified Data.ByteString.Char8 as C
import Data.Ord (Down(..))
import System.Environment (getArgs)
import Stepladder.Express.Lexer (lexExpress)
import Stepladder.Express.Extract (SchemaLayout(..), extractLayout)
import Stepladder.Express.Haskell (generateTypes, generateDecoders, generateEventDecoders, generateEncoders, generateExternalEncoders, generateExternalDecoders, generateComposite, SchemaModules(..), generateDispatch)
import Stepladder.Express.Type (TypeName(..))
import Stepladder.Express.Schema
import Stepladder.Express.Entity (entityExplicitAttributes)

data LayoutMatch = Matching | Changed | Missing deriving (Eq, Show)

main :: IO ()
main = do
  arguments <- getArgs
  case arguments of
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
      , "  dispatch input.exp output.hs Module.Name Types.Module Token.Module Event.Module Writer.Module"
      , "  compare-layouts source.exp target.exp"
      ]
  where
    loadLayout path = do
      bytes <- B.readFile path
      tokens <- either (fail . show) pure (lexExpress bytes)
      either (fail . show) pure (extractLayout tokens)
    bindLayout = either (fail . show) pure . bindSchema . toList . schemaLayoutDeclarations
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
