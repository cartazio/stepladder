{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (foldM, forM_, unless)
import qualified Data.Map.Strict as Map
import Control.Monad.STE
import qualified Data.ByteString as Bytes
import Data.Primitive.PrimArray (primArrayToList)
import qualified Stepladder.Internal.Arena as Arena
import qualified Stepladder.Internal.Scanner as Scanner
import qualified Stepladder.Internal.Pool as Pool
import Stepladder.Internal.CodePage (pageCharacter)
import IncrementalLaws (checkIncremental)
import StructureLaws (checkStructure)
import DocumentLaws (checkDocument)

main :: IO ()
main = do
  checkIncremental
  checkStructure
  checkDocument
  forM_ [minBound, 0, 10, maxBound] $ \page ->
    assert "code page bounds" (pageCharacter page 32 == Nothing)
  forM_ [minBound, 31, 127, maxBound] $ \payload ->
    assert "code page payload bounds" (pageCharacter 1 payload == Nothing)
  assert "assigned page position" (pageCharacter 2 33 == Just '\x0104')
  assert "unassigned page position" (pageCharacter 6 33 == Nothing)
  let empty = Pool.emptyPoolWithCapacity 2 :: Pool.Pool String
  (firstId, first) <- either (fail . show) pure (Pool.intern "first" empty)
  (secondId, full) <- either (fail . show) pure (Pool.intern "second" first)
  (reusedId, reused) <- either (fail . show) pure (Pool.intern "first" full)
  assert "dense stable handles" (firstId == 0 && secondId == 1 && reusedId == firstId)
  assert "pool persistence" (Pool.poolEntries empty == [] && Pool.poolEntries first == ["first"])
  assert "full pool reuses existing keys" (Pool.poolEntries reused == ["first", "second"])
  case Pool.intern "third" full of
    Left diagnostic -> assert "pool exhaustion" (diagnostic == Pool.TableCapacityExceeded)
    Right _ -> fail "pool exceeded capacity"
  (stillPresent, unchanged) <- either (fail . show) pure (Pool.intern "second" full)
  assert "failed insertion preserves pool" (stillPresent == secondId && Pool.poolEntries unchanged == ["first", "second"])
  forM_ [0, -1] $ \capacity -> case Pool.intern ("first" :: String) (Pool.emptyPoolWithCapacity capacity) of
    Left diagnostic -> assert "nonpositive capacity" (diagnostic == Pool.TableCapacityExceeded)
    Right _ -> fail "nonpositive capacity accepted an entry"
  (defaultId, defaultPool) <- either (fail . show) pure (Pool.intern ("first" :: String) Pool.emptyPool)
  assert "production capacity" (defaultId == 0 && Pool.poolEntries defaultPool == ["first"])
  -- Long ascending, descending and permuted insertion paths exercise both
  -- balancing directions. Reusing all keys must preserve their first IDs.
  forM_ [[0..4095], reverse [0..4095], [i * 4051 `mod` 4096 | i <- [0..4095]]] $ \order -> do
    let expected = Map.fromList (zip (order :: [Int]) [0..])
        add pool key = do
          (identifier, updated) <- either (fail . show) pure (Pool.intern key pool)
          assert "bulk dense identity" (Map.lookup key expected == Just identifier)
          pure updated
    fullPool <- foldM add (Pool.emptyPoolWithCapacity 4096) order
    repeated <- foldM add fullPool [0..4095]
    assert "bulk pool order and persistence"
      (Pool.poolEntries fullPool == order && Pool.poolEntries repeated == order)
    case Pool.intern 4096 repeated of
      Left Pool.TableCapacityExceeded -> pure ()
      Right _ -> fail "bulk pool exceeded capacity"
  -- Exercise both sides of every growth boundary, including an empty arena.
  forM_ [0, 1, 15, 16, 17, 31, 32, 33, 1024] $ \count -> do
    let expected = take count (cycle [minBound, -1, 0, 1, maxBound :: Int])
        scoped = Arena.build $ \arena -> do
          _ <- traverse (Arena.append arena) expected
          pure ()
        result = handleSTE id $ do
          arena <- Arena.new
          indices <- traverse (Arena.append arena) expected
          before <- Arena.snapshot arena
          _ <- traverse (Arena.append arena) [42..74]
          after <- Arena.snapshot arena
          values <- traverse (Arena.at arena) [0 .. count - 1]
          pure (indices, primArrayToList before, primArrayToList after, values)
    assert "arena growth/snapshot/index law"
      (result == Right ([0 .. count - 1], expected, expected ++ [42..74], expected))
    assert "scoped arena finalization" (fmap primArrayToList scoped == (Right expected :: Either Arena.Bounds [Int]))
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
