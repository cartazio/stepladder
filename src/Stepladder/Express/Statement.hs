{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Executable EXPRESS syntax. Writable places are represented separately from
-- expressions; binding checks whether the root denotes a variable/parameter.
-- RETURN, SKIP and ESCAPE remain distinct control transfers for the evaluator.
module Stepladder.Express.Statement
  ( Statement(..), StatementNode(..), Place(..), RepeatControl(..)
  , Increment(..), CaseArm(..), parseStatementAt, parseStatementsUntil
  ) where

import Control.Monad (unless)
import qualified Data.ByteString as B
import Data.Primitive.SmallArray (SmallArray, smallArrayFromList)
import Stepladder.Express.Expression
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Syntax
import Stepladder.Internal.Express.Parser

data Statement = Statement
  { statementSpan :: !SourceSpan
  , statementNode :: !StatementNode
  } deriving (Eq, Show)

data StatementNode
  = Assign !Place !Expression
  | Invoke !TypeName !(SmallArray Expression)
  | Return !(Maybe Expression)
  | If !Expression !(SmallArray Statement) !(SmallArray Statement)
  | Case !Expression !(SmallArray CaseArm) !(Maybe Statement)
  | Repeat !RepeatControl !(SmallArray Statement)
  | Alias !TypeName !Place !(SmallArray Statement)
  | Compound !(SmallArray Statement)
  | Skip | Escape | Null
  deriving (Eq, Show)

data Place = Place !TypeName !(SmallArray Qualifier) deriving (Eq, Show)
data Increment = Increment !TypeName !Expression !Expression !(Maybe Expression)
  deriving (Eq, Show)
data RepeatControl = RepeatControl !(Maybe Increment) !(Maybe Expression) !(Maybe Expression)
  deriving (Eq, Show)
data CaseArm = CaseArm !(SmallArray Expression) !Statement deriving (Eq, Show)

parseStatementAt :: L.Tokens -> Int -> Either ParseError (Statement, Int)
parseStatementAt = runParserAt statement

-- Leave the terminator for the enclosing declaration parser. EOF or a different
-- terminator is an error, not an implicitly completed statement sequence.
parseStatementsUntil :: B.ByteString -> L.Tokens -> Int
                     -> Either ParseError (SmallArray Statement, Int)
parseStatementsUntil terminator = runParserAt (statements [terminator] False)

expr :: Parser Expression
expr = subparse parseExpressionAt

statement :: Parser Statement
statement = do
  start <- sourceStart
  node <- body
  end <- sourceEnd
  pure (Statement (SourceSpan start end) node)
  where
    body = do
      next <- spelling
      case next of
        ";" -> advance >> pure Null
        "SKIP" -> advance >> expect ";" >> pure Skip
        "ESCAPE" -> advance >> expect ";" >> pure Escape
        "RETURN" -> do
          advance
          hasValue <- accept "("
          value <- if hasValue then Just <$> (expr <* expect ")") else pure Nothing
          expect ";"
          pure (Return value)
        "BEGIN" -> advance >> Compound <$> statements ["END"] True <* close "END"
        "IF" -> conditional
        "CASE" -> caseStatement
        "REPEAT" -> repeatStatement
        "ALIAS" -> do
          advance
          binder <- name
          expect "FOR"
          target <- place =<< expr
          expect ";"
          nested <- statements ["END_ALIAS"] True
          close "END_ALIAS"
          pure (Alias binder target nested)
        _ | isBuiltinProcedure next -> do
          advance
          expect "("
          arguments <- delimited True expr
          expect ";"
          pure (Invoke (TypeName next) arguments)
        _ -> do
          left <- expr
          assignment <- accept ":="
          if assignment then do
            target <- place left
            right <- expr
            expect ";"
            pure (Assign target right)
          else case expressionNode left of
            Call label arguments -> expect ";" >> pure (Invoke label arguments)
            _ -> bad "assignment or procedure call"

place :: Expression -> Parser Place
place = walk []
  where
    walk suffix value = case expressionNode value of
      Reference root -> pure (Place root (smallArrayFromList suffix))
      Qualified base qualifier -> walk (qualifier:suffix) base
      _ -> bad "assignable variable or parameter with optional qualifiers"

close :: B.ByteString -> Parser ()
close keyword = expect keyword >> expect ";"

statements :: [B.ByteString] -> Bool -> Parser (SmallArray Statement)
statements terminators requireOne = go []
  where
    go reversed = do
      next <- spelling
      if next `elem` terminators then do
        unless (not requireOne || not (null reversed)) (bad "statement")
        pure (smallArrayFromList (reverse reversed))
      else statement >>= \value -> go (value:reversed)

conditional :: Parser StatementNode
conditional = do
  expect "IF"
  condition <- expr
  expect "THEN"
  yes <- statements ["ELSE","END_IF"] True
  hasElse <- accept "ELSE"
  no <- if hasElse then statements ["END_IF"] True else pure (smallArrayFromList [])
  close "END_IF"
  pure (If condition yes no)

caseStatement :: Parser StatementNode
caseStatement = do
  expect "CASE"
  selector <- expr
  expect "OF"
  (arms,otherwiseBranch) <- alternatives []
  close "END_CASE"
  pure (Case selector arms otherwiseBranch)
  where
    alternatives reversed = do
      next <- spelling
      case next of
        "END_CASE" -> pure (smallArrayFromList (reverse reversed), Nothing)
        "OTHERWISE" -> do
          advance
          expect ":"
          branch <- statement
          pure (smallArrayFromList (reverse reversed), Just branch)
        _ -> do
          first <- expr
          labels <- moreLabels [first]
          expect ":"
          branch <- statement
          alternatives (CaseArm labels branch:reversed)
    moreLabels reversed = do
      comma <- accept ","
      if comma then expr >>= \label -> moreLabels (label:reversed)
        else pure (smallArrayFromList (reverse reversed))

repeatStatement :: Parser StatementNode
repeatStatement = do
  expect "REPEAT"
  next <- spelling
  increment <- if next `elem` ["WHILE","UNTIL",";"] then pure Nothing else do
    variable <- name
    expect ":="
    lower <- subparse parseSimpleExpressionAt
    expect "TO"
    upperLimit <- subparse parseSimpleExpressionAt
    hasStep <- accept "BY"
    step <- if hasStep then Just <$> subparse parseSimpleExpressionAt else pure Nothing
    pure (Just (Increment variable lower upperLimit step))
  whileCondition <- optionalCondition "WHILE"
  untilCondition <- optionalCondition "UNTIL"
  expect ";"
  nested <- statements ["END_REPEAT"] True
  close "END_REPEAT"
  pure (Repeat (RepeatControl increment whileCondition untilCondition) nested)
  where
    optionalCondition keyword = do
      present <- accept keyword
      if present then Just <$> expr else pure Nothing
