{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
-- Author: Carter Schonwald
-- State is passed to the success continuation; effects belong to the base monad.
module Stepladder.Internal.CPSState
  ( StateC(..), runStateC, get, put, modify' ) where

import Control.Monad.Trans.Class (MonadTrans(..))

newtype StateC state m a = StateC
  (forall r. state -> (a -> state -> m r) -> m r)

runStateC :: StateC state m a -> state -> (a -> state -> m r) -> m r
runStateC (StateC action) !state success =
  action state (\value !final -> success value final)

instance Functor (StateC state m) where
  fmap f (StateC action) = StateC $ \ !state success ->
    action state (\value !next -> success (f value) next)

instance Applicative (StateC state m) where
  pure value = StateC $ \ !state success -> success value state
  StateC function <*> StateC argument = StateC $ \ !state success ->
    function state $ \f !next ->
      argument next $ \value !final -> success (f value) final

instance Monad (StateC state m) where
  StateC action >>= next = StateC $ \ !state success ->
    action state $ \value !updated -> runStateC (next value) updated success

instance MonadTrans (StateC state) where
  lift action = StateC $ \ !state success -> action >>= \value -> success value state

get :: StateC state m state
get = StateC $ \ !state success -> success state state

put :: state -> StateC state m ()
put updated = StateC $ \ !_ success -> updated `seq` success () updated

modify' :: (state -> state) -> StateC state m ()
modify' update = StateC $ \ !state success ->
  let !updated = update state in success () updated
