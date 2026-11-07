{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (forM_, unless)
import Control.Monad.STE
import qualified Data.ByteString as Bytes
import qualified Data.ByteString.Char8 as Char8
import qualified Data.Vector.Storable as V
import Data.Primitive.PrimArray (primArrayToList)
import Data.Primitive.SmallArray (indexSmallArray, sizeofSmallArray)
import qualified Stepladder.Internal.Arena as Arena
import qualified Stepladder.Internal.Scanner as Scanner
import qualified Stepladder.Internal.NumericAggregate as NumericAggregate
import qualified Stepladder.Internal.TypedDecoder as Typed
import Stepladder.Internal.Decimal (decodeIntegralReal)
import qualified Stepladder.Internal.Table as Table
import Data.Foldable (toList)
import Stepladder.Internal.CodePage (pageCharacter)
import IncrementalLaws (checkIncremental)
import StructureLaws (checkStructure)
import DocumentLaws (checkDocument)
import ScalarLaws (checkScalar)
import EventDecoderLaws (checkEventDecoder)
import ReadIOLaws (checkReadIO)

main :: IO ()
main = do
  checkReadIO
  forM_ [0..65] $ \prefix -> do
    let result = handleSTE id $ do
          buffer <- Arena.new
          _ <- traverse (Arena.append buffer) ([0..prefix-1] :: [Int])
          before <- Arena.snapshot buffer
          Arena.appendPair buffer 101 102
          Arena.appendPair buffer 103 104
          after <- Arena.snapshot buffer
          pure (V.toList before, V.toList after)
        expected = [0..prefix-1]
    unless (result == (Right (expected, expected ++ [101,102,103,104]) :: Either Arena.Bounds ([Int],[Int])))
      (fail "paired append growth or snapshot isolation differs")
  forM_ [minBound, minBound + 1, -9007199254740993, -1, 0, 1,
         9007199254740993, maxBound - 1, maxBound] $ \value ->
    forM_ [0,1,20,100] $ \zeros -> do
      let source = Char8.pack (show value ++ replicate zeros '0' ++ ".E-" ++ show zeros)
      unless (decodeIntegralReal source == Just value)
        (fail ("decimal rescaling changed exact integer: " ++ show source))
  forM_ [("1.0",1), ("9007199254740993.0",9007199254740993),
         ("9223372036854775807.",maxBound), ("-9223372036854775808.",minBound),
         ("12300.E-2",123), ("0.1E1",1), ("000001.2300E2",123),
         ("-0.E-99999999999999999999",0), ("0.E999999999999999999999",0)] $ \(source, expected) ->
    unless (decodeIntegralReal source == Just expected)
      (fail ("exact decimal integer conversion differs: " ++ show source))
  forM_ ["1.5", "9007199254740993.1", "9223372036854775808.",
         "-9223372036854775809.", "1.E99999999999999999999", "1.E-99999999999999999999",
         "1", ".1", "1.E", "1.e2", "1.0x", "1.0E+", "+.0"] $ \source ->
    unless (decodeIntegralReal source == Nothing)
      (fail ("non-integral, overflowing or malformed decimal accepted: " ++ show source))
  checkEventDecoder
  forM_ ["", "(1.,2.,3.)", "ABC A #1 $ * = ; < >", "/* comment */ ( 'x' .T. )", "\r\n(\t)\n"] $ \source -> do
    tape <- either (fail . show) pure (Scanner.scan source)
    forM_ (minBound : maxBound : [-1 .. Scanner.tokenCount tape]) $ \index ->
      forM_ [minBound .. maxBound] $ \byte ->
        unless (Scanner.tokenIsByte tape index byte ==
                (Scanner.tokenAt tape index == Just (Bytes.singleton byte)))
          (fail "single-byte token recognition differs from full token equality")
  packedTape <- either (fail . show) pure (Scanner.scan "((#1,#2),(#3,#4)) NEXT")
  (rows, nextRow) <- either (fail . show) pure
    (Typed.runDecoderAt (Typed.array (Typed.packedArray Typed.reference64)) packedTape 0)
  unless (sizeofSmallArray rows == 2 &&
      primArrayToList (indexSmallArray rows 0) == [1,2] &&
      primArrayToList (indexSmallArray rows 1) == [3,4] &&
      Scanner.tokenAt packedTape nextRow == Just "NEXT")
    (fail "nested packed reference arrays differ")
  forM_ [0,1,8,9,16,17,64] $ \count -> do
    tape <- either (fail . show) pure (Scanner.scan
      ("(" <> Bytes.intercalate "," (replicate count "(1.,-2.)") <> ")"))
    (values, end) <- either (fail . show) pure
      (Typed.runDecoderAt (Typed.array (Typed.packedArray Typed.real)) tape 0)
    unless (sizeofSmallArray values == count && end == Scanner.tokenCount tape &&
      all (\i -> primArrayToList (indexSmallArray values i) == [1,-2]) [0..count-1])
      (fail "nested typed aggregate growth differs")
  forM_ ["(#1,)", "(#1 #2)", "(#1,2)", "(#1"] $ \source -> do
    tape <- either (fail . show) pure (Scanner.scan source)
    case Typed.runDecoderAt (Typed.packedArray Typed.reference64) tape 0 of
      Left _ -> pure ()
      Right _ -> fail "packed reference aggregate accepted malformed input"
  noProgress <- either (fail . show) pure (Scanner.scan "(1)")
  case Typed.runDecoderAt (Typed.array (pure ())) noProgress 0 of
    Left _ -> pure ()
    Right _ -> fail "aggregate accepted a non-consuming element decoder"
  constructorTape <- either (fail . show) pure (Scanner.scan "SAMPLE('sample',(1.,2.,3.),#42,$) NEXT")
  let sample = Typed.symbol "SAMPLE" *> Typed.symbol "(" *>
        ((,,,) <$> Typed.text <* Typed.symbol "," <*> Typed.realArray <* Typed.symbol ","
          <*> Typed.reference64 <* Typed.symbol "," <*> Typed.optional Typed.integer64)
        <* Typed.symbol ")"
  ((label, coordinates, reference, missing), afterRecord) <-
    either (fail . show) pure (Typed.runDecoderAt sample constructorTape 0)
  unless (label == "sample" && primArrayToList coordinates == [1,2,3] && reference == 42
    && missing == Nothing && Scanner.tokenAt constructorTape afterRecord == Just "NEXT")
    (fail "typed constructor composition differs")
  forM_ [("1.25", 1.25), ("-2", -2), ("9007199254740993", 9007199254740992)] $ \(source, expected) -> do
    tape <- either (fail . show) pure (Scanner.scan source)
    unless (Typed.runDecoderAt Typed.real tape 0 == Right (expected, 1))
      (fail "typed REAL scalar differs")
  forM_ ["#0", "#9223372036854775808", "$", "42"] $ \source -> do
    tape <- either (fail . show) pure (Scanner.scan source)
    case Typed.runDecoderAt Typed.reference64 tape 0 of
      Left _ -> pure ()
      Right _ -> fail "typed reference accepted invalid or out-of-range value"
  absentTape <- either (fail . show) pure (Scanner.scan "$")
  unless (Typed.runDecoderAt (Typed.optional (error "omitted decoder evaluated" :: Typed.Decoder Int)) absentTape 0
      == Right (Nothing, 1)) (fail "optional decoder evaluated absent branch")
  numericTape <- either (fail . show) pure (Scanner.scan "(1.,-2,3.5E1,9007199254740993) NEXT")
  (numbers, next) <- either (fail . show) pure (NumericAggregate.realArrayAt numericTape 0)
  unless (primArrayToList numbers == [1,-2,35,9007199254740992] && Scanner.tokenAt numericTape next == Just "NEXT")
    (fail "packed REAL aggregate decoding or cursor differs")
  forM_ [0, 1, 3, 4, 5, 7, 8, 9, 16, 17, 32, 33, 4096] $ \count -> do
    tape <- either (fail . show) pure (Scanner.scan
      ("(" <> Bytes.intercalate "," (replicate count "1.25") <> ")"))
    (values, end) <- either (fail . show) pure (NumericAggregate.realArrayAt tape 0)
    unless (primArrayToList values == replicate count 1.25 && end == Scanner.tokenCount tape)
      (fail "packed REAL growth or empty aggregate differs")
  let doubleSnapshots = handleSTE id $ do
        buffer <- Arena.new
        _ <- Arena.append buffer (1.25 :: Double)
        before <- Arena.snapshot buffer
        _ <- Arena.append buffer 2.5
        after <- Arena.snapshot buffer
        pure (V.toList before, V.toList after)
  unless (doubleSnapshots == (Right ([1.25], [1.25,2.5]) :: Either Arena.Bounds ([Double],[Double])))
    (fail "typed buffer snapshot changed after append")
  forM_ ["(1.,)", "(1. 2.)", "((1.))", "(1.E+)", "(1."] $ \source -> do
    tape <- either (fail . show) pure (Scanner.scan source)
    case NumericAggregate.realArrayAt tape 0 of
      Left _ -> pure ()
      Right _ -> fail "accepted invalid packed REAL aggregate"
  let append value table = Table.appendWith value table (error "unexpected capacity") (,)
      (firstSlot, firstTable) = append (42 :: Int) Table.empty
      (secondSlot, secondTable) = append 42 firstTable
  unless (firstSlot == 0 && secondSlot == 1 &&
          toList (Table.freeze firstTable) == [42] &&
          toList (Table.freeze secondTable) == [42,42])
    (fail "occurrence table merged equal values or mutated an earlier version")
  checkScalar
  checkIncremental
  checkStructure
  checkDocument
  forM_ [minBound, 0, 10, maxBound] $ \page ->
    assert "code page bounds" (pageCharacter page 32 == Nothing)
  forM_ [minBound, 31, 127, maxBound] $ \payload ->
    assert "code page payload bounds" (pageCharacter 1 payload == Nothing)
  assert "assigned page position" (pageCharacter 2 33 == Just '\x0104')
  assert "unassigned page position" (pageCharacter 6 33 == Nothing)
  -- Exercise both sides of every growth boundary, including an empty arena.
  forM_ [0, 1, 3, 4, 5, 7, 8, 9, 15, 16, 17, 31, 32, 33, 1024, 4095, 4096, 4097, 8192, 8193, 12289] $ \count -> do
    let expected = take count (cycle [minBound, -1, 0, 1, maxBound :: Int])
        scoped = Arena.build $ \arena -> do
          _ <- traverse (Arena.append arena) expected
          pure ()
        result = handleSTE id $ do
          arena <- Arena.new
          indices <- traverse (Arena.append arena) expected
          before <- Arena.snapshot arena
          packedBefore <- Arena.snapshotPrim arena
          _ <- traverse (Arena.append arena) [42..74]
          after <- Arena.snapshot arena
          values <- traverse (Arena.at arena) [0 .. count - 1]
          pure (indices, V.toList before, primArrayToList packedBefore, V.toList after, values)
    assert "arena growth/snapshot/index law"
      (result == Right ([0 .. count - 1], expected, expected, expected ++ [42..74], expected))
    assert "scoped arena finalization" (fmap V.toList scoped == (Right expected :: Either Arena.Bounds [Int]))
    forM_ [-1, count, count + 1] $ \index -> do
      let resultAt = handleSTE id $ do
            arena <- Arena.new
            _ <- traverse (Arena.append arena) expected
            Arena.at arena index
      assert "arena bounds" (resultAt == Left (Arena.BadIndex index count))
  forM_ tokenExamples $ \(source, expected) -> do
    tape <- either (fail . show) pure (Scanner.scan source)
    assert "token count" (Scanner.tokenCount tape == length expected)
    assert "token boundaries"
      (traverse (Scanner.tokenAt tape) [0 .. length expected - 1] == Just expected)
    forM_ [-1, length expected, length expected + 1] $ \index ->
      assert "token bounds" (Scanner.tokenAt tape index == Nothing)
  forM_ [("A;", True), ("A\r\n;", True), ("A ;", False)
        ,("A/**/;", False), ("A\\N\\;", False), ("A", False), ("", False)] $ \(source, expected) -> do
    tape <- either (fail . show) pure (Scanner.scan source)
    assert "logical token adjacency" (Scanner.tokensAdjacent tape 0 == expected)
    forM_ [-1, Scanner.tokenCount tape, maxBound] $ \index ->
      assert "adjacency bounds" (not (Scanner.tokensAdjacent tape index))
  forM_ [("/*", Scanner.Unterminated 0), ("  'abc", Scanner.Unterminated 2)
        ,("\"abc", Scanner.Unterminated 0), ("?", Scanner.Unexpected 0 63)
        ,("/", Scanner.Unexpected 0 47), (" \r\n?", Scanner.Unexpected 3 63)
        ,("\n'abc", Scanner.Unterminated 1)] $ \(source, expected) ->
    case Scanner.scan source of
      Left diagnostic -> assert "scanner error location" (diagnostic == expected)
      Right _ -> fail "scanner accepted unterminated or unexpected input"
  -- An independent position map checks the rescan-based diagnostic mapping.
  -- Exhaust every zero-, one- and two-byte input, including physical controls,
  -- partial directives, quotes and all unexpected byte values.
  forM_ ([] : [[a] | a <- [0..255]] ++ [[a,b] | a <- [0..255], b <- [0..255]]) $ \bytes -> do
    let source = Bytes.pack bytes
        graphic = [(position, byte) | (position, byte) <- zip [0..] bytes, byte >= 32, byte /= 127]
        logical = Bytes.pack (map snd graphic)
        physical position = if position >= 0 && position < length graphic
          then Just (fst (graphic !! position)) else Nothing
        located diagnostic = case diagnostic of
          Scanner.Unterminated position -> Scanner.Unterminated <$> physical position
          Scanner.Unexpected position byte -> (`Scanner.Unexpected` byte) <$> physical position
    case (Scanner.scan logical, Scanner.scan source) of
      (Left logicalError, Left physicalError) -> do
        assert "exhaustive physical error mapping" (located logicalError == Just physicalError)
        let offset = case physicalError of
              Scanner.Unterminated position -> position
              Scanner.Unexpected position _ -> position
        assert "scanner error points inside source" (offset >= 0 && offset < Bytes.length source)
      (Right logicalTape, Right physicalTape) ->
        assert "physical controls preserve tokens"
          (Scanner.tokenCount logicalTape == Scanner.tokenCount physicalTape
           && traverse (Scanner.tokenAt logicalTape) [0 .. Scanner.tokenCount logicalTape - 1]
              == traverse (Scanner.tokenAt physicalTape) [0 .. Scanner.tokenCount physicalTape - 1])
      _ -> fail "physical controls changed scanner success/failure"
  putStrLn "65,793 exhaustive short byte inputs passed physical error-offset and token-preservation checks"
  putStrLn "internal laws passed: interning/exhaustion, growth, snapshot isolation, bounds, token boundaries, error locations"

assert :: String -> Bool -> IO ()
assert label condition = unless condition (fail label)

tokenExamples :: [(Bytes.ByteString, [Bytes.ByteString])]
tokenExamples =
  [("", []), (" \t\r\n/* a*b */", [])
  ,("#1=A('it''s',\"0ABC\",.T.,-1.2E+3,$,*);"
    ,["#1","=","A","(","'it''s'",",","\"0ABC\"",",",".T.",",","-1.2E+3",",","$",",","*",")",";"])
  ,("@2 !CUSTOM lower _NAME < > +1", ["@2","!CUSTOM","lower","_NAME","<",">","+1"])
  ,("/*comment*/A/*after*/", ["A"])
  ]
