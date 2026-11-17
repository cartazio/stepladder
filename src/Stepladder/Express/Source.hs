{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Retained EXPRESS schema syntax. No declaration bodies are skipped. Import
-- resolution, type checking and evaluation are separate from this source tree.
module Stepladder.Express.Source
  ( SchemaSource(..), SourceDeclaration(..), TypeExtension(..), EntitySource(..), DerivedAttribute(..)
  , InverseAttribute(..), InverseMultiplicity(..), Role(..), UniqueRule(..)
  , Interface(..), InterfaceMode(..), ImportedName(..), SubtypeDeclaration(..)
  , parseSchemaSource, parseRoutineAt, parseRuleAt
  ) where

import qualified Data.ByteString as B
import Data.Primitive.SmallArray (SmallArray, smallArrayFromList)
import Stepladder.Express.Entity
import Stepladder.Express.Expression (Expression, SourceSpan(..), parseExpressionAt)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Routine
import Stepladder.Express.Type
import Stepladder.Internal.Express.Parser

data SchemaSource = SchemaSource
  { sourceSpan :: !SourceSpan
  , sourceName :: !TypeName
  , sourceVersion :: !(Maybe B.ByteString)
  , sourceInterfaces :: !(SmallArray Interface)
  , sourceConstants :: !(SmallArray ConstantDeclaration)
  , sourceDeclarations :: !(SmallArray SourceDeclaration)
  } deriving (Eq, Show)

data SourceDeclaration
  = SourceType !TypeName !(TypeExpr TypeName) !(SmallArray DomainRule)
  | SourceExtendedType !TypeName !TypeExtension !(SmallArray DomainRule)
  | SourceEntity !EntitySource
  | SourceRoutine !(Routine SourceDeclaration)
  | SourceRule !(Rule SourceDeclaration)
  | SourceSubtype !SubtypeDeclaration
  deriving (Eq, Show)

-- Source-level declarations, not closed storage types. Booleans retain
-- EXTENSIBLE and (for SELECT) GENERIC_ENTITY independently. A base reference
-- and the locally declared alternatives must not be flattened at parse time.
data TypeExtension
  = SelectExtension !Bool !Bool !(Maybe TypeName) !(SmallArray TypeName)
  | EnumerationExtension !Bool !(Maybe TypeName) !(SmallArray TypeName)
  deriving (Eq, Show)

-- A complete entity declaration, before its storage/wire layout is projected.
-- Derived expressions are kept with their headers, never in parallel arrays.
data EntitySource = EntitySource
  { sourceEntityName :: !TypeName
  , sourceInstantiation :: !Instantiation
  , sourceSubtypeConstraint :: !(Maybe (SubtypeConstraint TypeName))
  , sourceSupertypes :: !(SmallArray TypeName)
  , sourceExplicit :: !(SmallArray (Attribute TypeName))
  , sourceDerived :: !(SmallArray DerivedAttribute)
  , sourceInverse :: !(SmallArray InverseAttribute)
  , sourceUnique :: !(SmallArray UniqueRule)
  , sourceWhere :: !(SmallArray DomainRule)
  } deriving (Eq, Show)
data DerivedAttribute = DerivedAttribute !(DerivedHeader TypeName) !Expression deriving (Eq, Show)
data InverseMultiplicity = SingleInverse | InverseSet !(Maybe Bounds) | InverseBag !(Maybe Bounds)
  deriving (Eq, Show)
data Role = Role !(Maybe TypeName) !TypeName deriving (Eq, Show)
data InverseAttribute = InverseAttribute !(AttributeName TypeName) !InverseMultiplicity !TypeName !Role
  deriving (Eq, Show)
data UniqueRule = UniqueRule !(Maybe TypeName) !(SmallArray (AttributeName TypeName)) deriving (Eq, Show)

data InterfaceMode = Use | Reference deriving (Eq, Show)
data ImportedName = ImportedName !TypeName !(Maybe TypeName) deriving (Eq, Show)
data Interface = Interface !InterfaceMode !TypeName !(Maybe (SmallArray ImportedName)) deriving (Eq, Show)
data SubtypeDeclaration = SubtypeDeclaration
  { subtypeName :: !TypeName
  , subtypeRoot :: !TypeName
  , subtypeAbstract :: !Bool
  , subtypeTotalOver :: !(Maybe (SmallArray TypeName))
  , subtypeExpression :: !(Maybe (SubtypeConstraint TypeName))
  } deriving (Eq, Show)

parseSchemaSource :: L.Tokens -> Either ParseError SchemaSource
parseSchemaSource tokens = do
  (schema,end) <- runParserAt schemaParser tokens 0
  if end == L.tokenCount tokens then Right schema
    else Left (ParseError end (maybe (L.sourceLength tokens) (\(_,offset,_) -> offset)
      (L.tokenAt tokens end)) "end of schema input")

-- Tie declaration recursion here, rather than coupling the routine parser to
-- every declaration form or introducing mutually recursive Haskell modules.
parseRoutineAt :: L.Tokens -> Int -> Either ParseError (Routine SourceDeclaration, Int)
parseRoutineAt = parseRoutineWith (runParserAt declaration)

parseRuleAt :: L.Tokens -> Int -> Either ParseError (Rule SourceDeclaration, Int)
parseRuleAt = parseRuleWith (runParserAt declaration)

schemaParser :: Parser SchemaSource
schemaParser = do
  start <- sourceStart
  expect "SCHEMA"
  label <- name
  next <- peek
  version <- case next of
    Just (kind,_,text) | kind `elem` [L.StringLiteral,L.EncodedStringLiteral] -> advance >> pure (Just text)
    _ -> pure Nothing
  expect ";"
  interfaces <- imports []
  constants <- subparse parseConstantsAt
  declarations <- itemsUntil ["END_SCHEMA"] declaration
  expect "END_SCHEMA"
  expect ";"
  end <- sourceEnd
  pure (SchemaSource (SourceSpan start end) label version interfaces constants declarations)

declaration :: Parser SourceDeclaration
declaration = do
  next <- spelling
  case next of
    "TYPE" -> do
      advance
      label <- name
      expect "="
      valueType <- declaredType
      expect ";"
      predicates <- optionalWhere "END_TYPE"
      close "END_TYPE"
      pure (either (\body -> SourceType label body predicates)
        (\body -> SourceExtendedType label body predicates) valueType)
    "ENTITY" -> SourceEntity <$> entity
    "FUNCTION" -> SourceRoutine <$> subparse parseRoutineAt
    "PROCEDURE" -> SourceRoutine <$> subparse parseRoutineAt
    "RULE" -> SourceRule <$> subparse parseRuleAt
    "SUBTYPE_CONSTRAINT" -> SourceSubtype <$> subtype
    _ -> bad "EXPRESS declaration"

declaredType :: Parser (Either (TypeExpr TypeName) TypeExtension)
declaredType = do
  next <- spelling
  if next `elem` ["EXTENSIBLE", "GENERIC_ENTITY", "SELECT", "ENUMERATION"]
    then constructed
    else Left <$> subparse parseTypeAt
  where
    constructed = do
      extensible <- accept "EXTENSIBLE"
      genericEntity <- accept "GENERIC_ENTITY"
      kind <- spelling
      case kind of
        "SELECT" -> do
          advance
          base <- basedOn
          alternatives <- localMembers base "" extensible
          pure (if not extensible && not genericEntity && base == Nothing
            then Left (SelectType alternatives)
            else Right (SelectExtension extensible genericEntity base alternatives))
        "ENUMERATION" | not genericEntity -> do
          advance
          base <- basedOn
          alternatives <- localMembers base "OF" extensible
          pure (if not extensible && base == Nothing
            then Left (EnumerationType alternatives)
            else Right (EnumerationExtension extensible base alternatives))
        _ -> bad "SELECT or ENUMERATION declaration"
    basedOn = do
      present <- accept "BASED_ON"
      if present then Just <$> name else pure Nothing
    localMembers base prefix extensible = case base of
      Just _ -> do
        present <- accept "WITH"
        if present then members else pure (smallArrayFromList [])
      Nothing -> do
        next <- spelling
        if extensible && next == ";" then pure (smallArrayFromList [])
          else do
            if prefix == "" then pure () else expect prefix
            members
    members = expect "(" >> delimited False name

entity :: Parser EntitySource
entity = do
  header <- subparse parseEntityLayoutAt
  derived <- optionalSection "DERIVE" ["INVERSE","UNIQUE","WHERE","END_ENTITY"] derivedAttribute
  inverse <- optionalSection "INVERSE" ["UNIQUE","WHERE","END_ENTITY"] inverseAttribute
  unique <- optionalSection "UNIQUE" ["WHERE","END_ENTITY"] uniqueRule
  predicates <- optionalWhere "END_ENTITY"
  close "END_ENTITY"
  pure (EntitySource (entityTypeName header) (entityInstantiation header)
    (entitySubtypeConstraint header) (entitySupertypes header) (entityExplicitAttributes header)
    derived inverse unique predicates)

derivedAttribute :: Parser DerivedAttribute
derivedAttribute = do
  header <- subparse parseDerivedHeaderAt
  value <- subparse parseExpressionAt
  expect ";"
  pure (DerivedAttribute header value)

inverseAttribute :: Parser InverseAttribute
inverseAttribute = do
  label <- subparse parseAttributeNameAt
  expect ":"
  valueType <- subparse parseTypeAt
  (multiplicity,target) <- case valueType of
    NamedType target -> pure (SingleInverse,target)
    SetType bounds (NamedType target) -> pure (InverseSet bounds,target)
    BagType bounds (NamedType target) -> pure (InverseBag bounds,target)
    _ -> bad "inverse entity type, optionally SET or BAG OF entity"
  expect "FOR"
  first <- name
  qualified <- accept "."
  role <- if qualified then Role (Just first) <$> name else pure (Role Nothing first)
  expect ";"
  pure (InverseAttribute label multiplicity target role)

uniqueRule :: Parser UniqueRule
uniqueRule = do
  second <- peekAhead 1
  label <- case second of
    Just (L.Symbol,_,":") -> Just <$> (name <* expect ":")
    _ -> pure Nothing
  fields <- referencedAttribute >>= more . (:[])
  expect ";"
  pure (UniqueRule label fields)
  where
    referencedAttribute = do
      attribute <- subparse parseAttributeNameAt
      case attribute of
        RedeclaredAttribute _ _ (Just _) -> bad "attribute reference without RENAMED"
        _ -> pure attribute
    more reversed = do
      comma <- accept ","
      if comma then referencedAttribute >>= \field -> more (field:reversed)
        else pure (smallArrayFromList (reverse reversed))

subtype :: Parser SubtypeDeclaration
subtype = do
  expect "SUBTYPE_CONSTRAINT"
  label <- name
  expect "FOR"
  root <- name
  expect ";"
  abstract <- accept "ABSTRACT"
  if abstract then close "SUPERTYPE" else pure ()
  total <- accept "TOTAL_OVER"
  covered <- if total then Just <$> (expect "(" >> delimited False name <* expect ";") else pure Nothing
  next <- spelling
  constraint <- if next == "END_SUBTYPE_CONSTRAINT" then pure Nothing
    else Just <$> (subparse parseSubtypeExpressionAt <* expect ";")
  close "END_SUBTYPE_CONSTRAINT"
  pure (SubtypeDeclaration label root abstract covered constraint)

imports :: [Interface] -> Parser (SmallArray Interface)
imports reversed = do
  next <- spelling
  if next `elem` ["USE","REFERENCE"] then do
    advance
    expect "FROM"
    schema <- name
    specified <- accept "("
    names <- if specified then Just <$> delimited False importedName else pure Nothing
    expect ";"
    imports (Interface (if next == "USE" then Use else Reference) schema names:reversed)
  else pure (smallArrayFromList (reverse reversed))
  where
    importedName = do
      original <- name
      renamed <- accept "AS"
      replacement <- if renamed then Just <$> name else pure Nothing
      pure (ImportedName original replacement)

close :: B.ByteString -> Parser ()
close token = expect token >> expect ";"

optionalWhere :: B.ByteString -> Parser (SmallArray DomainRule)
optionalWhere terminator = do
  next <- spelling
  if next == "WHERE" then subparse (parseWhereAt terminator) else pure (smallArrayFromList [])

optionalSection :: B.ByteString -> [B.ByteString] -> Parser a -> Parser (SmallArray a)
optionalSection keyword terminators item = do
  present <- accept keyword
  if present then item >>= \first -> itemsFrom [first] terminators item
  else pure (smallArrayFromList [])

itemsUntil :: [B.ByteString] -> Parser a -> Parser (SmallArray a)
itemsUntil = itemsFrom []

itemsFrom :: [a] -> [B.ByteString] -> Parser a -> Parser (SmallArray a)
itemsFrom initial terminators item = go initial
  where
    go reversed = do
      next <- spelling
      if next `elem` terminators then pure (smallArrayFromList (reverse reversed))
        else item >>= \value -> go (value:reversed)
