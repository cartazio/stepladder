{-# LANGUAGE RankNTypes #-}
-- Author: Carter Schonwald
-- Compile-only witness: a rank-2 region token does not by itself prevent
-- a lifted IO action from capturing region-local mutable state.
module ScopeEscape where

import Control.Monad.STE (STE)
import Data.Primitive.MutVar (newMutVar, readMutVar)

type Step s = forall a. STE String s a -> IO a

escape :: ((forall s. Step s -> IO (IO Int)) -> IO (IO Int))
       -> IO (IO Int)
escape withScope = withScope $ \step -> do
  cell <- step (newMutVar (42 :: Int))
  pure (step (readMutVar cell))
