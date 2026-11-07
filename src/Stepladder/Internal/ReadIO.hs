{-# LANGUAGE DerivingVia, RoleAnnotations, ScopedTypeVariables, TypeFamilies #-}
-- Author: Carter Schonwald
-- IO sequencing with a private, typed abort. No local catch is exposed.
-- This is an execution mechanism, not a proof of mutable-region ownership.
module Stepladder.Internal.ReadIO (AbortIO, abort, run) where

import Control.Exception (Exception, catch, throwIO)
import Control.Monad.IO.Class (MonadIO)
import Control.Monad.Primitive (PrimMonad(..))
import GHC.Exts (RealWorld)
import Unsafe.Coerce (unsafeCoerce)

-- The error is erased at runtime, but changing it changes the abort contract.
type role AbortIO nominal representational
newtype AbortIO e a = AbortIO (IO a)
  deriving (Functor, Applicative, Monad, MonadIO) via IO

instance PrimMonad (AbortIO e) where
  type PrimState (AbortIO e) = RealWorld
  primitive action = AbortIO (primitive action)

-- Match monad-ste's representation boundary: a concrete lazy box, never an
-- unpacked or evaluated unit payload. Only abort and run open this boundary.
data Box a = Box {-# NOUNPACK #-} a
data AbortException = AbortException (Box ())
instance Show AbortException where
  show _ = "private reader abort"
instance Exception AbortException

abort :: e -> AbortIO e a
abort problem = AbortIO (throwIO (AbortException (Box (unsafeCoerce problem))))

-- The constructor and exception are private, and e has nominal role. The only
-- public eliminator handles the abort before exposing an IO result. Nested
-- runs therefore consume their own aborts before returning to an outer run.
-- Ordinary IO and async exceptions propagate unchanged.
run :: forall e a. AbortIO e a -> IO (Either e a)
run (AbortIO action) = (Right <$> action) `catch` handle
  where
    handle :: AbortException -> IO (Either e a)
    handle (AbortException (Box problem)) = pure (Left (unsafeCoerce problem))
