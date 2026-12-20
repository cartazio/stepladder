{-# LANGUAGE MagicHash, UnboxedTuples, UnboxedSums, OverloadedStrings #-}
module Main where

import Control.Monad (forM_, unless)
import Control.Monad.STE
import qualified Data.ByteString.Char8 as B
import Data.Primitive.MutVar
import Data.Primitive.PrimArray (primArrayToList)
import qualified Stepladder.Internal.EventDecoder as E
import qualified Stepladder.Internal.Structure as S
import Stepladder.Internal.Label

assert :: String -> Bool -> IO ()
assert label good = unless good (fail label)

main :: IO ()
main = do
  -- The direct-return parser and lifted adapters agree, including promotion.
  let spellings = [B.pack s | n <- [0..3], s <- sequence (replicate n "019x")]
        ++ ["9223372036854775807", "9223372036854775808", "0000000000000000000001"
           ,"999999999999999999999999999999999", "18446744073709551616x"]
      direct bytes = case decimalLabel# bytes of
        (# (# #) | | #) -> Nothing
        (# | small | #) -> Just (SmallLabel small)
        (# | | large #) -> Just (LargeLabel large)
      oracle bytes
        | B.null bytes || B.any (\c -> c < '0' || c > '9') bytes = Nothing
        | otherwise = Just (fromIntegerLabel (read (B.unpack bytes)))
  forM_ spellings $ \bytes ->
    assert ("label return " ++ show bytes)
      (direct bytes == oracle bytes && decimalLabel bytes == oracle bytes)

  -- Observe the effects after each supplied event, not merely the final value.
  -- No completion may happen before EndArguments; packed elements execute once.
  let traced = handleSTE id $ do
        logRoot <- newMutVar ([] :: [String])
        pending <- newMutVar Nothing
        answer <- newMutVar Nothing
        let mark label = modifyMutVar' logRoot (++ [label])
            decoder = E.arguments 2 $ do
              E.effect (mark "start")
              x <- E.real
              E.effect (mark "first")
              ys <- E.packedArray $ do
                E.effect (mark "element-start")
                y <- E.real
                E.effect (mark "element-end")
                pure y
              E.effect (mark "aggregate-end")
              pure (x, primArrayToList ys)
            waiting k = writeMutVar pending (Just k)
            completed value = mark "complete" >> writeMutVar answer (Just value)
            send event = do
              next <- readMutVar pending
              writeMutVar pending Nothing
              case next of
                Nothing -> throwSTE (E.Expected "suspension")
                Just k -> E.resume (# k, event #)
              readMutVar logRoot
        E.run decoder waiting completed
        initial <- readMutVar logRoot
        a <- send (S.Atom S.Root 0 "1." 0 2)
        b <- send (S.OpenAggregate S.Root 1)
        c <- send (S.Atom (S.AggregateAt S.Root 1) 0 "2." 0 2)
        d <- send (S.CloseAggregate S.Root 1 1)
        beforeEnd <- readMutVar answer
        e <- send (S.EndArguments 2)
        afterEnd <- readMutVar answer
        pure ([initial,a,b,c,d,e],beforeEnd,afterEnd)
      one = ["start","first"]
      two = one ++ ["element-start","element-end"]
      three = two ++ ["aggregate-end"]
  assert "state handoffs preserve event/effect order"
    (traced == Right ([["start"],one,one,two,three,three ++ ["complete"]], Nothing, Just (1,[2])))
  putStrLn "Label boundaries and event-by-event STE effect order passed"
