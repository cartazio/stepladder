{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module DocumentLaws (checkDocument) where

import Control.Monad (foldM, forM_, unless)
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import Data.Functor.Identity (runIdentity)
import qualified Data.List.NonEmpty as NE
import qualified Data.Text.Encoding as Text
import Stepladder.Codec (parseStep, parseStepValue)
import Stepladder.Types
import qualified Stepladder.Internal.DocumentStream as D
import qualified Stepladder.Internal.Incremental as I
import qualified Stepladder.Internal.Structure as S
import Stepladder.Internal.Label (Label(..), decimalLabel)

checkDocument :: IO ()
checkDocument = do
  forM_ [0, 1, 9223372036854775807] $ \n ->
    forM_ [0, 30] $ \zeros ->
      unless (decimalLabel (B.replicate zeros 48 <> C.pack (show n)) == Just (SmallLabel n))
        (fail "machine-sized label allocated a large-number representation")
  forM_ ["", "-1", "+1", "1a", "1.0"] $ \bad ->
    unless (decimalLabel bad == Nothing) (fail "invalid unsigned label accepted")
  unless (decimalLabel "9223372036854775808" == Just (LargeLabel 9223372036854775808))
    (fail "label overflow lost precision")
  forM_ [(B.empty,0,1), ("x",-1,1), ("x",1,1), ("x",0,0), ("x",0,2)] $ \(buffer,start,count) ->
    case runIdentity (D.step (\() _ -> error "invalid document span emitted an event") () D.initial 7 buffer start count) of
      Left (D.FramingError 7 "invalid token span") -> pure ()
      _ -> fail "invalid document span did not return a framing error"
  forM_ ["0", "00000000000000000000001", "999999999999999999",
         "1000000000000000000", "18446744073709551615",
         "18446744073709551616", "1234567890123456789012345678901234567890"] $ \label -> do
    let input = prefix <> "#" <> label <> "=A();" <> suffix
        expectedLabel = read (C.unpack label) :: Integer
    forM_ [1,17,4096] $ \size -> do
      events <- either fail pure (parseChunks (chunksOf size input))
      unless ([value | D.BeginEntity value <- events] == [expectedLabel]) $
        fail ("source label changed: " ++ show label)
  forM_ ["test/upstream/stepcode/comments.p21", "test/upstream/stepcode/lazy_index.stp",
         "test/upstream/ifcopenshell/encoding.ifc", "test/corpus/boxy.stp"] $ \path -> do
    source <- B.readFile path
    decoded <- either (fail . show) pure (Text.decodeUtf8' source)
    reference <- either (fail . show) pure (parseStep path decoded)
    forM_ [17,4096] $ \size -> do
      events <- either fail pure (parseChunks (chunksOf size source))
      unless (parseChunksWith True (chunksOf size source) == Right events)
        (fail "separate parameter consumer changed real-file events")
      observed <- either fail pure (traverse observation events)
      unless (observed == observations reference) $
        fail ("document differential: " ++ path ++ ", chunk bytes " ++ show size)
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
    unless (all (== Right expected)
      [parseChunksWith separate [B.take cut source,B.empty,B.drop cut source] | separate <- [False,True]]) $
      fail ("document partition at " ++ show cut)
  unless (parseChunks (map B.singleton (B.unpack source)) == Right expected) $
    fail "document bytewise partition"
  forM_ ["", "ISO-10303-21 ;HEADER;ENDSEC;DATA;ENDSEC;END-ISO-10303-21;",
         "ISO-10303-21;HEADER;ENDSEC;END-ISO-10303-21;",
         prefix <> "#1=();" <> suffix,
         prefix <> "#1=A(1.,);" <> suffix,
         prefix <> "#1 A();" <> suffix,
         prefix <> "#1=A();" <> suffix <> "junk"] $ \bad ->
    case (parseChunks [bad], parseChunksWith True [bad]) of
      (Left original, Left separate) | original == separate -> pure ()
      _ -> fail ("document consumers differed or accepted malformed framing: " ++ show bad)
  putStrLn "document stream: headers, multiple DATA sections, identity, complex components and chunk partitions passed"
  where
    prefix = "ISO-10303-21;HEADER;ENDSEC;DATA;"
    suffix = "ENDSEC;END-ISO-10303-21;"

parseChunks :: [B.ByteString] -> Either String [D.Event]
parseChunks = parseChunksWith False

parseChunksWith :: Bool -> [B.ByteString] -> Either String [D.Event]
parseChunksWith separate chunks = do
  let consume (document, events) offset buffer start count =
        either (Left . show) Right $ runIdentity $
          if separate then D.stepParametersC (pure . Left)
            (\next es -> pure (Right (next, es)))
            (\es event next -> case event of
              D.Parameter _ -> error "parameter reached document consumer"
              _ -> next (normalize event : es))
            (\es parameter next -> next (normalize (D.Parameter parameter) : es))
            events document offset buffer start count
          else D.step (\es event -> pure (normalize event:es)) events document offset buffer start count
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

-- Scalars are decoded independently through the existing Parsec codec. The
-- remaining events expose ALL argument paths, arities, identities, record
-- boundaries and section boundaries for comparison with its full AST.
data Observation = Syntax !D.Event | Scalar !S.Path !Int !Value deriving (Eq, Show)

observation :: D.Event -> Either String Observation
observation (D.Parameter (S.Atom path index buffer start count)) = do
  spelling <- either (Left . show) Right (Text.decodeUtf8' (B.take count (B.drop start buffer)))
  value <- either (Left . show) Right (parseStepValue "stream atom" spelling)
  pure (Scalar path index value)
observation event = Right (syntax event)

syntax :: D.Event -> Observation
syntax (D.BeginRecord D.ComplexRecord name) = Syntax (D.BeginRecord D.SimpleRecord name)
syntax event = Syntax event

observations :: StepFile -> [Observation]
observations (StepFile headers sections) =
  concatMap (record D.HeaderRecord) headers ++ concatMap section (NE.toList sections) ++ [syntax D.EndDocument]
  where
    record kind (Record name values) = syntax (D.BeginRecord kind (Text.encodeUtf8 name))
      : arguments values ++ [syntax D.EndRecord]
    arguments values = concat [valueAt S.Root index value | (index,value) <- zip [0..] values]
      ++ [syntax (D.Parameter (S.EndArguments (length values)))]
    section (DataSection parameters entities) = [syntax D.BeginData]
      ++ maybe [] (\values -> syntax D.BeginDataParameters : arguments values) parameters
      ++ concatMap entity entities ++ [syntax D.EndData]
    entity (Entity (EntityId identifier) records) = syntax (D.BeginEntity identifier)
      : concatMap (record D.SimpleRecord) (NE.toList records) ++ [syntax D.EndEntity]
    valueAt path index value = case value of
      Aggregate children -> syntax (D.Parameter (S.OpenAggregate path index))
        : concat [valueAt (S.AggregateAt path index) childIndex child | (childIndex,child) <- zip [0..] children]
        ++ [syntax (D.Parameter (S.CloseAggregate path index (length children)))]
      Typed name child ->
        let spelling = Text.encodeUtf8 name
        in [syntax (D.Parameter (S.OpenTyped path index spelling))]
           ++ valueAt (S.TypedAt path index spelling) 0 child
           ++ [syntax (D.Parameter (S.CloseTyped path index))]
      _ -> [Scalar path index value]

chunksOf :: Int -> B.ByteString -> [B.ByteString]
chunksOf size bytes
  | B.null bytes = []
  | otherwise = let (chunk, rest) = B.splitAt size bytes in chunk : chunksOf size rest
