-- Author: Carter Schonwald
-- Storage-layout projection from retained EXPRESS source declarations.
module Stepladder.Express.Extract (SchemaLayout(..), extractLayout, layoutFromSource) where

import Data.Primitive.SmallArray (SmallArray, smallArrayFromList, sizeofSmallArray)
import Data.Foldable (toList)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Entity
import Stepladder.Express.Schema (DeclarationBody(..))
import Stepladder.Express.Type
import qualified Stepladder.Express.Source as Source

data SchemaLayout = SchemaLayout
  { schemaLayoutName :: !TypeName
  , schemaLayoutDeclarations :: !(SmallArray (TypeName, DeclarationBody TypeName))
  } deriving (Eq, Show)

-- A projection, not a second interpretation of rules. Imported declarations
-- must be resolved before the self-contained layout binder can consume them.
layoutFromSource :: Source.SchemaSource -> Either String SchemaLayout
layoutFromSource source
  | sizeofSmallArray (Source.sourceInterfaces source) /= 0 = Left "resolve schema imports before layout projection"
  | otherwise = SchemaLayout (Source.sourceName source)
      . smallArrayFromList . concat <$> traverse project (toList (Source.sourceDeclarations source))
  where
    project (Source.SourceType label valueType _) = Right [(label, DefinedType valueType)]
    project (Source.SourceExtendedType _ _ _) = Left "assemble extended type declarations before layout projection"
    project (Source.SourceEntity entity) =
      let label = Source.sourceEntityName entity
          headers = fmap (\(Source.DerivedAttribute header _) -> header) (Source.sourceDerived entity)
          layout = EntityLayout label (Source.sourceInstantiation entity)
            (Source.sourceSubtypeConstraint entity) (Source.sourceSupertypes entity)
            (Source.sourceExplicit entity) headers
      in Right [(label,EntityType layout)]
    project _ = Right []

-- | Parse one self-contained schema, then project its layouts. Call
-- 'Source.parseSchemaSource' directly when rules and executable bodies are
-- needed. Parsing does not establish name/type correctness or evaluate rules.
extractLayout :: L.Tokens -> Either ParseError SchemaLayout
extractLayout tokens = do
  source <- Source.parseSchemaSource tokens
  either (Left . ParseError 0 0) Right (layoutFromSource source)
