{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.DeepSeq (force)
import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Data.ByteString as B
import qualified Data.Text as T
import qualified Data.Text.Read as T
import qualified Data.Vector.Storable as S
import qualified Data.Vector.Storable.Mutable as M
import Foreign.StablePtr
import Foreign.Storable (Storable)
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Float (castDoubleToWord64)
import GHC.Stats
import Stepladder.Core
import Stepladder.Geometry
import Stepladder.Geometry.Core
import qualified Stepladder.Geometry.Stream as Stream
import Stepladder.Reader
import System.Environment (getArgs)
import System.Exit (die)
import System.Mem (performMajorGC)
import System.IO (IOMode(ReadMode), withBinaryFile, hFlush, stdout)
import Text.Printf (printf)

data Counts = Counts !Int !Int !Int deriving (Eq, Show)
data Points = Points !(S.Vector Point1) !(S.Vector Point2) !(S.Vector Point3)

main :: IO ()
main = do
  enabled <- getRTSStatsEnabled
  unless enabled (die "Use +RTS -T")
  args <- getArgs
  case args of
    [path] -> runCore False path
    ["--stages", path] -> runCore True path
    ["--stream", path] -> runStream True path
    ["--stream-only", path] -> runStream False path
    _ -> die "step-point-storage [--stages|--stream|--stream-only] FILE.step +RTS -T"

runCore :: Bool -> FilePath -> IO ()
runCore stages path = do
  core <- measure "read + build Core" $ do
    source <- B.readFile path
    parsed <- either (die . show) pure (readCoreBytes source)
    evaluate (force parsed)
  if stages then runStages core else pure ()
  points@(Points one two three) <- measure "count + decode coordinate arrays" (extract core)
  printf "point counts by dimension: %d %d %d; coordinate payload: %d bytes\n"
    (S.length one) (S.length two) (S.length three)
    (8*S.length one + 16*S.length two + 24*S.length three)
  verify core points
  putStrLn "Every selected coordinate agrees bit-for-bit with Data.Text.Read.rational."
  putStrLn "Projection only: arrays retain each explicit CARTESIAN_POINT binding, not topology or entity IDs."

runStream :: Bool -> FilePath -> IO ()
runStream verifyOutput path = do
  points@(Points one two three) <- measure "stream + decode coordinate arrays" (extractStream path)
  printf "point counts by dimension: %d %d %d; coordinate payload: %d bytes\n"
    (S.length one) (S.length two) (S.length three)
    (8*S.length one + 16*S.length two + 24*S.length three)
  if verifyOutput then do
    putStrLn "Loading reference Core for verification outside the streaming measurement."
    hFlush stdout
    source <- B.readFile path
    core <- either (die . show) pure (readCoreBytes source)
    verify core points
    putStrLn "Every streamed coordinate agrees bit-for-bit with the Core-based independent numeric oracle."
  else putStrLn "Verification omitted for isolated load profiling; use --stream for the independent check."
  putStrLn "Projection only: output arrays do not retain entity IDs or other CAD entities."

extractStream :: FilePath -> IO Points
extractStream path = do
  one <- M.new 256
  two <- M.new 256
  three <- M.new 256
  result <- withBinaryFile path ReadMode $ Stream.foldCartesianPoints append
    (Counts 0 0 0, one, two, three)
  (Counts a b c, first, second, third) <- either (die . show) pure result
  -- Compact once at the end; do not retain the growth buffers' spare capacity.
  Points <$> S.freeze (M.slice 0 a first)
         <*> S.freeze (M.slice 0 b second)
         <*> S.freeze (M.slice 0 c third)
  where
    append (Counts a b c, one, two, three) _ coordinates = case coordinates of
      Stream.Coordinates1 point -> do
        grown <- appendAt one a point
        pure (Counts (a+1) b c, grown, two, three)
      Stream.Coordinates2 point -> do
        grown <- appendAt two b point
        pure (Counts a (b+1) c, one, grown, three)
      Stream.Coordinates3 point -> do
        grown <- appendAt three c point
        pure (Counts a b (c+1), one, two, grown)

appendAt :: Storable a => M.IOVector a -> Int -> a -> IO (M.IOVector a)
appendAt vector index value = do
  grown <- if index == M.length vector then M.grow vector (M.length vector) else pure vector
  M.write grown index value
  pure grown

-- Each diagnostic phase traverses the same already-loaded Core independently.
-- These are allocation deltas for nested workloads, not additive partitions.
runStages :: Core -> IO ()
runStages core = do
  measure "records only" (evaluate (foldCoreRecords (\n _ _ -> n+1) (0 :: Int) core)) >>= print
  measure "select + dimensions" (evaluate (countPoints core)) >>= print
  measure "select + inspect numeric spellings" (evaluate (inspectSpellings core)) >>= print
  measure "select + decode checksum" (evaluate (coordinateChecksum core)) >>= print

inspectSpellings :: Core -> Int
inspectSpellings core = foldCoreRecords inspect 0 core
  where
    inspect total _ record = case selected record of
      Nothing -> total
      Just value -> case viewCoreValue value of
        AggregateView fields ->
          let go !i !n
                | i == coreValuesLength fields = n
                | otherwise = case coreValueAt fields i of
                    Just child -> case viewCoreValue child of
                      RealView spelling -> go (i+1) (n + T.length spelling)
                      IntegerView _ -> go (i+1) n
                      _ -> error "coordinate is not numeric"
                    Nothing -> error "coordinate index out of bounds"
          in go 0 total
        _ -> error "coordinate aggregate missing"
{-# NOINLINE inspectSpellings #-}

coordinateChecksum :: Core -> Double
coordinateChecksum core = foldCoreRecords checksum 0 core
  where
    checksum total _ record = case selected record of
      Nothing -> total
      Just value -> total + case dimension value of
        1 -> case decodePoint1 value of
          Right (Point1 x) -> x
          Left failure -> error (show failure)
        2 -> case decodePoint2 value of
          Right (Point2 x y) -> x+y
          Left failure -> error (show failure)
        _ -> case decodePoint3 value of
          Right (Point3 x y z) -> x+y+z
          Left failure -> error (show failure)
{-# NOINLINE coordinateChecksum #-}

-- AP242 cartesian_point declares coordinates; representation_item contributes
-- the inherited name. The benchmark deliberately selects this entity type,
-- rather than claiming to be a schema-driven semantic loader.
selected :: CoreRecord -> Maybe CoreValue
selected record
  | not (coreRecordHasName "CARTESIAN_POINT" record) = Nothing
  | coreValuesLength fields /= expected = error "CARTESIAN_POINT attribute layout mismatch"
  | otherwise = coreValueAt fields (expected-1)
  where
    fields = coreRecordValues record
    expected = case coreRecordForm record of SimpleRecord -> 2; ComplexComponent -> 1
{-# INLINE selected #-}

dimension :: CoreValue -> Int
dimension value = case viewCoreValue value of
  AggregateView fields | let n = coreValuesLength fields, n >= 1 && n <= 3 -> coreValuesLength fields
  _ -> error "CARTESIAN_POINT has invalid coordinate dimension"

countPoints :: Core -> Counts
countPoints = foldCoreRecords count (Counts 0 0 0)
  where
    count counts@(Counts a b c) _ record = case selected record of
      Nothing -> counts
      Just value -> case dimension value of
        1 -> Counts (a+1) b c
        2 -> Counts a (b+1) c
        _ -> Counts a b (c+1)

extract :: Core -> IO Points
extract core = do
  let !(Counts a b c) = countPoints core
  one <- M.new a
  two <- M.new b
  three <- M.new c
  final <- foldCoreRecordsM (\counts@(Counts i j k) identifier record -> case selected record of
    Nothing -> pure counts
    Just value -> let decode :: Either CoordinateError a -> IO a
                      decode result = either (die . show . (,) identifier) pure result in
      case dimension value of
        1 -> do point <- decode (decodePoint1 value)
                M.write one i point
                pure (Counts (i+1) j k)
        2 -> do point <- decode (decodePoint2 value)
                M.write two j point
                pure (Counts i (j+1) k)
        _ -> do point <- decode (decodePoint3 value)
                M.write three k point
                pure (Counts i j (k+1))) (Counts 0 0 0) core
  unless (final == Counts a b c) (die "point extraction count changed")
  Points <$> S.unsafeFreeze one <*> S.unsafeFreeze two <*> S.unsafeFreeze three
{-# NOINLINE extract #-}

-- Independent decimal conversion and comparison outside the measured region.
-- Lists here are confined to the verification oracle.
verify :: Core -> Points -> IO ()
verify core (Points one two three) = do
  final <- foldCoreRecordsM (\counts@(Counts i j k) identifier record -> case selected record of
    Nothing -> pure counts
    Just value -> do
      let (actual, next) = case dimension value of
            1 -> let Point1 x = one S.! i in ([x], Counts (i+1) j k)
            2 -> let Point2 x y = two S.! j in ([x,y], Counts i (j+1) k)
            _ -> let Point3 x y z = three S.! k in ([x,y,z], Counts i j (k+1))
      expected <- case viewCoreValue value of
        AggregateView fields -> mapM (oracle fields) [0 .. coreValuesLength fields - 1]
        _ -> die "verification expected aggregate"
      unless (map castDoubleToWord64 actual == map castDoubleToWord64 expected)
        (die ("coordinate mismatch: " ++ show identifier))
      pure next) (Counts 0 0 0) core
  unless (final == Counts (S.length one) (S.length two) (S.length three))
    (die "verification did not consume every point")
  where
    oracle fields i = case coreValueAt fields i of
      Just value -> case viewCoreValue value of
        IntegerView integer -> pure (fromInteger integer)
        RealView spelling ->
          let text = T.replace ".E" ".0E" spelling
              normalized = if T.isSuffixOf "." text then text <> "0" else text
          in case T.signed T.rational normalized of
            Right (number, rest) | T.null rest -> pure number
            _ -> die "independent numeric reader rejected coordinate"
        _ -> die "verification expected number"
      Nothing -> die "verification coordinate out of bounds"

measure :: String -> IO a -> IO a
measure label action = do
  performMajorGC
  before <- getRTSStats
  begin <- getMonotonicTimeNSec
  result <- action
  end <- getMonotonicTimeNSec
  root <- newStablePtr result
  performMajorGC
  after <- getRTSStats
  printf "%s: %.6f seconds; %d allocated bytes; %d additional live bytes\n"
    label (fromIntegral (end-begin)/1e9 :: Double)
    (allocated_bytes after - allocated_bytes before)
    (toInteger (gcdetails_live_bytes (gc after)) - toInteger (gcdetails_live_bytes (gc before)))
  retained <- deRefStablePtr root
  freeStablePtr root
  pure retained
{-# NOINLINE measure #-}
