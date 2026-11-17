{-# LANGUAGE GeneralizedNewtypeDeriving #-}
-- Author: Carter Schonwald
module Stepladder.Express.Generate
  ( GenerateT, GenerationInfo(..), GenerationState
  , initialState, runGenerateT, evalGenerateT
  , ask, asks, local, get, put, modify', lift
  , allocateBindings, withBindings
  ) where

import Control.Monad.Trans.Class (MonadTrans(..))
import qualified Control.Monad.Trans.Reader as Reader
import qualified Control.Monad.Trans.State.Strict as State
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Stepladder.Express.Schema (Declaration)
import Stepladder.Express.Type (TypeName)
import qualified Stepladder.Express.Names as Names

-- The allocated schema namespace is immutable. Local bindings are state.
data GenerationInfo = GenerationInfo
  { generationNames :: !Names.Names
  , generationDeclarations :: ![Declaration]
  , generationOwners :: !(Map.Map TypeName String)
  , generationDependencies :: !(Map.Map TypeName (Set.Set TypeName))
  , generationDerivedSlots :: !(Set.Set (TypeName,TypeName))
  }
newtype GenerationState = GenerationState Names.BindingSupply
newtype GenerateT m a = GenerateT
  (Reader.ReaderT GenerationInfo (State.StateT GenerationState m) a)
  deriving (Functor, Applicative, Monad)

instance MonadTrans GenerateT where
  lift = GenerateT . lift . lift

initialState :: [String] -> GenerationState
initialState = GenerationState . Names.newBindingSupply

runGenerateT :: GenerateT m a -> GenerationInfo -> GenerationState -> m (a,GenerationState)
runGenerateT (GenerateT action) info state = State.runStateT (Reader.runReaderT action info) state

evalGenerateT :: Monad m => GenerationInfo -> GenerationState -> GenerateT m a -> m a
evalGenerateT info state action = fst <$> runGenerateT action info state

ask :: Monad m => GenerateT m GenerationInfo
ask = GenerateT Reader.ask

asks :: Monad m => (GenerationInfo -> a) -> GenerateT m a
asks = GenerateT . Reader.asks

local :: (GenerationInfo -> GenerationInfo) -> GenerateT m a -> GenerateT m a
local f (GenerateT action) = GenerateT (Reader.local f action)

get :: Monad m => GenerateT m GenerationState
get = GenerateT (lift State.get)

put :: Monad m => GenerationState -> GenerateT m ()
put = GenerateT . lift . State.put

modify' :: Monad m => (GenerationState -> GenerationState) -> GenerateT m ()
modify' = GenerateT . lift . State.modify'

allocateBindings :: (Monad m, Ord key) => [(key,String)]
  -> GenerateT m (Map.Map key Names.Binding, Names.BindingNames)
allocateBindings candidates = do
  keys <- traverse allocate candidates
  GenerationState supply <- get
  pure (Map.fromList keys,Names.supplyNames supply)
  where
    allocate (key,preferred) = do
      GenerationState supply <- get
      let (binder,next) = Names.freshBinding preferred supply
      put (GenerationState next)
      pure (key,binder)

-- Binding scopes are independent of reader scopes and emission order.
withBindings :: Monad m => [String] -> GenerateT m a -> GenerateT m a
withBindings reserved action = do
  previous <- get
  put (initialState reserved)
  result <- action
  put previous
  pure result
