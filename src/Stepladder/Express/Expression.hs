{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE DeriveTraversable #-}
-- Author: Carter Schonwald
-- Unresolved EXPRESS expression syntax. Names and calls are intentionally not
-- classified as attributes, enum members, populations, or entity constructors:
-- that requires the declaration scope. Literal spellings belong to this source
-- tree, not to the retained CAD model. Evaluation and type checking are separate.
module Stepladder.Express.Expression
  ( Expression(..), SourceSpan(..), ExpressionNode, ExpressionLayer(..), LiteralKind(..)
  , UnaryOperator(..), BinaryOperator(..), IntervalOperator(..), Constant(..)
  , AggregateElement, AggregateLayer(..), Qualifier, QualifierLayer(..), parseExpressionAt, parseSimpleExpressionAt
  , sameExpression
  ) where

import qualified Data.ByteString as B
import Data.Primitive.SmallArray (SmallArray, smallArrayFromList, sizeofSmallArray, indexSmallArray)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Syntax
import Stepladder.Internal.Express.Parser

-- Half-open physical byte interval in the lexer's source buffer.
data SourceSpan = SourceSpan !Int !Int deriving (Eq, Show)
data Expression = Expression
  { expressionSpan :: !SourceSpan
  , expressionNode :: !ExpressionNode
  } deriving (Eq, Show)

type ExpressionNode = ExpressionLayer TypeName Expression

-- One layer shared by source trees, evaluation and quoted neutral expressions.
-- Source positions belong to Expression, not to semantic equality keys.
data ExpressionLayer name child
  = Literal !LiteralKind !B.ByteString
  | Constant !Constant
  | Reference !name
  | Call !name !(SmallArray child)
  | Unary !UnaryOperator !child
  | Binary !BinaryOperator !child !child
  | Qualified !child !(QualifierLayer name child)
  | Parenthesized !child
  | Aggregate !(SmallArray (AggregateLayer child))
  | Query !name !child !child
  | Interval !child !IntervalOperator !child !IntervalOperator !child
  deriving (Eq, Ord, Show, Functor, Foldable, Traversable)

data LiteralKind = IntegerLiteral | RealLiteral | StringLiteral
  | EncodedStringLiteral | BinaryLiteral deriving (Eq, Ord, Show)
data Constant = Self | Indeterminate | FalseValue | TrueValue | UnknownValue
  | Pi | Euler deriving (Eq, Ord, Show)
data UnaryOperator = Positive | Negative | Not deriving (Eq, Ord, Show)
data BinaryOperator = Add | Subtract | Or | Xor
  | Multiply | Divide | IntegerDivide | Modulo | And | Compose | Power
  | Equal | NotEqual | InstanceEqual | InstanceNotEqual
  | Less | LessEqual | Greater | GreaterEqual | In | Like deriving (Eq, Ord, Show)
data IntervalOperator = OpenBound | ClosedBound deriving (Eq, Ord, Show)
type AggregateElement = AggregateLayer Expression
data AggregateLayer child = AggregateElement !child !(Maybe child)
  deriving (Eq, Ord, Show, Functor, Foldable, Traversable)
type Qualifier = QualifierLayer TypeName Expression
data QualifierLayer name child = Attribute !name | Group !name
  | Index !child | Slice !child !child deriving (Eq, Ord, Show, Functor, Foldable, Traversable)

-- Structural syntax equality, ignoring only source locations. This is not
-- evaluated equality: parentheses and literal spellings remain significant.
-- Ordinary Eq on Expression still compares locations, useful for parser tests.
sameExpression :: Expression -> Expression -> Bool
sameExpression (Expression _ left) (Expression _ right) = case (left,right) of
  (Literal k x, Literal l y) -> k == l && x == y
  (Constant x, Constant y) -> x == y
  (Reference x, Reference y) -> x == y
  (Call f xs, Call g ys) -> f == g && arraySame sameExpression xs ys
  (Unary f x, Unary g y) -> f == g && sameExpression x y
  (Binary f x y, Binary g u v) -> f == g && sameExpression x u && sameExpression y v
  (Qualified x q, Qualified y r) -> sameExpression x y && qualifierSame q r
  (Parenthesized x, Parenthesized y) -> sameExpression x y
  (Aggregate xs, Aggregate ys) -> arraySame elementSame xs ys
  (Query n x p, Query m y q) -> n == m && sameExpression x y && sameExpression p q
  (Interval x a y b z, Interval u c v d w) ->
    a == c && b == d && sameExpression x u && sameExpression y v && sameExpression z w
  _ -> False
  where
    qualifierSame (Attribute x) (Attribute y) = x == y
    qualifierSame (Group x) (Group y) = x == y
    qualifierSame (Index x) (Index y) = sameExpression x y
    qualifierSame (Slice x y) (Slice u v) = sameExpression x u && sameExpression y v
    qualifierSame _ _ = False
    elementSame (AggregateElement x n) (AggregateElement y m) =
      sameExpression x y && optionalSame n m
    optionalSame Nothing Nothing = True
    optionalSame (Just x) (Just y) = sameExpression x y
    optionalSame _ _ = False

arraySame :: (a -> a -> Bool) -> SmallArray a -> SmallArray a -> Bool
arraySame equal left right = sizeofSmallArray left == sizeofSmallArray right && go 0
  where
    go i = i == sizeofSmallArray left ||
      (equal (indexSmallArray left i) (indexSmallArray right i) && go (i+1))

-- The caller checks the enclosing delimiter. A syntactic tree is not evidence
-- of name resolution, operand compatibility, or schema validity.
parseExpressionAt :: L.Tokens -> Int -> Either ParseError (Expression, Int)
parseExpressionAt = runParserAt expression

-- Numeric-expression contexts use this grammar level. Numeric operand types
-- are checked during elaboration; parentheses may still contain an expression.
parseSimpleExpressionAt :: L.Tokens -> Int -> Either ParseError (Expression, Int)
parseSimpleExpressionAt = runParserAt simpleExpression

located :: Parser ExpressionNode -> Parser Expression
located parser = do
  start <- sourceStart
  node <- parser
  end <- sourceEnd
  pure (Expression (SourceSpan start end) node)

combine :: BinaryOperator -> Expression -> Expression -> Expression
combine operator left right = Expression (SourceSpan start end) (Binary operator left right)
  where
    SourceSpan start _ = expressionSpan left
    SourceSpan _ end = expressionSpan right

-- EXPRESS's expression grammar has one optional relation, additive and
-- multiplicative chains, and one optional exponentiation. Do not silently
-- choose associativity for a ** b ** c or accept chained relations.
expression :: Parser Expression
expression = do
  left <- simpleExpression
  next <- spelling
  case relation next of
    Nothing -> pure left
    Just operator -> advance >> combine operator left <$> simpleExpression

simpleExpression :: Parser Expression
simpleExpression = chain additive term

term :: Parser Expression
term = chain multiplicative factor

chain :: (B.ByteString -> Maybe BinaryOperator) -> Parser Expression -> Parser Expression
chain classify operand = operand >>= more
  where
    more left = do
      next <- spelling
      case classify next of
        Nothing -> pure left
        Just operator -> advance >> operand >>= more . combine operator left

factor :: Parser Expression
factor = do
  left <- simpleFactor
  power <- accept "**"
  if power then combine Power left <$> simpleFactor else pure left

simpleFactor :: Parser Expression
simpleFactor = do
  next <- spelling
  case next of
    "[" -> located (Aggregate <$> aggregate)
    "{" -> located interval
    "QUERY" -> located query
    "+" -> located (advance >> Unary Positive <$> primary)
    "-" -> located (advance >> Unary Negative <$> primary)
    "NOT" -> located (advance >> Unary Not <$> primary)
    _ -> primary

primary :: Parser Expression
primary = do
  next <- peek
  case next of
    Just (L.IntegerLiteral,_,text) -> literal IntegerLiteral text
    Just (L.RealLiteral,_,text) -> literal RealLiteral text
    Just (L.StringLiteral,_,text) -> literal StringLiteral text
    Just (L.EncodedStringLiteral,_,text) -> literal EncodedStringLiteral text
    Just (L.BinaryLiteral,_,text) -> literal BinaryLiteral text
    _ -> do
      text <- spelling
      case text of
        "(" -> located (advance >> Parenthesized <$> expression <* expect ")")
        "TRUE" -> constant TrueValue
        "FALSE" -> constant FalseValue
        "UNKNOWN" -> constant UnknownValue
        "SELF" -> constant Self >>= qualifiers
        "?" -> constant Indeterminate >>= qualifiers
        "PI" -> constant Pi >>= qualifiers
        "CONST_E" -> constant Euler >>= qualifiers
        _ | isBuiltinFunction text -> located
              (advance >> expect "(" >> Call (TypeName text) <$> delimited True expression) >>= qualifiers
        _ -> located named >>= qualifiers
  where
    literal kind text = located (advance >> pure (Literal kind text))
    constant value = located (advance >> pure (Constant value))
    named = do
      label <- name
      call <- accept "("
      if call then Call label <$> delimited True expression else pure (Reference label)

qualifiers :: Expression -> Parser Expression
qualifiers base = do
  next <- spelling
  case next of
    "." -> advance >> name >>= attach . Attribute
    "\\" -> advance >> name >>= attach . Group
    "[" -> do
      advance
      lower <- simpleExpression
      range <- accept ":"
      qualifier <- if range then Slice lower <$> simpleExpression else pure (Index lower)
      expect "]"
      attach qualifier
    _ -> pure base
  where
    attach qualifier = do
      end <- sourceEnd
      let SourceSpan start _ = expressionSpan base
      qualifiers (Expression (SourceSpan start end) (Qualified base qualifier))

aggregate :: Parser (SmallArray AggregateElement)
aggregate = do
  expect "["
  empty <- accept "]"
  if empty then pure (smallArrayFromList []) else element >>= more . (:[])
  where
    element = do
      value <- expression
      repeated <- accept ":"
      count <- if repeated then Just <$> simpleExpression else pure Nothing
      pure (AggregateElement value count)
    more reversed = do
      comma <- accept ","
      if comma then element >>= \value -> more (value:reversed)
        else expect "]" >> pure (smallArrayFromList (reverse reversed))

query :: Parser ExpressionNode
query = do
  expect "QUERY"
  expect "("
  binder <- name
  expect "<*"
  source <- simpleExpression
  expect "|"
  predicate <- expression
  expect ")"
  pure (Query binder source predicate)

interval :: Parser ExpressionNode
interval = do
  expect "{"
  lower <- simpleExpression
  lowerOp <- bound
  item <- simpleExpression
  upperOp <- bound
  upperLimit <- simpleExpression
  expect "}"
  pure (Interval lower lowerOp item upperOp upperLimit)
  where
    bound = do
      next <- spelling
      case next of
        "<" -> advance >> pure OpenBound
        "<=" -> advance >> pure ClosedBound
        _ -> bad "interval comparison (< or <=)"

additive, multiplicative, relation :: B.ByteString -> Maybe BinaryOperator
additive token = case token of
  "+" -> Just Add
  "-" -> Just Subtract
  "OR" -> Just Or
  "XOR" -> Just Xor
  _ -> Nothing
multiplicative token = case token of
  "*" -> Just Multiply
  "/" -> Just Divide
  "DIV" -> Just IntegerDivide
  "MOD" -> Just Modulo
  "AND" -> Just And
  "||" -> Just Compose
  _ -> Nothing
relation token = case token of
  "=" -> Just Equal
  "<>" -> Just NotEqual
  ":=:" -> Just InstanceEqual
  ":<>:" -> Just InstanceNotEqual
  "<" -> Just Less
  "<=" -> Just LessEqual
  ">" -> Just Greater
  ">=" -> Just GreaterEqual
  "IN" -> Just In
  "LIKE" -> Just Like
  _ -> Nothing
