{-# LANGUAGE BangPatterns, OverloadedStrings, RankNTypes, ScopedTypeVariables #-}
-- Author: Carter Schonwald
module EventDecoderLaws (checkEventDecoder) where

import Control.Monad (foldM, forM_, unless)
import Control.Monad.STE
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as BC
import Data.Int (Int64)
import Data.Text (Text)
import Data.Primitive.PrimArray (PrimArray, primArrayToList)
import Data.Primitive.SmallArray (sizeofSmallArray, indexSmallArray)
import qualified Data.Map.Strict as Map
import qualified Stepladder.Internal.EventDecoder as E
import qualified Stepladder.Internal.DocumentStream as D
import qualified Stepladder.Internal.Incremental as I
import qualified Stepladder.Internal.Structure as S
import Stepladder.Model.Types (Ref(..), Logical(..))

data Sample = Sample !Text !(PrimArray Double) !(Ref Sample) !(Maybe Int64)

data Coordinates
  = One {-# UNPACK #-} !Double
  | Two {-# UNPACK #-} !Double {-# UNPACK #-} !Double
  | Three {-# UNPACK #-} !Double {-# UNPACK #-} !Double {-# UNPACK #-} !Double
  deriving (Eq, Show)

sample :: E.Decoder s Sample
sample = E.arguments 4 $ Sample <$> E.text <*> E.packedArray E.real
  <*> E.reference <*> E.optional E.integer64

-- Exercise actual incremental lexing and document events. The fixture schema
-- chooses SAMPLE at BeginRecord; no generic scalar/tree or token tape is built.
readSamples :: [B.ByteString] -> Either E.DecodeError [Sample]
readSamples = readRecords sample

type Construction s a = (D.Document, Maybe (E.Progress s a), [a])

readRecords :: forall a. (forall s. E.Decoder s a) -> [B.ByteString] -> Either E.DecodeError [a]
readRecords decoder chunks = handleSTE id $ do
  (lexer, state) <- foldM chunk (I.initial, (D.initial, Nothing, [])) chunks
  ended <- I.finishSpansM token state lexer >>= either (throwSTE . E.Expected . show) pure
  let (framing, pending, values) = ended
  either (throwSTE . E.Expected . show) pure (D.finish 0 framing)
  case pending of
    Nothing -> pure (reverse values)
    Just _ -> throwSTE (E.Expected "closed entity")
  where
    chunk :: (I.Lexer, Construction s a) -> B.ByteString -> STE E.DecodeError s (I.Lexer, Construction s a)
    chunk (lexer, state) bytes = I.feedSpansM token state lexer bytes
      >>= either (throwSTE . E.Expected . show) pure
    token :: Construction s a -> Int -> B.ByteString -> Int -> Int -> STE E.DecodeError s (Construction s a)
    token (framing, pending, values) offset bytes start count =
      D.stepWith (throwSTE . E.Expected . show)
        (\next (construction, completed) -> pure (next, construction, completed))
        event (pending, values) framing offset bytes start count
    event :: (Maybe (E.Progress s a), [a]) -> D.Event -> STE E.DecodeError s (Maybe (E.Progress s a), [a])
    event (pending, values) item = case item of
      D.BeginRecord D.SimpleRecord "SAMPLE" -> do
        ready <- E.start decoder
        pure (Just ready, values)
      D.Parameter parameter -> case pending of
        Nothing -> throwSTE (E.Expected "selected SAMPLE record")
        Just ready -> do
          next <- E.feed ready parameter
          pure (Just next, values)
      D.EndRecord -> case pending of
        Nothing -> throwSTE (E.Expected "active construction")
        Just ready -> do
          !value <- E.finish ready
          pure (Nothing, value : values)
      _ -> pure (pending, values)

document :: B.ByteString -> B.ByteString
document body = "ISO-10303-21;HEADER;ENDSEC;DATA;" <> body <> "ENDSEC;END-ISO-10303-21;"

checkEventDecoder :: IO ()
checkEventDecoder = do
  let named = document "#1=SAMPLE('GrundgestellVerst\\X2\\00e4\\X0\\rker');"
  forM_ [0 .. B.length named] $ \split ->
    unless (readRecords (E.arguments 1 E.text)
      [B.take split named, B.empty, B.drop split named]
      == Right ["GrundgestellVerst\x00e4rker"])
      (fail "SolidWorks lowercase escape changed across chunk boundaries")
  let truthValues = document "#1=SAMPLE(.F.,.U.);#2=SAMPLE(.T.,.F.);#3=SAMPLE(.T.,.T.);"
      truthDecoder = E.arguments 2 ((,) <$> E.boolean <*> E.logical)
  forM_ [0 .. B.length truthValues] $ \split ->
    unless (readRecords truthDecoder [B.take split truthValues, B.empty, B.drop split truthValues]
      == Right [(False, UnknownValue), (True, FalseValue), (True, TrueValue)])
      (fail "BOOLEAN/LOGICAL values changed across chunk boundaries")
  forM_ [".U.,.T.", ".FALSE.,.T.", ".T.,.UNKNOWN.", "$,.T.", ".T.,1", "'T',.T."] $ \fields ->
    case readRecords truthDecoder [document ("#1=SAMPLE(" <> fields <> ");")] of
      Left _ -> pure ()
      Right _ -> fail "BOOLEAN/LOGICAL accepted a value outside its domain"
  -- A completed array must survive reuse of the suspended decoder that built it.
  let snapshots = handleSTE id $ do
        initial <- E.start (E.packedArray E.real)
        opened <- E.feed initial (S.OpenAggregate S.Root 0)
        first <- E.feed opened (S.Atom (S.AggregateAt S.Root 0) 0 "1." 0 2)
        one <- E.feed first (S.CloseAggregate S.Root 0 1) >>= E.finish
        second <- E.feed first (S.Atom (S.AggregateAt S.Root 0) 1 "2." 0 2)
        two <- E.feed second (S.CloseAggregate S.Root 0 2) >>= E.finish
        pure (primArrayToList one, primArrayToList two)
  unless (snapshots == Right ([1], [1,2])) (fail "packed aggregate snapshot was mutated")
  forM_ [0,1,2,3,4,5,8,9,65,4097,8193] $ \count -> do
    let fields = BC.intercalate "," (map (BC.pack . show) [1 .. count :: Int])
        source = document ("#1=SAMPLE((" <> fields <> "));")
        expected = map fromIntegral [1 .. count :: Int] :: [Double]
    values <- either (fail . show) pure (readRecords (E.arguments 1 (E.packedArray E.real))
      [B.take 37 source, B.empty, B.drop 37 source])
    unless (map primArrayToList values == [expected]) (fail "packed aggregate growth lost values")
  let scalarFailure = handleSTE id $ do
        ready <- E.start E.text
        _ <- E.feed ready (S.Atom (S.AggregateAt S.Root 2) 3 "xx$" 2 1)
        pure ()
  unless (scalarFailure == Left (E.InvalidScalar
    "expected STRING at AggregateAt Root 2 argument 3 (token buffer byte 2)"))
    (fail "scalar failure lost its aggregate path, argument, or buffer offset")
  let coordinateDecoder = E.arguments 1 (E.real1To3 One Two Three)
  forM_ [("(1.)", One 1), ("(1.,-2)", Two 1 (-2)),
         ("(1.,-2,3.5E1)", Three 1 (-2) 35)] $ \(argument, expected) -> do
    let source = document ("#1=SAMPLE(" <> argument <> ");")
    forM_ [0 .. B.length source] $ \split ->
      unless (readRecords coordinateDecoder [B.take split source, B.empty, B.drop split source] == Right [expected])
        (fail "direct numeric fields changed with chunk partition")
  forM_ ["()", "(1,2,3,4)", "(1,(2))", "(1,$)", "(1,)"] $ \argument ->
    case readRecords coordinateDecoder [document ("#1=SAMPLE(" <> argument <> ");")] of
      Left _ -> pure ()
      Right _ -> fail "direct numeric fields accepted invalid arity or element"
  let bytes = document "#1=SAMPLE('pump',(1.,-2,3.5E1),#9,$);#9=SAMPLE('shaft',(),#1,42);"
      verify chunks = do
        values <- either (fail . show) pure (readSamples chunks)
        case values of
          [Sample name coordinates ref omitted, Sample other empty back present]
            | name == "pump" && primArrayToList coordinates == [1,-2,35]
            && ref == Ref 9 && omitted == Nothing && other == "shaft"
            && null (primArrayToList empty) && back == Ref 1 && present == Just 42 -> pure ()
          _ -> fail "evented typed construction changed fields or source references"
  verify [bytes]
  verify (concatMap (\byte -> [B.singleton byte, B.empty]) (B.unpack bytes))
  forM_ [0 .. B.length bytes] $ \split -> verify [B.take split bytes, B.empty, B.drop split bytes]
  forM_ ["#1=SAMPLE('x',(1.,),#2,$);", "#1=SAMPLE('x',(1.,'bad'),#2,$);",
         "#1=SAMPLE('x',(1.),#2);", "#1=SAMPLE('x',(1.),#2,$,8);",
         "#1=SAMPLE('x',(1.),#0,$);", "#1=SAMPLE('x',((1.)),#2,$);"] $ \body ->
    case readSamples [document body] of
      Left _ -> pure ()
      Right _ -> fail "evented typed construction accepted invalid fields"
  let unfinished = handleSTE id (E.start sample >>= E.finish)
  unless (either (const True) (const False) unfinished) (fail "unfinished constructor accepted")
  let nested = E.arguments 2 $ (,) <$> E.array (E.packedArray E.real)
        <*> E.select "measure" Nothing (Map.singleton "LENGTH_MEASURE" E.real)
      nestedBytes = document "#1=SAMPLE(((1.,2.),(),(3.)),LENGTH_MEASURE(4.));"
  forM_ [0 .. B.length nestedBytes] $ \split -> do
    values <- either (fail . show) pure
      (readRecords nested [B.take split nestedBytes, B.drop split nestedBytes])
    case values of
      [(rows, measure)] | sizeofSmallArray rows == 3 && measure == 4
        && map (primArrayToList . indexSmallArray rows) [0..2] == [[1,2],[],[3]] -> pure ()
      _ -> fail "nested packed rows or SELECT suspension changed the constructed value"
  forM_ ["#1=SAMPLE((1));", "#1=SAMPLE((1,2));"] $ \body ->
    case readRecords (E.arguments 1 (E.array (pure ()))) [document body] of
      Left _ -> pure ()
      Right _ -> fail "non-consuming aggregate decoder accepted input"
  let pending = E.arguments 2 $ (,)
        <$> E.optional (pure () >> E.real)
        <*> E.optional (pure () >> E.real)
      pendingBytes = document "#1=SAMPLE(1.,2.);#2=SAMPLE($,3.);"
  forM_ [0 .. B.length pendingBytes] $ \split ->
    unless (readRecords pending [B.take split pendingBytes, B.empty, B.drop split pendingBytes]
      == Right [(Just 1, Just 2), (Nothing, Just 3)])
      (fail "forwarding through a non-consuming prefix lost or repeated an event")
  case readRecords (E.arguments 2 $ (,)
      <$> E.optional (pure ()) <*> E.integer64) [document "#1=SAMPLE(1,2);"] of
    Left _ -> pure ()
    Right _ -> fail "following field consumed an event left by a non-consuming optional decoder"
  putStrLn "Evented typed construction: all byte splits, empty chunks, packed fields and malformed records passed"
