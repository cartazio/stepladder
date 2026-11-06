{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (forM_, unless)
import Control.Monad.STE
import qualified Data.ByteString as Bytes
import Data.Primitive.PrimArray (primArrayToList)
import qualified Stepladder.Internal.Arena as Arena
import qualified Stepladder.Internal.Scanner as Scanner
import qualified Stepladder.Internal.Pool as Pool

main :: IO ()
main = do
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
  -- Exercise both sides of every growth boundary, including an empty arena.
  forM_ [0, 1, 15, 16, 17, 31, 32, 33, 1024] $ \count -> do
    let expected = take count (cycle [minBound, -1, 0, 1, maxBound :: Int])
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
  forM_ [("/*", Scanner.Unterminated 0), ("  'abc", Scanner.Unterminated 2)
        ,("\"abc", Scanner.Unterminated 0), ("?", Scanner.Unexpected 0 63)
        ,("/", Scanner.Unexpected 0 47)] $ \(source, expected) ->
    case Scanner.scan source of
      Left diagnostic -> assert "scanner error location" (diagnostic == expected)
      Right _ -> fail "scanner accepted unterminated or unexpected input"
  putStrLn "internal laws passed: interning/exhaustion, growth, snapshot isolation, bounds, token boundaries, error locations"

assert :: String -> Bool -> IO ()
assert label condition = unless condition (fail label)

tokenExamples :: [(Bytes.ByteString, [Bytes.ByteString])]
tokenExamples =
  [("", []), (" \t\r\n/* a*b */", [])
  ,("#1=A('it''s',\"0ABC\",.T.,-1.2E+3,$,*);"
    ,["#1","=","A","(","'it''s'",",","\"0ABC\"",",",".T",".",",","-1.2E+3",",","$",",","*",")",";"])
  ,("@2 !CUSTOM lower _NAME < > +1", ["@2","!CUSTOM","lower","_NAME","<",">","+1"])
  ,("/*comment*/A/*after*/", ["A"])
  ]
