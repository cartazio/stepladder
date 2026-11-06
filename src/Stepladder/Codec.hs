{-# LANGUAGE OverloadedStrings #-}
module Stepladder.Codec (parseStep, parseStepValue, writeStep) where

import Control.Monad (void, when)
import Data.Char (chr, digitToInt, isAsciiUpper, ord, toUpper)
import Data.Foldable (toList)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Text as T
import Data.Text (Text)
import Numeric (showHex)
import Text.Parsec hiding (parse)
import qualified Text.Parsec as P
import Text.Parsec.Text (Parser)
import Stepladder.Types

parseStep :: FilePath -> Text -> Either ParseError StepFile
parseStep = P.parse document

-- | Decode exactly one exchange value, including surrounding whitespace and
-- comments. The source name is used in diagnostics, as with 'parseStep'.
parseStepValue :: FilePath -> Text -> Either ParseError Value
parseStepValue = P.parse (spaceComments *> value <* eof)

spaceComments :: Parser ()
spaceComments = skipMany (void (oneOf " \t\r\n") <|> comment)
  where comment = try (string "/*") *> void (manyTill anyChar (try (string "*/")))

lexeme :: Parser a -> Parser a
lexeme p = p <* spaceComments

symbol :: String -> Parser ()
symbol = void . lexeme . string

parens :: Parser a -> Parser a
parens = between (symbol "(") (symbol ")")

identifier :: Parser Text
identifier = lexeme $ do
  prefix <- option "" (string "!")
  body <- (:) <$> satisfy isAsciiUpper <*> many rest
  pure (T.pack (prefix ++ body))
  where
    rest = satisfy (\c -> isAsciiUpper c || c >= '0' && c <= '9' || c == '_')

binary :: Parser Text
binary = lexeme $ between (char '"') (char '"') $ do
  padding <- oneOf "0123"
  digits <- many (oneOf "0123456789ABCDEF")
  case digits of
    [] -> when (padding /= '0') (fail "empty binary must have zero padding")
    first : _ -> when (digitToInt first >= 2 ^ (4 - digitToInt padding))
      (fail "binary padding bits must be zero")
  pure (T.pack (padding : digits))

natural :: Parser Integer
natural = read <$> many1 (oneOf ['0'..'9'])

referenceId :: Parser EntityId
referenceId = lexeme $ do
  void (char '#')
  n <- natural
  when (n == 0) (fail "entity identifiers must be positive")
  pure (EntityId n)

number :: Parser Value
number = lexeme $ do
  sign <- option "" ((:[]) <$> oneOf "+-")
  whole <- many1 digit
  fractional <- optionMaybe (char '.' *> many digit)
  case fractional of
    Nothing -> pure (IntegerValue (read ((if sign == "+" then "" else sign) ++ whole)))
    Just f -> do
      exponentText <- option "" $ do
        e <- char 'E'
        s <- option "" ((:[]) <$> oneOf "+-")
        ds <- many1 digit
        pure (e : s ++ ds)
      pure (RealValue (T.pack (sign ++ whole ++ "." ++ f ++ exponentText)))

hexNumber :: Int -> Parser Int
hexNumber n = foldl (\a c -> 16*a + digitToInt c) 0 <$> count n hexDigit

scalar :: Int -> Parser Char
scalar n
  | n > 0x10ffff || n >= 0xd800 && n <= 0xdfff = fail "invalid Unicode scalar"
  | otherwise = pure (chr n)

utf16 :: [Int] -> Parser String
utf16 [] = pure []
utf16 (a:b:xs) | a >= 0xd800 && a <= 0xdbff && b >= 0xdc00 && b <= 0xdfff =
  ((chr (0x10000 + (a-0xd800)*1024 + b-0xdc00)) :) <$> utf16 xs
utf16 (a:xs) = (:) <$> scalar a <*> utf16 xs

stepString :: Parser Text
stepString = lexeme $ T.pack . concat <$> between (char '\'') (char '\'') (many piece)
  where
    piece = try (string "''" *> pure "'")
      <|> (oneOf "\r\n" *> pure "")
      <|> ((:[]) <$> satisfy (\c -> c /= '\'' && c /= '\\' && ord c >= 32 && ord c <= 126))
      <|> (char '\\' *> escape)
    escape = (char '\\' *> pure "\\")
      <|> (oneOf "NF" *> char '\\' *> pure "")
      <|> (try (string "X2\\") *> (manyTill (hexNumber 4) (try (string "\\X0\\")) >>= utf16))
      <|> (try (string "X4\\") *> (manyTill (hexNumber 8 >>= scalar) (try (string "\\X0\\"))))
      <|> (try (string "X\\") *> ((:[]) . chr <$> hexNumber 2))
      <|> (try (string "S\\") *> ((:[]) . chr . (+128) . ord <$> satisfy (\c -> ord c >= 32 && ord c <= 126)))
      <|> (string "PA\\" *> pure "")

value :: Parser Value
value = choice
  [ Omitted <$ symbol "$", Derived <$ symbol "*"
  , Reference <$> referenceId
  , StringValue <$> stepString
  , Aggregate <$> parens (value `sepBy` symbol ",")
  , Enumeration <$> between (symbol ".") (symbol ".") identifier
  , BinaryValue <$> binary
  , number
  , Typed <$> identifier <*> parens value
  ] <?> "STEP parameter"

record :: Parser Record
record = Record <$> identifier <*> parens (value `sepBy` symbol ",")

entity :: Parser Entity
entity = Entity <$> referenceId <* symbol "=" <*> components <* symbol ";"
  where components = parens ((:|) <$> record <*> many record) <|> ((:| []) <$> record)

section :: Parser DataSection
section = do
  symbol "DATA"
  parameters <- optionMaybe (parens (value `sepBy` symbol ","))
  symbol ";"
  es <- many entity
  symbol "ENDSEC;"
  pure (DataSection parameters es)

document :: Parser StepFile
document = do
  spaceComments
  symbol "ISO-10303-21;"
  symbol "HEADER;"
  hs <- manyTill (record <* symbol ";") (try (symbol "ENDSEC;"))
  ds <- (:|) <$> section <*> many (try section)
  symbol "END-ISO-10303-21;"
  eof
  pure (StepFile hs ds)

-- | Check public constructors before emitting. This prevents caller-created
-- invalid identifiers, numeric literals or binary literals from injecting syntax.
-- Reference validation is separate, allowing inspection/repair of broken graphs.
writeStep :: StepFile -> Either Text Text
writeStep file = do
  let output = renderFile file
  case parseStep "<writer validation>" output of
    Left err -> Left (T.pack (show err))
    Right reparsed
      | reparsed == file -> Right output
      | otherwise -> Left "model contains values that are not representable without alteration"

renderFile :: StepFile -> Text
renderFile file = T.unlines $
  ["ISO-10303-21;", "HEADER;"] ++ map ((<> ";") . renderRecord) (header file)
  ++ ["ENDSEC;"] ++ concatMap renderSection (toList (dataSections file))
  ++ ["END-ISO-10303-21;"]
  where
    renderSection (DataSection ps es) =
      ["DATA" <> maybe "" (brackets . map renderValue) ps <> ";"]
      ++ map renderEntity es ++ ["ENDSEC;"]
    renderEntity (Entity i rs) = renderId i <> "=" <> body <> ";"
      where body = case rs of
              r :| [] -> renderRecord r
              _ -> "(" <> T.intercalate " " (map renderRecord (toList rs)) <> ")"

brackets :: [Text] -> Text
brackets xs = "(" <> T.intercalate "," xs <> ")"

renderId :: EntityId -> Text
renderId (EntityId i) = "#" <> T.pack (show i)

renderRecord :: Record -> Text
renderRecord (Record name vs) = name <> brackets (map renderValue vs)

renderValue :: Value -> Text
renderValue (IntegerValue i) = T.pack (show i)
renderValue (RealValue t) = t
renderValue (StringValue t) = "'" <> T.concatMap escape t <> "'"
  where
    escape '\'' = "''"
    escape '\\' = "\\\\"
    escape c | ord c >= 32 && ord c <= 126 = T.singleton c
             | otherwise = "\\X4\\" <> T.pack (replicate (8-length h) '0' ++ h) <> "\\X0\\"
      where h = map toUpper (showHex (ord c) "")
renderValue (Enumeration t) = "." <> t <> "."
renderValue (BinaryValue t) = "\"" <> t <> "\""
renderValue (Reference i) = renderId i
renderValue (Aggregate xs) = brackets (map renderValue xs)
renderValue (Typed n v) = n <> brackets [renderValue v]
renderValue Omitted = "$"
renderValue Derived = "*"
