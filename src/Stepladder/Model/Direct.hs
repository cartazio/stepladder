{-# LANGUAGE BangPatterns, OverloadedStrings #-}
-- Author: Carter Schonwald
-- Token-tape framing with direct typed construction, no generic value tree.
module Stepladder.Model.Direct (readExchange) where

import qualified Data.ByteString as B
import Data.Int (Int64)
import Data.Primitive.SmallArray (SmallArray)
import qualified Stepladder.Internal.TypedDecoder as D
import qualified Stepladder.Model.Decoder as Public
import qualified Stepladder.Model.Header as H

readExchange :: (B.ByteString -> Maybe (D.Decoder entity))
             -> (B.ByteString -> Maybe (D.Decoder component))
             -> (SmallArray component -> entity)
             -> (b -> Int64 -> entity -> b) -> b -> B.ByteString
             -> Either Public.ValueError (H.Header, b)
readExchange simple component external insert initial = Public.decodeBytes exchange
  where
    exchange = do
      D.special "ISO-10303-21"
      D.special "HEADER"
      description <- record "FILE_DESCRIPTION" $ H.FileDescription <$> D.array D.text <* comma <*> D.text
      file <- record "FILE_NAME" $ H.FileName <$> D.text <* comma <*> D.text <* comma
        <*> D.array D.text <* comma <*> D.array D.text <* comma <*> D.text <* comma <*> D.text <* comma <*> D.text
      schema <- record "FILE_SCHEMA" $ H.FileSchema <$> D.array D.text
      D.special "ENDSEC"
      D.symbol "DATA"
      D.symbol ";"
      entities <- section initial
      pure (H.Header description file schema, entities)
    comma = D.symbol ","
    record label fields = D.symbol label *> D.symbol "(" *> fields <* D.symbol ")" <* D.symbol ";"
    section !entities = do
      next <- D.peek
      if next == Just "ENDSEC" then do
        D.special "ENDSEC"
        following <- D.peek
        if following == Just "DATA" then D.symbol "DATA" *> D.symbol ";" *> section entities
        else D.special "END-ISO-10303-21" *> pure entities
      else do
        identity <- D.reference64
        if identity <= 0 then D.failure "positive source identity" else pure ()
        D.symbol "="
        opening <- D.peek
        value <- if opening == Just "(" then external <$> D.records (select component)
          else D.name >>= select simple
        D.symbol ";"
        let !updated = insert entities identity value
        section updated
    select lookupDecoder label = maybe (D.failure ("known entity/component " ++ show label)) id (lookupDecoder label)
