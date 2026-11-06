{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Experimental ByteString grammar. Quoted literal decoding is deliberately
-- shared with Codec; agreement on those literals is not an independent oracle.
module Mega (readMega) where

import Control.Monad (void, when)
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Text as T
import qualified Data.Text.Encoding as T
import Data.Void (Void)
import Data.Word (Word8)
import Stepladder.Types
import Stepladder.Codec (parseStepValue)
import Text.Megaparsec

type Parser = Parsec Void B.ByteString

readMega :: B.ByteString -> Either String StepFile
readMega = either (Left . errorBundlePretty) Right . runParser document "megaparsec"

spaces :: Parser ()
spaces = skipMany (void (takeWhile1P Nothing (`elem` [9,10,13,32])) <|>
  (chunk "/*" *> void (manyTill anySingle (chunk "*/"))))

lexeme :: Parser a -> Parser a
lexeme parser = parser <* spaces

symbol :: B.ByteString -> Parser ()
symbol = void . lexeme . chunk

parens :: Parser a -> Parser a
parens = between (symbol "(") (symbol ")")

digitByte :: Word8 -> Bool
digitByte c = c >= 48 && c <= 57

nameStart :: Word8 -> Bool
nameStart c = c >= 65 && c <= 90 || c == 95

standardName :: Parser B.ByteString
standardName = B.cons <$> satisfy nameStart <*> takeWhileP Nothing (\c -> nameStart c || digitByte c)

name :: Parser T.Text
name = lexeme $ do
  prefix <- optional (single 33)
  body <- standardName
  pure (T.decodeLatin1 (maybe body (`B.cons` body) prefix))

reference :: Parser EntityId
reference = lexeme $ do
  void (single 35)
  digits <- takeWhile1P Nothing digitByte
  identifier <- case C.readInteger digits of
    Just (integer, rest) | B.null rest -> pure integer
    _ -> fail "entity identity"
  when (identifier == 0) (fail "positive entity identity required")
  pure (EntityId identifier)

number :: Parser Value
number = lexeme $ do
  (spelling, isReal) <- match $ do
    void (optional (oneOf [43,45]))
    void (takeWhile1P Nothing digitByte)
    fraction <- optional $ single 46 *> takeWhileP Nothing digitByte
    case fraction of
      Nothing -> pure False
      Just _ -> do
        void (optional (single 69 *> optional (oneOf [43,45]) *> takeWhile1P Nothing digitByte))
        pure True
  if isReal then pure (RealValue (T.decodeLatin1 spelling))
    else case C.readInteger spelling of
      Just (integer, rest) | B.null rest -> pure (IntegerValue integer)
      _ -> fail "integer"

quoted :: Word8 -> Parser Value
quoted delimiter = lexeme $ do
  (spelling, ()) <- match $ do
    void (single delimiter)
    let piece = void (takeWhile1P Nothing (/= delimiter)) <|>
          if delimiter == 39 then void (chunk "''") else empty
    skipMany piece
    void (single delimiter)
  let body = B.drop 1 (B.take (B.length spelling - 1) spelling)
      plain c = c >= 32 && c <= 126 && c /= 39 && c /= 92
  if delimiter == 39 && B.all plain body
    then pure (StringValue (T.decodeLatin1 body))
    else either (fail . show) pure (parseStepValue "shared quoted literal" (T.decodeLatin1 spelling))

value :: Parser Value
value = choice
  [ Omitted <$ symbol "$", Derived <$ symbol "*", Reference <$> reference
  , quoted 39, quoted 34
  , Aggregate <$> parens (value `sepBy` symbol ",")
  , Enumeration . T.decodeLatin1 <$> lexeme (between (single 46) (single 46) standardName)
  , number, Typed <$> name <*> parens value ]

record :: Parser Record
record = Record <$> name <*> parens (value `sepBy` symbol ",")

entity :: Parser Entity
entity = Entity <$> reference <* symbol "=" <*> components <* symbol ";"
  where components = parens ((:|) <$> record <*> many record) <|> ((:| []) <$> record)

section :: Parser DataSection
section = do
  symbol "DATA"
  parameters <- optional (parens (value `sepBy` symbol ","))
  symbol ";"
  instances <- many entity
  symbol "ENDSEC"
  symbol ";"
  pure (DataSection parameters instances)

document :: Parser StepFile
document = do
  spaces
  symbol "ISO-10303-21"
  symbol ";"
  symbol "HEADER"
  symbol ";"
  headers <- manyTill (record <* symbol ";") (symbol "ENDSEC" <* symbol ";")
  sections <- (:|) <$> section <*> many section
  symbol "END-ISO-10303-21"
  symbol ";"
  eof
  pure (StepFile headers sections)
