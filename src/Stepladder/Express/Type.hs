{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE DeriveTraversable #-}
-- | Structural EXPRESS type expressions. This is not a whole-schema parser:
-- inheritance, declarations, WHERE rules and name resolution are separate.
-- Bounds retain expression structure; function calls are not guessed constants.
module Stepladder.Express.Type
  ( TypeExpr(..), TypeName(..), Bounds(..), BoundExpr(..), Arithmetic(..)
  , Presence(..), Uniqueness(..), Width(..), Fixedness(..)
  , ParseError(..), parseTypeAt
  ) where

import qualified Data.ByteString.Char8 as B
import Data.Primitive.SmallArray (SmallArray)
import qualified Data.Set as Set
import qualified Stepladder.Express.Lexer as L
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
  deriving (Eq, Show, Functor, Foldable, Traversable)

data Presence = Required | Optional deriving (Eq, Show)
data Uniqueness = Repeated | Unique deriving (Eq, Show)
data Fixedness = VariableWidth | FixedWidth deriving (Eq, Show)
data Width = Width !BoundExpr !Fixedness deriving (Eq, Show)
data Bounds = Bounds !BoundExpr !BoundExpr deriving (Eq, Show)
data Arithmetic = Add | Subtract | Multiply | Divide | IntegerDivide | Modulo | Power
  deriving (Eq, Show)
data BoundExpr
  = BoundInteger !Integer | IndeterminateBound | BoundName !TypeName
  | BoundCall !TypeName !(SmallArray BoundExpr)
  | BoundNegate !BoundExpr
  | BoundArithmetic !Arithmetic !BoundExpr !BoundExpr
  deriving (Eq, Show)

-- | Parse a type expression at a token index, returning the first unconsumed
-- index. The containing grammar must check its delimiter. Numeric bounds
-- currently support integers, names, calls and arithmetic; unsupported syntax
-- fails rather than being retained as an unparsed text field.
parseTypeAt :: L.Tokens -> Int -> Either ParseError (TypeExpr TypeName, Int)
parseTypeAt = runParserAt typeExpr

typeExpr :: Parser (TypeExpr TypeName)
typeExpr = do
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
      range <- bounds
      expect "OF"
      optional <- accept "OPTIONAL"
      unique <- accept "UNIQUE"
      ArrayType range (if optional then Optional else Required)
        (if unique then Unique else Repeated) <$> typeExpr
    "LIST" -> do
      advance
      range <- optionalBounds
      expect "OF"
      unique <- accept "UNIQUE"
      ListType range (if unique then Unique else Repeated) <$> typeExpr
    "SET" -> advance >> (SetType <$> optionalBounds <* expect "OF") <*> typeExpr
    "BAG" -> advance >> (BagType <$> optionalBounds <* expect "OF") <*> typeExpr
    "ENUMERATION" -> advance >> expect "OF" >> EnumerationType <$> names
    "SELECT" -> advance >> SelectType <$> names
    _ -> NamedType <$> name
  where
    names = expect "(" >> delimited False name
    precision = do
      present <- accept "("
      if present then Just <$> (expression 0 <* expect ")") else pure Nothing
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
    bounds = expect "[" >> (Bounds <$> expression 0 <* expect ":") <*> (expression 0 <* expect "]")

expression :: Int -> Parser BoundExpr
expression minimumPrecedence = atom >>= more
  where
    more left = do
      next <- spelling
      case operator next of
        Just (operation, precedence, rightAssociative) | precedence >= minimumPrecedence -> do
          advance
          right <- expression (if rightAssociative then precedence else precedence+1)
          more (BoundArithmetic operation left right)
        _ -> pure left

atom :: Parser BoundExpr
atom = do
  next <- peek
  case next of
    Just (L.IntegerLiteral,_,text) -> case B.readInteger text of
      Just (value,rest) | B.null rest -> advance >> pure (BoundInteger value)
      _ -> bad "integer bound"
    Just (L.Symbol,_,"?") -> advance >> pure IndeterminateBound
    Just (L.Symbol,_,"+") -> advance >> atom
    Just (L.Symbol,_,"-") -> advance >> BoundNegate <$> atom
    Just (L.Symbol,_,"(") -> advance >> expression 0 <* expect ")"
    Just (L.Name,_,text) | Set.member (upper text) boundBuiltins ->
      advance >> callOrName (TypeName (upper text))
    Just (L.Name,_,_) -> name >>= callOrName
    _ -> bad "numeric bound expression"
  where
    callOrName label = do
      call <- accept "("
      if call then BoundCall label <$> delimited True (expression 0) else pure (BoundName label)

operator :: B.ByteString -> Maybe (Arithmetic, Int, Bool)
operator text = case text of
  "+" -> Just (Add, 1, False)
  "-" -> Just (Subtract, 1, False)
  "*" -> Just (Multiply, 2, False)
  "/" -> Just (Divide, 2, False)
  "DIV" -> Just (IntegerDivide, 2, False)
  "MOD" -> Just (Modulo, 2, False)
  "**" -> Just (Power, 3, True)
  _ -> Nothing

boundBuiltins :: Set.Set B.ByteString
boundBuiltins = Set.fromList (B.words "ABS BLENGTH HIBOUND HIINDEX LENGTH LOBOUND LOINDEX SIZEOF")

