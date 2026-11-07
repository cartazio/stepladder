{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
-- Author: Carter Schonwald
-- Strict state transitions with separate success/error continuations. Ordinary
-- results remain lazy; callers choose which semantic values must be evaluated.
module Stepladder.Internal.StateError
  ( StateError, runStateError, runStateErrorWith
  , get, put, modify', throwError, fromEither
  ) where

newtype StateError s e a = StateError
  (forall r. s -> (e -> r) -> (a -> s -> r) -> r)

runStateErrorWith :: StateError s e a -> s -> (e -> r) -> (a -> s -> r) -> r
runStateErrorWith (StateError action) !state failure success =
  action state failure success

-- Materialize a result only at an observation boundary.
runStateError :: StateError s e a -> s -> Either e (a, s)
runStateError action state =
  runStateErrorWith action state Left (\value !final -> Right (value, final))

instance Functor (StateError s e) where
  fmap f (StateError action) = StateError $ \ !state failure success ->
    action state failure (\value !next -> success (f value) next)

instance Applicative (StateError s e) where
  pure value = StateError $ \ !state _ success -> success value state
  StateError function <*> StateError argument = StateError $ \ !state failure success ->
    function state failure $ \f !next ->
      argument next failure $ \value !final -> success (f value) final

instance Monad (StateError s e) where
  StateError action >>= next = StateError $ \ !state failure success ->
    action state failure $ \value !updated ->
      runStateErrorWith (next value) updated failure success

get :: StateError s e s
get = StateError $ \ !state _ success -> success state state

put :: s -> StateError s e ()
put updated = StateError $ \ !_ _ success ->
  updated `seq` success () updated

modify' :: (s -> s) -> StateError s e ()
modify' update = StateError $ \ !state _ success ->
  let !updated = update state in success () updated

throwError :: e -> StateError s e a
throwError errorValue = StateError $ \ !_ failure _ -> failure errorValue

fromEither :: Either e a -> StateError s e a
fromEither result = StateError $ \ !state failure success -> case result of
  Left errorValue -> failure errorValue
  Right value -> success value state
