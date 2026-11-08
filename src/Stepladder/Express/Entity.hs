{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE DeriveTraversable #-}
-- | The declared layout of an EXPRESS entity. This parser stops before
-- DERIVE/INVERSE/UNIQUE/WHERE or END_ENTITY; it does not validate those sections
-- or flatten inheritance. Its returned cursor makes that boundary explicit.
module Stepladder.Express.Entity
  ( EntityLayout(..), Instantiation(..), SubtypeConstraint(..)
  , Attribute(..), AttributeName(..), parseEntityLayoutAt
  , DerivedHeader(..), parseDerivedHeaderAt, parseAttributeNameAt, parseSubtypeExpressionAt
  ) where

import Data.Primitive.SmallArray (SmallArray, smallArrayFromList)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Type
import Stepladder.Internal.Express.Parser

data Instantiation = Concrete | Abstract deriving (Eq, Show)
data SubtypeConstraint reference
  = SubtypeName !reference
  | OneOf !(SmallArray (SubtypeConstraint reference))
  | AllOf !(SubtypeConstraint reference) !(SubtypeConstraint reference)
  | AndOr !(SubtypeConstraint reference) !(SubtypeConstraint reference)
  deriving (Eq, Show, Functor, Foldable, Traversable)

data AttributeName reference
  = DeclaredAttribute !TypeName
  | RedeclaredAttribute !reference !TypeName !(Maybe TypeName)
  deriving (Eq, Show, Functor, Foldable, Traversable)

data Attribute reference = Attribute
  { attributeName :: !(AttributeName reference)
  , attributePresence :: !Presence
  , attributeType :: !(TypeExpr reference)
  } deriving (Eq, Show, Functor, Foldable, Traversable)

-- | The declared name and type preceding a derived expression. This separates
-- storage-layout information from evaluation of the expression itself.
data DerivedHeader reference = DerivedHeader
  { derivedName :: !(AttributeName reference)
  , derivedType :: !(TypeExpr reference)
  } deriving (Eq, Show, Functor, Foldable, Traversable)

-- | Parse one DERIVE declaration through ':=', returning the expression's
-- first token. The caller must parse the expression and terminating semicolon;
-- success here makes no claim about either. No source expression is discarded.
parseDerivedHeaderAt :: L.Tokens -> Int -> Either ParseError (DerivedHeader TypeName, Int)
parseDerivedHeaderAt = runParserAt $ do
  label <- attributeNameParser
  expect ":"
  valueType <- subparse parseTypeAt
  expect ":="
  pure (DerivedHeader label valueType)

data EntityLayout reference = EntityLayout
  { entityTypeName :: !TypeName
  , entityInstantiation :: !Instantiation
  , entitySubtypeConstraint :: !(Maybe (SubtypeConstraint reference))
  , entitySupertypes :: !(SmallArray reference)
  , entityExplicitAttributes :: !(SmallArray (Attribute reference))
  -- | Supplied by the containing schema reader after parsing DERIVE headers.
  -- 'parseEntityLayoutAt' stops before DERIVE and leaves this empty.
  , entityDerivedHeaders :: !(SmallArray (DerivedHeader reference))
  } deriving (Eq, Show, Functor, Foldable, Traversable)

parseEntityLayoutAt :: L.Tokens -> Int -> Either ParseError (EntityLayout TypeName, Int)
parseEntityLayoutAt = runParserAt entityLayout

entityLayout :: Parser (EntityLayout TypeName)
entityLayout = do
  expect "ENTITY"
  label <- name
  abstract <- accept "ABSTRACT"
  supertype <- accept "SUPERTYPE"
  constraint <- if supertype then do
    hasConstraint <- accept "OF"
    if hasConstraint then Just <$> (expect "(" >> subtypeExpression 0 <* expect ")")
      else if abstract then pure Nothing else bad "OF"
    else pure Nothing
  subtype <- accept "SUBTYPE"
  parents <- if subtype then expect "OF" >> expect "(" >> delimited False name
    else pure (smallArrayFromList [])
  expect ";"
  attributes <- explicitAttributes []
  pure (EntityLayout label (if abstract then Abstract else Concrete) constraint parents attributes (smallArrayFromList []))

explicitAttributes :: [Attribute TypeName] -> Parser (SmallArray (Attribute TypeName))
explicitAttributes reversed = do
  next <- spelling
  if next `elem` ["DERIVE","INVERSE","UNIQUE","WHERE","END_ENTITY"]
    then pure (smallArrayFromList (reverse reversed))
    else do
      names <- attributeNames
      expect ":"
      optional <- accept "OPTIONAL"
      valueType <- subparse parseTypeAt
      expect ";"
      let presence = if optional then Optional else Required
      explicitAttributes (foldl' (\acc label -> Attribute label presence valueType : acc) reversed names)

attributeNames :: Parser [AttributeName TypeName]
attributeNames = attributeNameParser >>= more . (:[])
  where
    more reversed = do
      comma <- accept ","
      if comma then attributeNameParser >>= \label -> more (label:reversed)
        else pure (reverse reversed)

attributeNameParser :: Parser (AttributeName TypeName)
attributeNameParser = do
  self <- accept "SELF"
  if self then do
    expect "\\"
    parent <- name
    expect "."
    original <- name
    renamed <- accept "RENAMED"
    replacement <- if renamed then Just <$> name else pure Nothing
    pure (RedeclaredAttribute parent original replacement)
    else DeclaredAttribute <$> name

parseAttributeNameAt :: L.Tokens -> Int -> Either ParseError (AttributeName TypeName, Int)
parseAttributeNameAt = runParserAt attributeNameParser

parseSubtypeExpressionAt :: L.Tokens -> Int -> Either ParseError (SubtypeConstraint TypeName, Int)
parseSubtypeExpressionAt = runParserAt (subtypeExpression 0)

subtypeExpression :: Int -> Parser (SubtypeConstraint TypeName)
subtypeExpression minimumPrecedence = factor >>= more
  where
    more left = do
      next <- spelling
      case next of
        "AND" | minimumPrecedence <= 2 -> advance >> subtypeExpression 3 >>= more . AllOf left
        "ANDOR" | minimumPrecedence <= 1 -> advance >> subtypeExpression 2 >>= more . AndOr left
        _ -> pure left
    factor = do
      oneof <- accept "ONEOF"
      if oneof then expect "(" >> OneOf <$> delimited False (subtypeExpression 0)
        else do
          grouped <- accept "("
          if grouped then subtypeExpression 0 <* expect ")" else SubtypeName <$> name
