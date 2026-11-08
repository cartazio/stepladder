{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE DeriveTraversable #-}
-- | Structural EXPRESS type expressions. This is not a whole-schema parser:
-- inheritance, declarations, WHERE rules and name resolution are separate.
-- Bounds retain expression structure; function calls are not guessed constants.
module Stepladder.Express.Type
  ( TypeExpr(..), TypeName(..), Bounds(..), BoundExpr(..)
  , Presence(..), Uniqueness(..), Width(..), Fixedness(..)
  , ParseError(..), parseTypeAt, parseParameterTypeAt
  ) where

import Data.Primitive.SmallArray (SmallArray)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Expression (Expression, sameExpression, parseSimpleExpressionAt)
import Stepladder.Express.Syntax
import Stepladder.Internal.Express.Parser

data TypeExpr reference
  = NamedType !reference
  | BooleanType | LogicalType | IntegerType | NumberType
  | RealType !(Maybe BoundExpr)
  | StringType !(Maybe Width) | BinaryType !(Maybe Width)
  | ArrayType !Bounds !Presence !Uniqueness !(TypeExpr reference)
  | ListType !(Maybe Bounds) !Uniqueness !(TypeExpr reference)
  | SetType !(Maybe Bounds) !(TypeExpr reference)
  | BagType !(Maybe Bounds) !(TypeExpr reference)
  | EnumerationType !(SmallArray TypeName)
  | SelectType !(SmallArray reference)
  | GenericType !(Maybe TypeName)
  | GenericEntityType !(Maybe TypeName)
  | AggregateType !(Maybe TypeName) !(TypeExpr reference)
  | GeneralArrayType !Presence !Uniqueness !(TypeExpr reference)
  deriving (Eq, Show, Functor, Foldable, Traversable)

data Presence = Required | Optional deriving (Eq, Show)
data Uniqueness = Repeated | Unique deriving (Eq, Show)
data Fixedness = VariableWidth | FixedWidth deriving (Eq, Show)
data Width = Width !BoundExpr !Fixedness deriving (Eq, Show)
data Bounds = Bounds !BoundExpr !BoundExpr deriving (Eq, Show)
-- A numeric-expression context, not proof of numeric typing. Keep the shared
-- expression and its diagnostic spans. Layout equality compares syntax without
-- source positions; it does not assert equal values of different expressions.
newtype BoundExpr = BoundExpr { boundExpression :: Expression } deriving Show

instance Eq BoundExpr where
  BoundExpr left == BoundExpr right = sameExpression left right

-- | Parse a type expression at a token index, returning the first unconsumed
-- index. The containing grammar checks its delimiter. Bounds, precision and
-- width use the shared expression grammar; numeric typing belongs to elaboration.
parseTypeAt :: L.Tokens -> Int -> Either ParseError (TypeExpr TypeName, Int)
parseTypeAt = runParserAt (typeExpr False)

-- Generalized types describe algorithm parameters and locals. A shared type
-- label (GENERIC : T) is retained for the binder, never guessed from its spelling.
parseParameterTypeAt :: L.Tokens -> Int -> Either ParseError (TypeExpr TypeName, Int)
parseParameterTypeAt = runParserAt (typeExpr True)

typeExpr :: Bool -> Parser (TypeExpr TypeName)
typeExpr generalized = do
  next <- spelling
  case next of
    "BOOLEAN" -> advance >> pure BooleanType
    "LOGICAL" -> advance >> pure LogicalType
    "INTEGER" -> advance >> pure IntegerType
    "NUMBER" -> advance >> pure NumberType
    "REAL" -> advance >> RealType <$> precision
    "STRING" -> advance >> StringType <$> width
    "BINARY" -> advance >> BinaryType <$> width
    "ARRAY" -> do
      advance
      range <- if generalized then optionalBounds else Just <$> bounds
      expect "OF"
      optional <- accept "OPTIONAL"
      unique <- accept "UNIQUE"
      let presence = if optional then Optional else Required
          uniqueness = if unique then Unique else Repeated
      element <- typeExpr generalized
      pure (case range of
        Just indices -> ArrayType indices presence uniqueness element
        Nothing -> GeneralArrayType presence uniqueness element)
    "LIST" -> do
      advance
      range <- optionalBounds
      expect "OF"
      unique <- accept "UNIQUE"
      ListType range (if unique then Unique else Repeated) <$> typeExpr generalized
    "SET" -> advance >> (SetType <$> optionalBounds <* expect "OF") <*> typeExpr generalized
    "BAG" -> advance >> (BagType <$> optionalBounds <* expect "OF") <*> typeExpr generalized
    "ENUMERATION" | not generalized -> advance >> expect "OF" >> EnumerationType <$> names
    "SELECT" | not generalized -> advance >> SelectType <$> names
    "GENERIC" | generalized -> advance >> GenericType <$> typeLabel
    "GENERIC_ENTITY" | generalized -> advance >> GenericEntityType <$> typeLabel
    "AGGREGATE" | generalized -> do
      advance
      label <- typeLabel
      expect "OF"
      AggregateType label <$> typeExpr True
    _ -> NamedType <$> name
  where
    typeLabel = do
      present <- accept ":"
      if present then Just <$> name else pure Nothing
    names = expect "(" >> delimited False name
    precision = do
      present <- accept "("
      if present then Just <$> (bound <* expect ")") else pure Nothing
    width = do
      size <- precision
      case size of
        Nothing -> pure Nothing
        Just sizeExpr -> do
          fixed <- accept "FIXED"
          pure (Just (Width sizeExpr (if fixed then FixedWidth else VariableWidth)))
    optionalBounds = do
      next <- spelling
      if next == "[" then Just <$> bounds else pure Nothing
    bounds = expect "[" >> (Bounds <$> bound <* expect ":") <*> (bound <* expect "]")
    bound = BoundExpr <$> subparse parseSimpleExpressionAt

