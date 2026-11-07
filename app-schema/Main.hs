-- Author: Carter Schonwald
module Main (main) where

import qualified Data.ByteString as B
import Data.Foldable (toList)
import Data.List (sortOn)
import Data.Ord (Down(..))
import System.Environment (getArgs)
import Stepladder.Express.Lexer (lexExpress)
import Stepladder.Express.Extract (SchemaLayout(..), extractLayout)
import Stepladder.Express.Haskell (generateTypes, generateDecoders, generateEventDecoders, generateEncoders)
import Stepladder.Express.Schema
import Stepladder.Express.Entity (entityExplicitAttributes)

main :: IO ()
main = do
  arguments <- getArgs
  case arguments of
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
    _ -> fail "usage: stepladder-schema input.exp output.hs Module.Name | decoders|event-decoders|encoders input.exp output.hs Module.Name Types.Module"
  where
    third (_,_,value) = value
    countEntity schema (name, body) = case body of
      DefinedType _ -> pure Nothing
      EntityType layout -> do
        declaration <- maybe (fail "missing bound entity") pure (lookupDeclaration name schema)
        slots <- either (fail . show) (pure . toList) (entityParameterSlots declaration)
        pure (Just (name, length (toList (entityExplicitAttributes layout)), length (filter ((== Supplied) . slotMode) slots)))
