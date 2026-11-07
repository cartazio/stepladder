{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Layout extraction, not EXPRESS expression validation or execution.
module Stepladder.Express.Extract (SchemaLayout(..), extractLayout) where

import qualified Data.ByteString.Char8 as B
import Data.Primitive.SmallArray (SmallArray, smallArrayFromList)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Entity
import Stepladder.Express.Schema (DeclarationBody(..))
import Stepladder.Express.Type
import Stepladder.Internal.Express.Parser

data SchemaLayout = SchemaLayout
  { schemaLayoutName :: !TypeName
  , schemaLayoutDeclarations :: !(SmallArray (TypeName, DeclarationBody TypeName))
  } deriving (Eq, Show)

-- | Extract one self-contained schema's type and entity layouts, including
-- derived headers. Declaration delimiters and formula grouping are checked;
-- expression meaning, WHERE rules and algorithm bodies are not validated.
-- USE/REFERENCE imports are rejected, rather than silently losing their scope.
-- The source token tape remains the caller's source for later expression work.
extractLayout :: L.Tokens -> Either ParseError SchemaLayout
extractLayout tokens = do
  (layout, end) <- runParserAt schema tokens 0
  if end == L.tokenCount tokens then Right layout
    else Left (ParseError end (maybe (L.sourceLength tokens) (\(_,offset,_) -> offset) (L.tokenAt tokens end)) "end of schema input")

schema :: Parser SchemaLayout
schema = do
  expect "SCHEMA"
  label <- name
  expect ";"
  SchemaLayout label <$> declarations []

declarations :: [(TypeName, DeclarationBody TypeName)] -> Parser (SmallArray (TypeName, DeclarationBody TypeName))
declarations reversed = do
  next <- spelling
  case next of
    "END_SCHEMA" -> advance >> expect ";" >> pure (smallArrayFromList (reverse reversed))
    "TYPE" -> do
      advance
      label <- name
      expect "="
      body <- subparse parseTypeAt
      expect ";"
      skipBody "END_TYPE"
      declarations ((label, DefinedType body):reversed)
    "ENTITY" -> do
      body <- subparse parseEntityLayoutAt
      hasDerived <- accept "DERIVE"
      headers <- if hasDerived then derivedHeaders [] else pure (smallArrayFromList [])
      skipBody "END_ENTITY"
      declarations ((entityTypeName body, EntityType (body {entityDerivedHeaders = headers})):reversed)
    "FUNCTION" -> advance >> skipBody "END_FUNCTION" >> declarations reversed
    "PROCEDURE" -> advance >> skipBody "END_PROCEDURE" >> declarations reversed
    "RULE" -> advance >> skipBody "END_RULE" >> declarations reversed
    "CONSTANT" -> advance >> skipBody "END_CONSTANT" >> declarations reversed
    "SUBTYPE_CONSTRAINT" -> advance >> skipBody "END_SUBTYPE_CONSTRAINT" >> declarations reversed
    "USE" -> bad "self-contained schema (USE imports require a schema environment)"
    "REFERENCE" -> bad "self-contained schema (REFERENCE imports require a schema environment)"
    _ -> bad "schema declaration or END_SCHEMA"

skipBody :: B.ByteString -> Parser ()
skipBody end = do
  next <- spelling
  if next == end then advance >> expect ";"
  else if B.null next || next == "END_SCHEMA" then bad (B.unpack end)
  else case next of
    "FUNCTION" -> nested "END_FUNCTION"
    "PROCEDURE" -> nested "END_PROCEDURE"
    "TYPE" -> nested "END_TYPE"
    "ENTITY" -> nested "END_ENTITY"
    "CONSTANT" -> nested "END_CONSTANT"
    _ | next `elem` ["END_FUNCTION", "END_PROCEDURE", "END_TYPE", "END_ENTITY",
                     "END_CONSTANT", "END_RULE", "END_SUBTYPE_CONSTRAINT"] -> bad (B.unpack end)
      | otherwise -> advance >> skipBody end
  where
    nested close = advance >> skipBody close >> skipBody end

derivedHeaders :: [DerivedHeader TypeName] -> Parser (SmallArray (DerivedHeader TypeName))
derivedHeaders reversed = do
  next <- spelling
  if next `elem` ["INVERSE","UNIQUE","WHERE","END_ENTITY"]
    then pure (smallArrayFromList (reverse reversed))
    else do
      header <- subparse parseDerivedHeaderAt
      expression False []
      derivedHeaders (header:reversed)
  where
    expression seen closers = do
      token <- spelling
      case token of
        ";" | seen && null closers -> advance
        "(" -> advance >> expression True (")":closers)
        "[" -> advance >> expression True ("]":closers)
        "{" -> advance >> expression True ("}":closers)
        close | close `elem` [")", "]", "}"] -> case closers of
          expected:rest | close == expected -> advance >> expression True rest
          _ -> bad "matching expression delimiter"
        _ | B.null token || token `elem` [";","END_ENTITY","END_SCHEMA","INVERSE","WHERE","UNIQUE"] ->
              bad "derived expression followed by semicolon"
          | otherwise -> advance >> expression True closers
