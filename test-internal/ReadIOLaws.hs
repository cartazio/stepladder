-- Author: Carter Schonwald
module ReadIOLaws (checkReadIO) where

import Control.Exception (AsyncException(ThreadKilled), IOException, throwIO, try)
import Control.Monad (unless)
import Control.Monad.IO.Class (liftIO)
import Data.IORef
import Stepladder.Internal.EventDecoder (DecodeError(..))
import qualified Stepladder.Internal.ReadIO as R

-- No reflection constraint: the computation already fixes the error type.
recover :: e -> IO (Either e ())
recover = R.run . R.abort

checkReadIO :: IO ()
checkReadIO = do
  lazyPayload <- recover (error "abort forced its payload" :: Int)
  case lazyPayload of
    Left _ -> pure ()
    Right _ -> fail "abort returned successfully"
  functionPayload <- recover ((+ 1) :: Int -> Int)
  case functionPayload of
    Left f -> unless (f 41 == 42) (fail "abort corrupted its payload")
    Right _ -> fail "function payload was lost"
  nested <- R.run $ do
    inside <- liftIO (recover (37 :: Int))
    case inside of
      Left 37 -> R.abort (Expected "outer abort")
      _ -> pure ()
  unless (nested == Left (Expected "outer abort"))
    (fail "nested runners confused their payload types")
  writes <- newIORef (0 :: Int)
  success <- R.run (liftIO (writeIORef writes 1) >> pure (42 :: Int))
    :: IO (Either DecodeError Int)
  unless (success == Right 42) (fail "reader IO success changed")
  aborted <- R.run $ do
    liftIO (modifyIORef' writes (+ 1))
    R.abort (Expected "test abort")
    liftIO (writeIORef writes 99)
  count <- readIORef writes
  unless (aborted == Left (Expected "test abort") && count == 2)
    (fail "reader continued after abort or discarded earlier IO")
  ordinary <- try (R.run (liftIO (ioError (userError "read failure"))))
    :: IO (Either IOException (Either DecodeError ()))
  case ordinary of
    Left _ -> pure ()
    Right _ -> fail "ordinary IO exception became a decode result"
  asynchronous <- try (R.run (liftIO (throwIO ThreadKilled)))
    :: IO (Either AsyncException (Either DecodeError ()))
  unless (asynchronous == Left ThreadKilled)
    (fail "asynchronous exception became a decode result")
  putStrLn "reader IO: sequencing, terminal abort, and exception separation passed"
