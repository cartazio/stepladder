{-# LANGUAGE OverloadedStrings #-}
-- | Structural EXPRESS type expressions. This is not a whole-schema parser:
-- inheritance, declarations, WHERE rules and name resolution are separate.
-- Bounds retain expression structure; function calls are not guessed constants.
module Stepladder.Express.Type
  ( TypeExpr(..), TypeName(..), Bounds(..), BoundExpr(..), Arithmetic(..)
  , Presence(..), Uniqueness(..), Width(..), Fixedness(..)
  , TypeError(..), parseTypeAt
  ) where

import Control.Monad (unless)
import Control.Monad.Trans.Class (lift)
import Control.Monad.Trans.Reader (ReaderT, ask, runReaderT)
import Control.Monad.Trans.State.Strict (StateT, get, modify', runStateT)
import qualified Data.ByteString.Char8 as B
import Data.Primitive.SmallArray (SmallArray, smallArrayFromList)
import qualified Data.Set as Set
import qualified Stepladder.Express.Lexer as L

-- | ASCII case-folded identifier. Not yet resolved to a schema binding.
newtype TypeName = TypeName B.ByteString deriving (Eq, Ord, Show)

data TypeExpr
  = NamedType !TypeName
  | BooleanType | LogicalType | IntegerType | NumberType
  | RealType !(Maybe BoundExpr)
  | StringType !(Maybe Width) | BinaryType !(Maybe Width)
  | ArrayType !Bounds !Presence !Uniqueness !TypeExpr
  | ListType !(Maybe Bounds) !Uniqueness !TypeExpr
  | SetType !(Maybe Bounds) !TypeExpr
  | BagType !(Maybe Bounds) !TypeExpr
  | EnumerationType !(SmallArray TypeName)
  | SelectType !(SmallArray TypeName)
  deriving (Eq, Show)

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

-- | Token index, physical byte offset, expected construct.
data TypeError = TypeError !Int !Int !String deriving (Eq, Show)
type Parser = ReaderT L.Tokens (StateT Int (Either TypeError))

-- | Parse a type expression at a token index, returning the first unconsumed
-- index. The containing grammar must check its delimiter. Numeric bounds
-- currently support integers, names, calls and arithmetic; unsupported syntax
-- fails rather than being retained as an unparsed text field.
parseTypeAt :: L.Tokens -> Int -> Either TypeError (TypeExpr, Int)
parseTypeAt tokens start
  | start < 0 || start > L.tokenCount tokens = Left (TypeError start 0 "valid token index")
  | otherwise = runStateT (runReaderT typeExpr tokens) start

peek :: Parser (Maybe (L.TokenKind, Int, B.ByteString))
peek = do
  tokens <- ask
  index <- lift get
  pure (L.tokenAt tokens index)

spelling :: Parser B.ByteString
spelling = maybe B.empty (upper . third) <$> peek
  where third (_,_,text) = text

upper :: B.ByteString -> B.ByteString
upper = B.map (\c -> if c >= 'a' && c <= 'z' then toEnum (fromEnum c - 32) else c)

advance :: Parser ()
advance = lift (modify' (+1))

bad :: String -> Parser a
bad expected = do
  tokens <- ask
  index <- lift get
  let offset = case L.tokenAt tokens index of
        Just (_,position,_) -> position
        Nothing -> L.sourceLength tokens
  lift (lift (Left (TypeError index offset expected)))

accept :: B.ByteString -> Parser Bool
accept text = do
  next <- spelling
  if next == text then advance >> pure True else pure False

expect :: B.ByteString -> Parser ()
expect text = accept text >>= \found -> unless found (bad (B.unpack text))

name :: Parser TypeName
name = do
  next <- peek
  case next of
    Just (L.Name,_,text) | not (Set.member (upper text) reserved) ->
      advance >> pure (TypeName (upper text))
    _ -> bad "identifier"

typeExpr :: Parser TypeExpr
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

-- Comma-separated material is frozen as a small array, preserving schema order.
delimited :: Bool -> Parser a -> Parser (SmallArray a)
delimited allowEmpty item = do
  next <- spelling
  if allowEmpty && next == ")" then advance >> pure (smallArrayFromList [])
    else item >>= \first -> more [first]
  where
    more reversed = do
      comma <- accept ","
      if comma then item >>= \value -> more (value:reversed)
        else expect ")" >> pure (smallArrayFromList (reverse reversed))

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

reserved :: Set.Set B.ByteString
reserved = Set.fromList (B.words
  "ABSTRACT AGGREGATE ALIAS AND ANDOR ARRAY AS BAG BEGIN BINARY BOOLEAN BY CASE CONSTANT DERIVE DIV ELSE END END_ALIAS END_CASE END_CONSTANT END_ENTITY END_FUNCTION END_IF END_LOCAL END_PROCEDURE END_REPEAT END_RULE END_SCHEMA END_SUBTYPE_CONSTRAINT END_TYPE ENTITY ENUMERATION ESCAPE EXTENSIBLE FALSE FIXED FOR FROM FUNCTION GENERIC GENERIC_ENTITY IF IN INTEGER INVERSE LIKE LIST LOCAL LOGICAL MOD NOT NUMBER OF ONEOF OPTIONAL OR OTHERWISE PROCEDURE QUERY REAL REFERENCE RENAMED REPEAT RETURN RULE SCHEMA SELECT SELF SET SKIP STRING SUBTYPE SUBTYPE_CONSTRAINT SUPERTYPE THEN TO TOTAL_OVER TRUE TYPE UNIQUE UNKNOWN UNTIL USE VAR WHERE WHILE WITH XOR BASED_ON")
