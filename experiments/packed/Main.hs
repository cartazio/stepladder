module Main (main) where

import qualified Arena as A
import Control.Monad (forM_, unless, void)
import Control.Monad.STE
import Data.Primitive.PrimArray

main :: IO ()
main = do
  let success = handleSTE id $ do
        a <- A.new
        forM_ [0..4095] (void . A.append a)
        frozen <- A.snapshot a
        _ <- A.append a 4096
        first <- A.at a 0
        lastValue <- A.at a 4096
        pure (primArrayToList frozen, first, lastValue)
  unless (success == Right ([0..4095], 0, 4096)) (fail "growth/snapshot mismatch")
  let failure = handleSTE id $ do
        a <- A.new
        _ <- A.append a 42
        _ <- A.at a 1
        -- Must never execute after typed abort.
        pure (error "abort continued" :: Int)
  unless (failure == Left (A.BadIndex 1 1)) (fail "abort mismatch")
  let negative = handleSTE id $ A.new >>= (`A.at` (-1))
  unless (negative == Left (A.BadIndex (-1) 0)) (fail "negative index mismatch")
  putStrLn "STE packed arena: growth, frozen snapshot, lookup and typed abort passed"
