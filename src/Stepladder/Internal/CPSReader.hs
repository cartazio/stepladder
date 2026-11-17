{-# LANGUAGE RankNTypes #-}
-- Author: Carter Schonwald
module Stepladder.Internal.CPSReader (ReaderC(..), runReaderC, ask, local) where
import Control.Monad.Trans.Class (MonadTrans(..))

newtype ReaderC env m a = ReaderC (forall r. env -> (a -> m r) -> m r)

runReaderC :: ReaderC env m a -> env -> (a -> m r) -> m r
runReaderC (ReaderC action) = action

instance Functor (ReaderC env m) where
  fmap f (ReaderC action) = ReaderC $ \env success -> action env (success . f)
instance Applicative (ReaderC env m) where
  pure value = ReaderC $ \_ success -> success value
  ReaderC function <*> ReaderC argument = ReaderC $ \env success ->
    function env $ \f -> argument env (success . f)
instance Monad (ReaderC env m) where
  ReaderC action >>= next = ReaderC $ \env success ->
    action env $ \value -> runReaderC (next value) env success
instance MonadTrans (ReaderC env) where
  lift action = ReaderC $ \_ success -> action >>= success

ask :: ReaderC env m env
ask = ReaderC $ \env success -> success env

local :: (env -> env) -> ReaderC env m a -> ReaderC env m a
local change (ReaderC action) = ReaderC $ \env success -> action (change env) success
