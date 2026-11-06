{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE OverloadedStrings #-}
module Main (main) where

import Control.Exception (evaluate)
import Control.Monad (unless, void)
import Control.Monad.ST (runST)
import qualified Data.ByteString.Char8 as B
import Data.Primitive.PrimArray
import qualified Data.Text as T
import qualified Data.Text.Encoding as T
import qualified Data.Text.Read as T
import Foreign.StablePtr (newStablePtr, freeStablePtr, deRefStablePtr)
import GHC.Clock (getMonotonicTimeNSec)
import GHC.Float (castDoubleToWord64)
import GHC.Stats
import Stepladder.Internal.Decimal (decodeReal)
import qualified Stepladder.Internal.Arena as Arena
import Stepladder.Internal.Scanner
import System.Environment (getArgs)
import System.Exit (die)
import System.Mem (performMajorGC)
import Text.Printf (printf)

main :: IO ()
main = do
  enabled <- getRTSStatsEnabled
  unless enabled (die "Use +RTS -T")
  args <- getArgs
  path <- case args of [path] -> pure path; _ -> die "numeric-probe FILE.step +RTS -T"
  source <- B.readFile path
  tape <- either (die . show) pure (scan source)
  indices <- either die pure $ Arena.build $ \arena ->
    let go !i
          | i == tokenCount tape = pure ()
          | otherwise = do
              let token = at tape i
              if isReal token then void (Arena.append arena i) else pure ()
              go (i+1)
    in go 0
  let !count = sizeofPrimArray indices
      token i = at tape (indexPrimArray indices i)
      stats !i !bytes !fast
        | i == count = (bytes, fast)
        | otherwise = stats (i+1) (bytes + B.length (token i))
            (fast + fromEnum (fastEligible (token i)))
      (!byteCount, !fastCount) = stats 0 0 0
  printf "REAL tokens: %d; token bytes: %d; fast-path eligible: %d (%.3f%%)\n"
    count byteCount fastCount (100 * fromIntegral fastCount / fromIntegral count :: Double)
  values <- measure "decode into packed array" $ evaluate $ runST $ do
    output <- newPrimArray count
    let go !i
          | i == count = unsafeFreezePrimArray output
          | otherwise = case decodeReal (token i) of
              Left err -> error (show (i, token i, err))
              Right value -> writePrimArray output i value >> go (i+1)
    go 0
  printf "packed payload: %d bytes\n" (8 * sizeofPrimArray values)
  -- Independent text-library rational reader; normalization is only for its
  -- non-STEP decimal grammar. Verification is outside the measured stage.
  let verify !i
        | i == count = pure ()
        | otherwise = do
            let text = T.replace ".E" ".0E" (T.decodeUtf8 (token i))
                normalized = if T.isSuffixOf "." text then text <> "0" else text
            case T.signed T.rational normalized of
              Right (value, rest)
                | T.null rest && castDoubleToWord64 value == castDoubleToWord64 (indexPrimArray values i) -> verify (i+1)
              result -> die ("numeric mismatch: " ++ show (i, token i, result))
  verify 0
  putStrLn "Every decoded REAL agrees bit-for-bit with Data.Text.Read.rational."

at :: TokenTape -> Int -> B.ByteString
at tape index = case tokenAt tape index of
  Just token -> token
  Nothing -> error "numeric-probe token index out of bounds"

isReal :: B.ByteString -> Bool
isReal token = case B.uncons token of
  Just (first, _) -> (first == '+' || first == '-' || first >= '0' && first <= '9') && B.elem '.' token
  Nothing -> False

fastEligible :: B.ByteString -> Bool
fastEligible token = coefficient <= 9007199254740992 && power >= -22 && power <= 22
  where
    (mantissa, suffix) = B.break (== 'E') (B.dropWhile (\c -> c == '-' || c == '+') token)
    (_, fraction) = B.break (== '.') mantissa
    coefficient = B.foldl' (\n c -> if c == '.' then n else n*10 + toInteger (fromEnum c - 48)) 0 mantissa
    explicit = if B.null suffix then 0 else case B.readInteger (B.drop 1 suffix) of
      Just (n, rest) | B.null rest -> n
      _ -> error "bad exponent in numeric corpus"
    power = explicit - toInteger (B.length fraction - 1)

measure :: String -> IO (PrimArray Double) -> IO (PrimArray Double)
measure label action = do
  performMajorGC
  before <- getRTSStats
  begin <- getMonotonicTimeNSec
  result <- action
  end <- getMonotonicTimeNSec
  root <- newStablePtr result
  performMajorGC
  after <- getRTSStats
  printf "%s: %.6f seconds; %d allocated bytes\n" label
    (fromIntegral (end-begin) / 1e9 :: Double)
    (allocated_bytes after - allocated_bytes before)
  retained <- deRefStablePtr root
  freeStablePtr root
  pure retained
