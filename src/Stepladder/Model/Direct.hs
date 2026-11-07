{-# LANGUAGE BangPatterns, OverloadedStrings #-}
{-# LANGUAGE CPP #-}
-- Author: Carter Schonwald
-- Token-tape framing with direct typed construction, no generic value tree.
module Stepladder.Model.Direct (readExchange) where

import qualified Data.ByteString as B
import Data.Int (Int64)
import Data.Primitive.SmallArray (SmallArray)
import qualified Stepladder.Internal.TypedDecoder as D
import qualified Stepladder.Model.Decoder as Public
import qualified Stepladder.Model.Header as H
#ifdef RECORD_EVENTS
import Debug.Trace (traceEvent)
#endif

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
#ifdef RECORD_EVENTS
      let !headerMarker = traceEvent "cad.first.header_record" ()
      description `seq` pure headerMarker
#endif
      file <- record "FILE_NAME" $ H.FileName <$> D.text <* comma <*> D.text <* comma
        <*> D.array D.text <* comma <*> D.array D.text <* comma <*> D.text <* comma <*> D.text <* comma <*> D.text
      schema <- record "FILE_SCHEMA" $ H.FileSchema <$> D.array D.text
      D.special "ENDSEC"
      D.symbol "DATA"
      D.symbol ";"
      entities <- section
#ifdef RECORD_EVENTS
        True True
#endif
        initial
      pure (H.Header description file schema, entities)
    comma = D.symbol ","
    record label fields = D.symbol label *> D.symbol "(" *> fields <* D.symbol ")" <* D.symbol ";"
    section
#ifdef RECORD_EVENTS
      !firstEntity !firstPoint
#endif
      !entities = do
      next <- D.peek
      if next == Just "ENDSEC" then do
        D.special "ENDSEC"
        following <- D.peek
        if following == Just "DATA" then D.symbol "DATA" *> D.symbol ";" *> section
#ifdef RECORD_EVENTS
          firstEntity firstPoint
#endif
          entities
        else D.special "END-ISO-10303-21" *> pure entities
      else do
        identity <- D.reference64
        if identity <= 0 then D.failure "positive source identity" else pure ()
        D.symbol "="
        opening <- D.peek
        value <- if opening == Just "(" then external <$> D.records (select component)
          else D.name >>= select simple
        D.symbol ";"
#ifdef RECORD_EVENTS
        let point = opening == Just "CARTESIAN_POINT"
            emit label = let !marked = traceEvent (label ++ " #" ++ show identity ++ " " ++ show opening) ()
                         in pure marked
        value `seq` pure ()
        if firstEntity then emit "cad.first.data_record" else pure ()
        if firstPoint && point then emit "cad.first.point_record" else pure ()
#endif
        let !updated = insert entities identity value
        section
#ifdef RECORD_EVENTS
          False (firstPoint && not point)
#endif
          updated
    select lookupDecoder label = maybe (D.failure ("known entity/component " ++ show label)) id (lookupDecoder label)
