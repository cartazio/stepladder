{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module DocumentLaws (checkDocument) where

import Control.Monad (foldM, forM_, unless)
import qualified Data.ByteString as B
import Data.Functor.Identity (runIdentity)
import qualified Stepladder.Internal.DocumentStream as D
import qualified Stepladder.Internal.Incremental as I
import qualified Stepladder.Internal.Structure as S

checkDocument :: IO ()
checkDocument = do
  let source = "ISO-10303-21;HEADER;FILE_SCHEMA(('EXAMPLE'));ENDSEC;DATA;#1=A((1.,2.),$);#2=(B()C(#1));ENDSEC;DATA('second');#3=D(*);ENDSEC;END-ISO-10303-21;"
  expected <- either fail pure (parseChunks [source])
  let records = [(kind,name) | D.BeginRecord kind name <- expected]
      identities = [identifier | D.BeginEntity identifier <- expected]
  unless (records == [(D.HeaderRecord,"FILE_SCHEMA"),(D.SimpleRecord,"A"),
                      (D.ComplexRecord,"B"),(D.ComplexRecord,"C"),(D.SimpleRecord,"D")]
       && identities == [1,2,3]
       && length [() | D.BeginData <- expected] == 2
       && length [() | D.EndEntity <- expected] == 3
       && last expected == D.EndDocument) (fail "document event framing")
  forM_ [0..B.length source] $ \cut ->
    unless (parseChunks [B.take cut source,B.empty,B.drop cut source] == Right expected) $
      fail ("document partition at " ++ show cut)
  unless (parseChunks (map B.singleton (B.unpack source)) == Right expected) $
    fail "document bytewise partition"
  forM_ ["", "ISO-10303-21 ;HEADER;ENDSEC;DATA;ENDSEC;END-ISO-10303-21;",
         "ISO-10303-21;HEADER;ENDSEC;END-ISO-10303-21;",
         prefix <> "#1=();" <> suffix,
         prefix <> "#1=A(1.,);" <> suffix,
         prefix <> "#1 A();" <> suffix,
         prefix <> "#1=A();" <> suffix <> "junk"] $ \bad ->
    case parseChunks [bad] of
      Left _ -> pure ()
      Right _ -> fail ("accepted malformed document framing: " ++ show bad)
  putStrLn "document stream: headers, multiple DATA sections, identity, complex components and chunk partitions passed"
  where
    prefix = "ISO-10303-21;HEADER;ENDSEC;DATA;"
    suffix = "ENDSEC;END-ISO-10303-21;"

parseChunks :: [B.ByteString] -> Either String [D.Event]
parseChunks chunks = do
  let consume (document, events) offset buffer start count =
        either (Left . show) Right $ runIdentity $
          D.step (\es event -> pure (normalize event:es)) events document offset buffer start count
      feed (lexer, document) chunk = do
        result <- I.feedSpansM consume document lexer chunk
        either (Left . show) Right result
  (lexer, state) <- foldM feed (I.initial,(D.initial,[])) chunks
  result <- I.finishSpansM consume state lexer
  (document, events) <- either (Left . show) Right result
  either (Left . show) Right (D.finish 0 document)
  pure (reverse events)
  where
    normalize (D.Parameter (S.Atom path index buffer start count)) =
      D.Parameter (S.Atom path index (B.copy (B.take count (B.drop start buffer))) 0 count)
    normalize other = other
