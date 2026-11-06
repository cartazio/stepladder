{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.Monad (unless)
import Data.List (sort)
import Data.Int (Int64)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Text.IO as Text
import qualified Data.ByteString as Bytes
import Stepladder
import Stepladder.Core
import Stepladder.Reader
import System.Environment (getArgs)
import Differential (checkExamples)

main :: IO ()
main = do
  checkExamples
  let samePayload = Record "CARTESIAN_POINT" [StringValue "", Aggregate [RealValue "0.", RealValue "0.", RealValue "0."]] :| []
      document = StepFile [] (DataSection Nothing
        [Entity (EntityId 1) samePayload, Entity (EntityId 2) samePayload
        ,Entity (EntityId 3) (Record "LINK" [Reference (EntityId 1)] :| [])
        ,Entity (EntityId 4) (Record "LINK" [Reference (EntityId 2)] :| [])] :| [])
  core <- either (fail . show) pure (share document)
  unless (expand core == document) (fail "expansion law failed")
  unless (storedComplexPayloads (coreStats core) == 0) (fail "singleton component lists entered intern table")
  unless (sort (map sort (payloadClasses core)) == [[EntityId 1,EntityId 2],[EntityId 3],[EntityId 4]])
    (fail "identity/payload partition incorrect")
  unless (distinctValues (coreStats core) == 1) (fail "only the nonempty aggregate should enter the value table")
  let mixed = StepFile [] (DataSection Nothing
        [Entity (EntityId 1) (Record "A" [] :| []), Entity (EntityId 2) (Record "A" [] :| [])
        ,Entity (EntityId 3) (Record "A" [] :| [Record "B" []])
        ,Entity (EntityId 4) (Record "A" [] :| [Record "B" []])
        ,Entity (EntityId 5) (Record "B" [] :| [])] :| [])
  mixedCore <- either (fail . show) pure (share mixed)
  unless (expand mixedCore == mixed) (fail "direct/complex binding expansion changed meaning")
  unless (storedComplexPayloads (coreStats mixedCore) == 1) (fail "complex component lists not shared")
  unless (sort (map sort (payloadClasses mixedCore)) == [[EntityId 1,EntityId 2],[EntityId 3,EntityId 4],[EntityId 5]])
    (fail "direct record and complex payload handles collided")
  let lower = toInteger (minBound :: Int64)
      upper = toInteger (maxBound :: Int64)
      inlineValues = map IntegerValue [lower, -1, 0, upper]
        ++ map (Reference . EntityId) [1, upper]
        ++ [Enumeration "T", Omitted, Derived, Aggregate []]
      withValues parameters = StepFile [] (DataSection Nothing
        [Entity (EntityId 1) (Record "INLINE" parameters :| [])] :| [])
      inlineDocument = withValues inlineValues
      largeDocument = withValues (map IntegerValue [lower-1, upper+1] ++ [Reference (EntityId (upper+1))])
  inlineCore <- either (fail . show) pure (share inlineDocument)
  unless (expand inlineCore == inlineDocument) (fail "inline scalar changed meaning")
  unless (distinctValues (coreStats inlineCore) == 0) (fail "small values entered intern table")
  largeCore <- either (fail . show) pure (share largeDocument)
  unless (expand largeCore == largeDocument) (fail "large scalar lost precision")
  unless (distinctValues (coreStats largeCore) == 3) (fail "large scalar fallback missing")
  let shortText = ["", "12345678", "\NULa\NUL", "éééé", "😀😀"]
      shortDocument = withValues (map StringValue shortText
        ++ [RealValue "1.234567", BinaryValue "0ABCDEF0", Enumeration "ABCDEFGH"])
      longDocument = withValues [StringValue "123456789", StringValue "😀😀a"
        , RealValue "1.2345678", BinaryValue "0ABCDEF00", Enumeration "ABCDEFGHI"]
  shortCore <- either (fail . show) pure (share shortDocument)
  unless (expand shortCore == shortDocument) (fail "short UTF-8/text payload changed")
  unless (distinctValues (coreStats shortCore) == 0 && distinctNames (coreStats shortCore) == 0)
    (fail "short text or names entered intern tables")
  longCore <- either (fail . show) pure (share longDocument)
  unless (expand longCore == longDocument) (fail "long text fallback changed")
  unless (distinctValues (coreStats longCore) == 4 && distinctNames (coreStats longCore) == 1)
    (fail "long text/name fallback missing")
  emptyBuilder <- either (fail . show) pure (beginCore [] Nothing)
  firstBatch <- either (fail . show) pure (appendEntities (take 2 (entities document)) emptyBuilder)
  complete <- either (fail . show) pure (appendEntities (drop 2 (entities document)) firstBatch)
  unless (expand (freezeCore complete) == document) (fail "batch partition changed meaning")
  unless (entityBindings (coreStats (freezeCore firstBatch)) == 2) (fail "later batch changed earlier builder")
  unless (entityBindings (coreStats (freezeCore emptyBuilder)) == 0) (fail "append mutated empty builder")
  arguments <- getArgs
  let paths = if null arguments
        then ["test/corpus/boxy.stp", "test/corpus/moon-buggy.stp", "test/corpus/voron-bambu.step", "test/corpus/voron-manta.step"]
        else arguments
  mapM_ checkFile paths
  putStrLn "core laws passed: expansion, distinct entity identity, shared payloads, reference-sensitive equality"
  where
    checkFile path = do
      input <- Text.readFile path
      document <- either (fail . show) pure (parseStep path input)
      source <- Bytes.readFile path
      candidate <- either (fail . show) pure (readStepBytes source)
      unless (candidate == document) (fail (path ++ ": reader mismatch"))
      core <- either (fail . show) pure (readCoreBytes source)
      unless (expand core == document) (fail (path ++ ": expansion law failed"))
      putStrLn (path ++ ": " ++ show (coreStats core))
