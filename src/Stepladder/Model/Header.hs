{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Standard Part 21 header records, with semantic strings and packed outer lists.
module Stepladder.Model.Header
  ( FileDescription(..), FileName(..), FileSchema(..), Header(..)
  , decodeDescription, decodeName, decodeSchema, encodeHeader
  ) where

import Data.Text (Text)
import Data.Primitive.SmallArray (SmallArray)
import qualified Stepladder.Model.EventDecoder as D
import qualified Stepladder.Model.Encoder as E

data FileDescription = FileDescription
  { descriptions :: !(SmallArray Text)
  , implementationLevel :: !Text
  } deriving (Eq, Show)

data FileName = FileName
  { name :: !Text
  , timeStamp :: !Text
  , authors :: !(SmallArray Text)
  , organizations :: !(SmallArray Text)
  , preprocessorVersion :: !Text
  , originatingSystem :: !Text
  , authorization :: !Text
  } deriving (Eq, Show)

newtype FileSchema = FileSchema { schemaIdentifiers :: SmallArray Text }
  deriving (Eq, Show)

data Header = Header
  { fileDescription :: !FileDescription
  , fileName :: !FileName
  , fileSchema :: !FileSchema
  } deriving (Eq, Show)

decodeDescription :: D.Decoder s FileDescription
decodeDescription = D.arguments 2 (FileDescription <$> D.array D.text <*> D.text)

decodeName :: D.Decoder s FileName
decodeName = D.arguments 7 (FileName <$> D.text <*> D.text <*> D.array D.text
  <*> D.array D.text <*> D.text <*> D.text <*> D.text)

decodeSchema :: D.Decoder s FileSchema
decodeSchema = D.arguments 1 (FileSchema <$> D.array D.text)

-- | Emit the three standard header records and section delimiters. Validation
-- of timestamps, bounds and implementation levels is separate from writing.
encodeHeader :: Header -> E.Builder
encodeHeader (Header (FileDescription description level)
    (FileName file timestamp author organization preprocessor system authorized)
    (FileSchema schemas)) =
  E.symbol "HEADER;\nFILE_DESCRIPTION(" <> E.array E.text description <>
  E.symbol "," <> E.text level <> E.symbol ");\nFILE_NAME(" <>
  E.text file <> E.symbol "," <> E.text timestamp <> E.symbol "," <>
  E.array E.text author <> E.symbol "," <> E.array E.text organization <> E.symbol "," <>
  E.text preprocessor <> E.symbol "," <> E.text system <> E.symbol "," <>
  E.text authorized <> E.symbol ");\nFILE_SCHEMA(" <> E.array E.text schemas <>
  E.symbol ");\nENDSEC;\n"
