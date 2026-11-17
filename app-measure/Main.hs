{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (unless)
import qualified Data.ByteString as Bytes
import Data.Foldable (toList)
import qualified Stepladder.Model.Schema as Schema
import qualified Stepladder.Model.Codec as Codec
import qualified Stepladder.Model.Component as Component
import qualified Stepladder.Types as Raw
import qualified Data.Map.Strict as Map
import qualified Data.Text as Text
import qualified Stepladder.Model.Recovery as Recovery
import qualified Data.ByteString.Builder as Builder
import qualified Data.ByteString.Lazy as Lazy
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Stats
import System.Directory (doesPathExist, getFileSize)
import System.Environment (getArgs)
import System.IO (IOMode(..), BufferMode(..), hSetBuffering, stdout, withBinaryFile)
import System.Mem (performGC)
import Stepladder.Edition (Edition(..))
import qualified Stepladder.Schema as Model
import qualified Stepladder.Model.Instances as Instances

load :: Edition -> FilePath -> IO Model.Model
load edition path = withBinaryFile path ReadMode $ \handle -> do
  bytes <- Lazy.hGetContents handle
  model <- either (fail . show) pure (Model.readCompleteChunks edition (Lazy.toChunks bytes))
  _ <- evaluate (Instances.recordCount (snd model))
  pure model

measure :: String -> IO a -> IO a
measure label action = do
  performGC
  before <- getRTSStats
  start <- getMonotonicTimeNSec
  !value <- action
  stop <- getMonotonicTimeNSec
  performGC
  after <- getRTSStats
  putStrLn (label ++ "_seconds=" ++ show (fromIntegral (stop - start) / 1e9 :: Double))
  putStrLn (label ++ "_allocated_bytes=" ++ show (allocated_bytes after - allocated_bytes before))
  putStrLn (label ++ "_live_bytes_after_gc=" ++ show (gcdetails_live_bytes (gc after)))
  pure value

main :: IO ()
main = do
  hSetBuffering stdout LineBuffering
  enabled <- getRTSStatsEnabled
  unless enabled (fail "enable RTS counters with +RTS -T -s")
  arguments <- getArgs
  case arguments of
    [flavor,"--recover",input,output] -> do
      edition <- parseEdition flavor
      recoveryRoundtrip edition input output
    [flavor,"--load-only",input] -> do
      edition <- parseEdition flavor
      size <- getFileSize input
      putStrLn ("input_bytes=" ++ show size)
      model <- measure "load" (load edition input)
      putStrLn ("accepted_entities=" ++ show (Instances.recordCount (snd model)))
      putStrLn "decode_rejected_entities=0"
      stats <- getRTSStats
      putStrLn ("max_live_bytes=" ++ show (max_live_bytes stats))
      putStrLn ("peak_heap_to_input_ratio=" ++ show
        (fromIntegral (max_live_bytes stats) / fromIntegral size :: Double))
    [flavor,input,output] -> do
      edition <- parseEdition flavor
      exists <- doesPathExist output
      unless (not exists) (fail "output must be a new file")
      model <- measure "load" (load edition input)
      let count = Instances.recordCount (snd model)
      putStrLn ("accepted_entities=" ++ show count)
      putStrLn "decode_rejected_entities=0"
      measure "save" $ do
        encoded <- either fail pure (Model.encode edition model)
        withBinaryFile output WriteMode $ \handle -> Builder.hPutBuilder handle encoded
      restored <- measure "reread" (load edition output)
      unless (Instances.recordCount (snd restored) == count) (fail "reread entity count differs")
      encoded <- either fail pure (Model.encode edition restored)
      actual <- Lazy.readFile output
      unless (Builder.toLazyByteString encoded == actual) (fail "canonical reread/write differs")
      putStrLn "verification=canonical-reread-write-equal"
    _ -> fail "usage: stepladder-measure EDITION --load-only INPUT | EDITION INPUT NEW_OUTPUT | EDITION --recover INPUT NEW_OUTPUT; +RTS -T -s"

parseEdition :: String -> IO Edition
parseEdition "AP203" = pure AP203
parseEdition "AP214" = pure AP214
parseEdition "AP242" = pure AP242
parseEdition _ = fail "edition must be AP203, AP214, or AP242"

-- Exercise the existing tolerant library API on complete real models. Force
-- every entry before stopping the load timer; retain and compare rejected data.
loadRecovered :: Edition -> FilePath -> IO Model.RecoveredModel
loadRecovered edition path = do
  bytes <- Bytes.readFile path
  let context = Recovery.Context (Text.pack path) (Text.pack (show edition))
  model <- either (fail . show) pure (Model.readBytesRecovering context edition bytes)
  _ <- evaluate (recoveryCounts model)
  pure model

recoveryCounts :: Recovery.Model a -> (Int, Int)
recoveryCounts (Recovery.Model _ _ _ sections) =
  foldl' countSection (0,0) sections
  where
    countSection counts (Recovery.Section _ entries) = Map.foldl' countEntries counts entries
    countEntries counts entries = foldl' count counts entries
    count (!accepted,!rejected) entry = case entry of
      Recovery.Accepted _ -> let !n = accepted + 1 in (n,rejected)
      Recovery.Rejected _ _ -> let !n = rejected + 1 in (accepted,n)

rejectedEntries :: Recovery.Model a -> [(Int, Raw.EntityId, Int, Raw.Entity)]
rejectedEntries model =
  [(sectionIndex,identity,occurrence,raw)
  | (sectionIndex,Recovery.Section _ entries) <- zip [0::Int ..] (toList (Recovery.sections model))
  , (identity,occurrences) <- Map.toAscList entries
  , (occurrence,Recovery.Rejected raw _) <- zip [0::Int ..] (toList occurrences)]

reportRecovery :: Model.RecoveredModel -> IO ()
reportRecovery model = do
  let (accepted,rejected) = recoveryCounts model
  putStrLn ("accepted_entities=" ++ show accepted)
  putStrLn ("decode_rejected_entities=" ++ show rejected)
  mapM_ (putStrLn . ("header_diagnostic=" ++) . show) (Recovery.headerDiagnostics model)
  mapM_ reportSection (zip [0::Int ..] (toList (Recovery.sections model)))
  where
    reportSection (sectionIndex,Recovery.Section _ entries) =
      mapM_ (reportEntries sectionIndex) (Map.toAscList entries)
    reportEntries sectionIndex (identity,entries) =
      mapM_ (reportEntry sectionIndex identity) (zip [0::Int ..] (toList entries))
    reportEntry _ _ (_,Recovery.Accepted _) = pure ()
    reportEntry sectionIndex identity (occurrence,Recovery.Rejected raw diagnostics) = do
      putStrLn ("rejected_entity=" ++ show (sectionIndex,identity,occurrence,raw))
      mapM_ (putStrLn . ("diagnostic=" ++) . show) diagnostics

recoveryRoundtrip :: Edition -> FilePath -> FilePath -> IO ()
recoveryRoundtrip edition input output = do
  exists <- doesPathExist output
  unless (not exists) (fail "output must be a new file")
  size <- getFileSize input
  putStrLn ("input_bytes=" ++ show size)
  model <- measure "recovery_load" (loadRecovered edition input)
  reportRecovery model
  loadedStats <- getRTSStats
  putStrLn ("load_max_live_bytes=" ++ show (max_live_bytes loadedStats))
  putStrLn ("load_peak_heap_to_input_ratio=" ++ show
    (fromIntegral (max_live_bytes loadedStats) / fromIntegral size :: Double))
  measure "recovery_save" $ do
    encoded <- case Model.encodeRecovered edition model of
      Right builder -> pure builder
      Left message -> do
        let failures = encodingFailures edition model
        mapM_ (putStrLn . ("encoding_failure=" ++) . show) (take 20 failures)
        putStrLn ("encoding_failure_counts=" ++ show
          (Map.fromListWith (+) [((name,reason),1::Int) | (_,name,reason) <- failures]))
        fail message
    withBinaryFile output WriteMode $ \handle -> Builder.hPutBuilder handle encoded
  restored <- measure "recovery_reread" (loadRecovered edition output)
  unless (recoveryCounts restored == recoveryCounts model) (fail "reread accepted/rejected counts differ")
  unless (rejectedEntries restored == rejectedEntries model) (fail "reread rejected entities differ")
  encoded <- either fail pure (Model.encodeRecovered edition restored)
  actual <- Lazy.readFile output
  unless (Builder.toLazyByteString encoded == actual) (fail "canonical recovery reread/write differs")
  putStrLn "verification=canonical-reread-write-equal;rejected-entities-preserved"

encodingFailures :: Edition -> Model.RecoveredModel -> [(Raw.EntityId, Bytes.ByteString, String)]
encodingFailures edition model =
  [(identity,name,reason)
  | Recovery.Section _ entries <- toList (Recovery.sections model)
  , (identity,occurrences) <- Map.toAscList entries
  , Recovery.Accepted entity <- toList occurrences
  , (name,reason) <- failures entity]
  where
    schema = Model.schema edition
    failures (Schema.Simple tag value) =
      [(Codec.declarationName tag,reason) | Left reason <- [Schema.writeEntity schema tag value]]
    failures (Schema.External components) =
      [(Codec.declarationName tag,reason)
      | Component.Component tag value <- toList components
      , Left reason <- [Schema.writeComponent schema tag value]]
