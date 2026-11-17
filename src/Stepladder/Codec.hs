{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE BangPatterns #-}
module Stepladder.Codec
  ( parseStep, parseStepValue, writeStep, writeStepValue, writeStepRecord
  , writeStepEntity, validateEncoding ) where

import Control.Monad (void, when)
import qualified Control.Applicative as A
import Control.Monad.Trans.Class (lift)
import Control.Monad.Trans.State.Strict (StateT, evalStateT, get, put)
import Data.Char (chr, digitToInt, isAsciiUpper, ord, toUpper)
import Data.Foldable (toList)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Text as T
import Data.Text (Text)
import Numeric (showHex)
import Text.Parsec hiding (parse)
import qualified Text.Parsec as P
import Text.Parsec.Text (Parser)
import Text.Parsec.Error (setErrorPos)
import Text.Parsec.Pos (initialPos, updatePosChar)
import Stepladder.Types
import Stepladder.Internal.CodePage (pageCharacter)

parseStep :: FilePath -> Text -> Either ParseError StepFile
parseStep = parsePhysical document

-- | Decode exactly one exchange value, including surrounding whitespace and
-- comments. The source name is used in diagnostics, as with 'parseStep'.
parseStepValue :: FilePath -> Text -> Either ParseError Value
parseStepValue = parsePhysical (spaceComments *> value <* eof)

-- Remove physical controls before tokenization, not after string decoding.
-- Retain physical source coordinates in errors without a per-character map.
parsePhysical :: Parser a -> FilePath -> Text -> Either ParseError a
parsePhysical parser name source
  | not (T.any physicalControl source) = P.parse parser name source
  | otherwise = case P.parse parser name (T.filter (not . physicalControl) source) of
      Left diagnostic -> Left (setErrorPos
        (physicalPosition (sourceColumn (errorPos diagnostic) - 1)) diagnostic)
      Right result -> Right result
  where
    physicalControl character = character < ' ' || character == '\DEL'
    physicalPosition target = go target (initialPos name) source
      where
        go !remaining !position input = case T.uncons input of
          Nothing -> position
          Just (character, rest)
            | physicalControl character -> go remaining (updatePosChar position character) rest
            | remaining == 0 -> position
            | otherwise -> go (remaining - 1) (updatePosChar position character) rest

spaceComments :: Parser ()
spaceComments = skipMany (void (char ' ') <|> printControl <|> comment)
  where comment = try (string "/*") *> void (manyTill anyChar (try (string "*/")))

printControl :: Parser ()
printControl = try (char '\\' *> oneOf "NF" *> void (char '\\'))

lexeme :: Parser a -> Parser a
lexeme p = p <* spaceComments

symbol :: String -> Parser ()
symbol = void . lexeme . string

parens :: Parser a -> Parser a
parens = between (symbol "(") (symbol ")")

identifier :: Parser Text
identifier = lexeme $ do
  prefix <- option "" (string "!")
  body <- standardIdentifier
  pure (T.pack prefix <> body)

standardIdentifier :: Parser Text
standardIdentifier = T.pack <$> ((:) <$> satisfy nameStart <*> many rest)
  where
    nameStart c = isAsciiUpper c || c == '_'
    rest = satisfy (\c -> nameStart c || c >= '0' && c <= '9')

binary :: Parser Text
binary = lexeme $ between (char '"') (char '"') $ do
  skipMany printControl
  padding <- oneOf "0123" <* skipMany printControl
  digits <- many (oneOf "0123456789ABCDEF" <* skipMany printControl)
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
-- SolidWorks 2026 exports lowercase hex in string escapes. Accept that
-- spelling as well; the writer still emits the Part 21 uppercase spelling.
hexNumber n = foldl (\a c -> 16*a + digitToInt c) 0 <$> count n (oneOf "0123456789ABCDEFabcdef")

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
stepString = lexeme $ between (char '\'') (char '\'')
  (evalStateT (T.pack . concat <$> A.many piece) 1)
  where
    piece :: StateT Int Parser String
    piece = lift (try (string "''" *> pure "'")
      <|> ((:[]) <$> satisfy (\c -> c /= '\'' && c /= '\\' && ord c >= 32 && c /= '\DEL')))
      A.<|> (lift (char '\\') *> escape)
    escape = lift ((char '\\' *> pure "\\")
      <|> (oneOf "NF" *> char '\\' *> pure "")
      <|> (try (string "X2\\") *> ((many1 (hexNumber 4) <* string "\\X0\\") >>= utf16))
      <|> (try (string "X4\\") *> (many1 (hexNumber 8 >>= scalar) <* string "\\X0\\"))
      <|> (try (string "X\\") *> ((:[]) . chr <$> hexNumber 2)))
      A.<|> do
        payload <- lift (string "S\\" *> satisfy (\c -> ord c >= 32 && ord c <= 126))
        page <- get
        maybe (fail "unassigned character in selected ISO-8859 page") (pure . (:[]))
          (pageCharacter page (ord payload))
      A.<|> do
        page <- lift (char 'P' *> oneOf "ABCDEFGHI" <* char '\\')
        put (ord page - ord 'A' + 1)
        pure ""

value :: Parser Value
value = choice
  [ Omitted <$ symbol "$", Derived <$ symbol "*"
  , Reference <$> referenceId
  , StringValue <$> stepString
  , Aggregate <$> parens (value `sepBy` symbol ",")
  , Enumeration <$> lexeme (between (char '.') (char '.') standardIdentifier)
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

-- | Encode an exchange document. Validation is a separate, explicit operation.
-- Raw names and numeric/binary spellings are emitted as supplied; callers can
-- inspect their representability with 'validateEncoding'. Strings are escaped.
writeStep :: StepFile -> Text
writeStep = renderFile

writeStepValue :: Value -> Text
writeStepValue = renderValue

writeStepRecord :: Record -> Text
writeStepRecord = renderRecord

writeStepEntity :: Entity -> Text
writeStepEntity (Entity i rs) = renderId i <> "=" <> body <> ";"
  where body = case rs of
          r :| [] -> renderRecord r
          _ -> "(" <> T.intercalate " " (map renderRecord (toList rs)) <> ")"

-- | Check that the current exchange codec can represent the supplied values
-- unchanged. This is an explicit, expensive render/reparse check, not schema or
-- reference validation. Neither writer invokes it.
validateEncoding :: StepFile -> Either Text ()
validateEncoding file = do
  let output = renderFile file
  case parseStep "<encoding validation>" output of
    Left err -> Left (T.pack (show err))
    Right reparsed
      | reparsed == file -> Right ()
      | otherwise -> Left "model contains values that are not representable without alteration"

renderFile :: StepFile -> Text
renderFile file = T.unlines $
  ["ISO-10303-21;", "HEADER;"] ++ map ((<> ";") . renderRecord) (header file)
  ++ ["ENDSEC;"] ++ concatMap renderSection (toList (dataSections file))
  ++ ["END-ISO-10303-21;"]
  where
    renderSection (DataSection ps es) =
      ["DATA" <> maybe "" (brackets . map renderValue) ps <> ";"]
      ++ map writeStepEntity es ++ ["ENDSEC;"]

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
