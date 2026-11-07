{-# LANGUAGE RankNTypes #-}
{-# LANGUAGE ScopedTypeVariables #-}
-- Author: Carter Schonwald
module CPSStateLaws (checkCPSState) where

import Control.Monad (forM_, unless)
import Control.Monad.Fix (mfix)
import Control.Exception (SomeException, evaluate, try)
import Control.Monad.STE (STE, handleSTE, throwSTE)
import Control.Monad.Trans.Class (lift)
import qualified Control.Monad.Trans.State.Strict as Reference
import Data.Primitive.PrimArray
import qualified Stepladder.Internal.CPSState as C

data Op = Add Int | Read | Reject deriving Show

program :: [Op] -> C.StateC Int (STE String s) [Int]
program [] = pure []
program (op:rest) = case op of
  Add n -> C.modify' (+n) >> program rest
  Read -> (:) <$> C.get <*> program rest
  Reject -> lift (throwSTE "rejected")

reference :: [Op] -> Reference.StateT Int (STE String s) [Int]
reference [] = pure []
reference (op:rest) = case op of
  Add n -> Reference.modify' (+n) >> reference rest
  Read -> (:) <$> Reference.get <*> reference rest
  Reject -> lift (throwSTE "rejected")

observe :: Int -> (forall s. C.StateC Int (STE String s) a) -> Either String (a, Int)
observe initial action = handleSTE id (C.runStateC action initial (\value final -> pure (value, final)))

checkCPSState :: IO ()
checkCPSState = do
  let scripts = concat [sequence (replicate n [Add (-1), Add 2, Read, Reject]) | n <- [0..5]]
  forM_ scripts $ \ops -> forM_ [-2,0,3] $ \initial -> do
    let expected = handleSTE id (Reference.runStateT (reference ops) initial)
    assert "CPS state agrees with StateT over STE" (observe initial (program ops) == expected)
    assert "CPS state right identity" (observe initial (program ops >>= pure) == expected)
    assert "CPS state associativity"
      (observe initial ((program ops >>= next) >>= finish) ==
       observe initial (program ops >>= (\values -> next values >>= finish)))
  assert "STE abort skips success continuation"
    (handleSTE id (C.runStateC (lift (throwSTE "stop")) (0 :: Int)
      (\() _ -> error "entered success")) == (Left "stop" :: Either String ()))
  -- The installed STE has MonadFix. Abortive exit, not absence of mfix,
  -- prevents later writes to storage returned through the abort payload.
  assert "STE supports a lazy result knot"
    (fmap (take 4) (handleSTE id (mfix (\xs -> pure (7 : xs)))) ==
      (Right [7,7,7,7] :: Either String [Int]))
  forM_ [minBound, -1, 0, 1, maxBound :: Int] $ \value -> do
    let aborted = handleSTE id $ do
          buffer <- newPrimArray 1
          writePrimArray buffer 0 value
          frozen <- unsafeFreezePrimArray buffer
          throwSTE frozen
          writePrimArray buffer 0 (complementValue value)
    case aborted of
      Left frozen -> assert "freeze then abort excludes subsequent mutation"
        (primArrayToList frozen == [value])
      Right () -> fail "abort entered remaining writes"
  assert "ordinary discarded values remain lazy"
    (observe 0 (pure (error "forced result") >> pure ()) == Right ((),0))
  assert "continuation observes final state"
    (handleSTE id (C.runStateC (C.modify' (+3) >> C.get) (4 :: Int)
      (\value final -> pure (value + final))) == (Right 14 :: Either String Int))
  mustThrow "state update is strict before abort"
    (observe 0 (C.put (error "state thunk") >> lift (throwSTE "stop") ::
      C.StateC Int (STE String s) ()))
  mustThrow "primitive final state is strict even when the observer ignores it"
    (handleSTE id (C.runStateC
      (C.StateC $ \_ success -> success () (error "primitive state thunk" :: Int))
      0 (\() _ -> pure ())) :: Either String ())
  putStrLn "CPS state over STE: reference equivalence, composition and abort passed"
  where
    complementValue value = if value == 0 then 1 else 0
    next values = C.modify' (+ length values) >> pure (reverse values)
    finish values = (values,) <$> C.get
    assert label condition = unless condition (fail label)
    mustThrow :: String -> a -> IO ()
    mustThrow label value = do
      result <- try (evaluate value)
      case result of
        Left (_ :: SomeException) -> pure ()
        Right _ -> fail label
