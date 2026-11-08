{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Algorithm scopes retain declarations supplied by the enclosing language.
-- Parameterizing that recursion keeps the routine grammar independent of the
-- entity/type declaration grammar. These are source scopes, not bindings.
module Stepladder.Express.Routine
  ( Routine(..), RoutineKind(..), Parameter(..), ParameterMode(..), Algorithm(..)
  , Local(..), ConstantDeclaration(..), parseRoutineWith
  , Rule(..), DomainRule(..), parseRuleWith, parseWhereAt, parseConstantsAt
  ) where

import Control.Monad (unless)
import qualified Data.ByteString as B
import Data.Primitive.SmallArray (SmallArray, smallArrayFromList, sizeofSmallArray)
import Stepladder.Express.Expression (Expression, SourceSpan(..), parseExpressionAt)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Statement (Statement, parseStatementsUntil)
import Stepladder.Express.Type
import Stepladder.Internal.Express.Parser

data Routine declaration = Routine
  { routineSpan :: !SourceSpan
  , routineName :: !TypeName
  , routineKind :: !RoutineKind
  , routineParameters :: !(SmallArray Parameter)
  , routineAlgorithm :: !(Algorithm declaration)
  } deriving (Eq, Show)

-- One lexical scope. Global rule predicates are evaluated in this same scope
-- after its statements, so locals must remain available to those predicates.
data Algorithm declaration = Algorithm
  { algorithmNested :: !(SmallArray declaration)
  , algorithmConstants :: !(SmallArray ConstantDeclaration)
  , algorithmLocals :: !(SmallArray Local)
  , algorithmStatements :: !(SmallArray Statement)
  } deriving (Eq, Show)

data Rule declaration = Rule
  { ruleSpan :: !SourceSpan
  , ruleName :: !TypeName
  , rulePopulations :: !(SmallArray TypeName)
  , ruleAlgorithm :: !(Algorithm declaration)
  , rulePredicates :: !(SmallArray DomainRule)
  } deriving (Eq, Show)

data DomainRule = DomainRule
  { domainRuleSpan :: !SourceSpan
  , domainRuleLabel :: !(Maybe TypeName)
  , domainRuleExpression :: !Expression
  } deriving (Eq, Show)

data RoutineKind = Function !(TypeExpr TypeName) | Procedure deriving (Eq, Show)
data ParameterMode = ByValue | ByVariable deriving (Eq, Show)
data Parameter = Parameter
  { parameterMode :: !ParameterMode
  , parameterNames :: !(SmallArray TypeName)
  , parameterType :: !(TypeExpr TypeName)
  } deriving (Eq, Show)
data Local = Local !(SmallArray TypeName) !(TypeExpr TypeName) !(Maybe Expression)
  deriving (Eq, Show)
data ConstantDeclaration = ConstantDeclaration !TypeName !(TypeExpr TypeName) !Expression
  deriving (Eq, Show)

parseRoutineWith :: (L.Tokens -> Int -> Either ParseError (declaration, Int))
                 -> L.Tokens -> Int -> Either ParseError (Routine declaration, Int)
parseRoutineWith nested = runParserAt (routine (subparse nested))

parseConstantsAt :: L.Tokens -> Int -> Either ParseError (SmallArray ConstantDeclaration, Int)
parseConstantsAt = runParserAt (section "CONSTANT" "END_CONSTANT" constant)

routine :: Parser declaration -> Parser (Routine declaration)
routine nested = do
  start <- sourceStart
  function <- accept "FUNCTION"
  unless function (expect "PROCEDURE")
  label <- name
  arguments <- parameters (not function)
  kind <- if function then expect ":" >> Function <$> subparse parseParameterTypeAt
          else pure Procedure
  expect ";"
  let terminator = if function then "END_FUNCTION" else "END_PROCEDURE"
  body <- algorithm nested terminator
  unless (not function || sizeofSmallArray (algorithmStatements body) > 0) (bad "function statement")
  expect terminator
  expect ";"
  end <- sourceEnd
  pure (Routine (SourceSpan start end) label kind arguments body)

algorithm :: Parser declaration -> B.ByteString -> Parser (Algorithm declaration)
algorithm nested terminator = Algorithm <$> nestedDeclarations nested []
  <*> section "CONSTANT" "END_CONSTANT" constant
  <*> section "LOCAL" "END_LOCAL" local
  <*> subparse (parseStatementsUntil terminator)

parseRuleWith :: (L.Tokens -> Int -> Either ParseError (declaration, Int))
              -> L.Tokens -> Int -> Either ParseError (Rule declaration, Int)
parseRuleWith nested = runParserAt $ do
  start <- sourceStart
  expect "RULE"
  label <- name
  expect "FOR"
  expect "("
  populations <- delimited False name
  expect ";"
  body <- algorithm (subparse nested) "WHERE"
  predicates <- whereRules "END_RULE"
  expect "END_RULE"
  expect ";"
  end <- sourceEnd
  pure (Rule (SourceSpan start end) label populations body predicates)

-- Shared by entity/type WHERE sections and global rules. The enclosing
-- declaration supplies its terminator; a WHERE section cannot be empty.
parseWhereAt :: B.ByteString -> L.Tokens -> Int -> Either ParseError (SmallArray DomainRule, Int)
parseWhereAt terminator = runParserAt (whereRules terminator)

whereRules :: B.ByteString -> Parser (SmallArray DomainRule)
whereRules terminator = expect "WHERE" >> predicate >>= more . (:[])
  where
    predicate = do
      start <- sourceStart
      second <- peekAhead 1
      label <- case second of
        Just (L.Symbol,_,":") -> Just <$> (name <* expect ":")
        _ -> pure Nothing
      value <- subparse parseExpressionAt
      expect ";"
      end <- sourceEnd
      pure (DomainRule (SourceSpan start end) label value)
    more reversed = do
      next <- spelling
      if next == terminator then pure (smallArrayFromList (reverse reversed))
        else predicate >>= \value -> more (value:reversed)

parameters :: Bool -> Parser (SmallArray Parameter)
parameters allowVariable = do
  present <- accept "("
  if present then parameter >>= more . (:[]) else pure (smallArrayFromList [])
  where
    parameter = do
      variable <- if allowVariable then accept "VAR" else pure False
      names <- declarationNames
      expect ":"
      valueType <- subparse parseParameterTypeAt
      pure (Parameter (if variable then ByVariable else ByValue) names valueType)
    more reversed = do
      separator <- accept ";"
      if separator then parameter >>= \value -> more (value:reversed)
        else expect ")" >> pure (smallArrayFromList (reverse reversed))

nestedDeclarations :: Parser declaration -> [declaration] -> Parser (SmallArray declaration)
nestedDeclarations item reversed = do
  next <- spelling
  if next `elem` ["FUNCTION","PROCEDURE","TYPE","ENTITY","SUBTYPE_CONSTRAINT"]
    then item >>= \value -> nestedDeclarations item (value:reversed)
    else pure (smallArrayFromList (reverse reversed))

-- Sections, when present, contain at least one declaration.
section :: B.ByteString -> B.ByteString -> Parser a -> Parser (SmallArray a)
section begin end item = do
  present <- accept begin
  if present then item >>= more . (:[]) else pure (smallArrayFromList [])
  where
    more reversed = do
      finished <- accept end
      if finished then expect ";" >> pure (smallArrayFromList (reverse reversed))
        else item >>= \value -> more (value:reversed)

constant :: Parser ConstantDeclaration
constant = do
  label <- name
  expect ":"
  valueType <- subparse parseTypeAt
  expect ":="
  value <- subparse parseExpressionAt
  expect ";"
  pure (ConstantDeclaration label valueType value)

local :: Parser Local
local = do
  names <- declarationNames
  expect ":"
  valueType <- subparse parseParameterTypeAt
  initialized <- accept ":="
  value <- if initialized then Just <$> subparse parseExpressionAt else pure Nothing
  expect ";"
  pure (Local names valueType value)

declarationNames :: Parser (SmallArray TypeName)
declarationNames = name >>= more . (:[])
  where
    more reversed = do
      comma <- accept ","
      if comma then name >>= \label -> more (label:reversed)
        else pure (smallArrayFromList (reverse reversed))
