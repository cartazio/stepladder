{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Comparison grammar: preserves real spellings and shares only quoted-literal
-- decoding with Codec, just like the Megaparsec experiment.
module Atto (readAtto) where

import Control.Applicative
import Control.Monad (void, when)
import qualified Data.Attoparsec.ByteString as A
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Text as T
import qualified Data.Text.Encoding as T
import Data.Word (Word8)
import Stepladder.Codec (parseStepValue)
import Stepladder.Types

readAtto :: B.ByteString -> Either String StepFile
readAtto = A.parseOnly document

spaces :: A.Parser ()
spaces = A.skipMany (void (A.takeWhile1 (`elem` [9,10,13,32])) <|>
  (A.string "/*" *> void (A.manyTill A.anyWord8 (A.string "*/"))))

lexeme :: A.Parser a -> A.Parser a
lexeme parser = parser <* spaces

symbol :: B.ByteString -> A.Parser ()
symbol = void . lexeme . A.string

parens :: A.Parser a -> A.Parser a
parens parser = symbol "(" *> parser <* symbol ")"

digitByte, nameStart :: Word8 -> Bool
digitByte c = c >= 48 && c <= 57
nameStart c = c >= 65 && c <= 90 || c == 95

standardName :: A.Parser B.ByteString
standardName = B.cons <$> A.satisfy nameStart <*> A.takeWhile (\c -> nameStart c || digitByte c)

name :: A.Parser T.Text
name = lexeme $ do
  prefix <- optional (A.word8 33)
  body <- standardName
  pure (T.decodeLatin1 (maybe body (`B.cons` body) prefix))

integerBytes :: B.ByteString -> A.Parser Integer
integerBytes spelling = case C.readInteger spelling of
  Just (integer, rest) | B.null rest -> pure integer
  _ -> fail "integer"

reference :: A.Parser EntityId
reference = lexeme $ do
  void (A.word8 35)
  identifier <- A.takeWhile1 digitByte >>= integerBytes
  when (identifier == 0) (fail "positive entity identity required")
  pure (EntityId identifier)

number :: A.Parser Value
number = lexeme $ do
  (spelling, isReal) <- A.match $ do
    void (optional (A.satisfy (`elem` [43,45])))
    void (A.takeWhile1 digitByte)
    fraction <- optional (A.word8 46 *> A.takeWhile digitByte)
    case fraction of
      Nothing -> pure False
      Just _ -> do
        void (optional (A.word8 69 *> optional (A.satisfy (`elem` [43,45])) *> A.takeWhile1 digitByte))
        pure True
  if isReal then pure (RealValue (T.decodeLatin1 spelling))
    else IntegerValue <$> integerBytes spelling

quoted :: Word8 -> A.Parser Value
quoted delimiter = lexeme $ do
  (spelling, ()) <- A.match $ do
    void (A.word8 delimiter)
    let piece = void (A.takeWhile1 (/= delimiter)) <|>
          if delimiter == 39 then void (A.string "''") else empty
    A.skipMany piece
    void (A.word8 delimiter)
  let body = B.drop 1 (B.take (B.length spelling - 1) spelling)
      plain c = c >= 32 && c <= 126 && c /= 39 && c /= 92
  if delimiter == 39 && B.all plain body
    then pure (StringValue (T.decodeLatin1 body))
    else either (fail . show) pure (parseStepValue "shared quoted literal" (T.decodeLatin1 spelling))

value :: A.Parser Value
value = A.choice
  [ Omitted <$ symbol "$", Derived <$ symbol "*", Reference <$> reference
  , quoted 39, quoted 34, Aggregate <$> parens (value `A.sepBy` symbol ",")
  , Enumeration . T.decodeLatin1 <$> lexeme (A.word8 46 *> standardName <* A.word8 46)
  , number, Typed <$> name <*> parens value ]

record :: A.Parser Record
record = Record <$> name <*> parens (value `A.sepBy` symbol ",")

entity :: A.Parser Entity
entity = Entity <$> reference <* symbol "=" <*> components <* symbol ";"
  where components = parens ((:|) <$> record <*> many record) <|> ((:| []) <$> record)

section :: A.Parser DataSection
section = do
  symbol "DATA"
  parameters <- optional (parens (value `A.sepBy` symbol ","))
  symbol ";"
  instances <- many entity
  symbol "ENDSEC"
  symbol ";"
  pure (DataSection parameters instances)

document :: A.Parser StepFile
document = do
  spaces
  symbol "ISO-10303-21"
  symbol ";"
  symbol "HEADER"
  symbol ";"
  headers <- A.manyTill (record <* symbol ";") (symbol "ENDSEC" <* symbol ";")
  sections <- (:|) <$> section <*> many section
  symbol "END-ISO-10303-21"
  symbol ";"
  A.endOfInput
  pure (StepFile headers sections)
