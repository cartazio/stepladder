{-# LANGUAGE OverloadedStrings #-}
-- | The declared layout of an EXPRESS entity. This parser stops before
-- DERIVE/INVERSE/UNIQUE/WHERE or END_ENTITY; it does not validate those sections
-- or flatten inheritance. Its returned cursor makes that boundary explicit.
module Stepladder.Express.Entity
  ( EntityLayout(..), Instantiation(..), SubtypeConstraint(..)
  , Attribute(..), AttributeName(..), parseEntityLayoutAt
  ) where

import Data.Primitive.SmallArray (SmallArray, smallArrayFromList)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Type
import Stepladder.Internal.Express.Parser

data Instantiation = Concrete | Abstract deriving (Eq, Show)
data SubtypeConstraint
  = SubtypeName !TypeName
  | OneOf !(SmallArray SubtypeConstraint)
  | AllOf !SubtypeConstraint !SubtypeConstraint
  | AndOr !SubtypeConstraint !SubtypeConstraint
  deriving (Eq, Show)

data AttributeName
  = DeclaredAttribute !TypeName
  | RedeclaredAttribute !TypeName !TypeName !(Maybe TypeName)
  deriving (Eq, Show)

data Attribute = Attribute
  { attributeName :: !AttributeName
  , attributePresence :: !Presence
  , attributeType :: !TypeExpr
  } deriving (Eq, Show)

data EntityLayout = EntityLayout
  { entityTypeName :: !TypeName
  , entityInstantiation :: !Instantiation
  , entitySubtypeConstraint :: !(Maybe SubtypeConstraint)
  , entitySupertypes :: !(SmallArray TypeName)
  , entityExplicitAttributes :: !(SmallArray Attribute)
  } deriving (Eq, Show)

parseEntityLayoutAt :: L.Tokens -> Int -> Either ParseError (EntityLayout, Int)
parseEntityLayoutAt = runParserAt entityLayout

entityLayout :: Parser EntityLayout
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
  pure (EntityLayout label (if abstract then Abstract else Concrete) constraint parents attributes)

explicitAttributes :: [Attribute] -> Parser (SmallArray Attribute)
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

attributeNames :: Parser [AttributeName]
attributeNames = attributeNameParser >>= more . (:[])
  where
    more reversed = do
      comma <- accept ","
      if comma then attributeNameParser >>= \label -> more (label:reversed)
        else pure (reverse reversed)

attributeNameParser :: Parser AttributeName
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

subtypeExpression :: Int -> Parser SubtypeConstraint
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
