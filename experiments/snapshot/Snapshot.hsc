{-# LANGUAGE ForeignFunctionInterface #-}
-- Author: Carter Schonwald
module Snapshot (readSnapshot) where

#include <sys/types.h>
#include <sys/mman.h>

import Control.Exception (bracketOnError, mask)
import Control.Monad (when, void)
import qualified Data.ByteString as B
import qualified Data.ByteString.Internal as B
import Data.Word (Word8)
import Data.Int (Int64)
import Foreign.C.Error (throwErrno)
import Foreign.C.Types
import qualified Foreign.Concurrent as Foreign
import Foreign.Ptr
import System.IO

type Offset = #{type off_t}
foreign import ccall unsafe "mmap" mapPages
  :: Ptr () -> CSize -> CInt -> CInt -> CInt -> Offset -> IO (Ptr Word8)
foreign import ccall unsafe "munmap" unmapPages :: Ptr Word8 -> CSize -> IO CInt

-- The ForeignPtr owns the mapping, including when a ByteString slice escapes.
-- Reads fill the mapping itself; no intermediate whole-file buffer is allocated.
readSnapshot :: FilePath -> IO B.ByteString
readSnapshot path = withBinaryFile path ReadMode $ \handle -> do
  fileBytes <- hFileSize handle
  when (fileBytes > toInteger (maxBound :: Int)) (ioError (userError "input exceeds Int capacity"))
  let count = fromInteger fileBytes
      size = fromIntegral count
      acquire = do
        pointer <- mapPages nullPtr size #{const PROT_READ | PROT_WRITE}
          #{const MAP_PRIVATE | MAP_ANONYMOUS} (-1) 0
        when (pointer == intPtrToPtr (-1)) (throwErrno "anonymous mmap")
        pure pointer
      release pointer = void (unmapPages pointer size)
      fill pointer offset
        | offset == count = pure ()
        | otherwise = do
            received <- hGetBuf handle (pointer `plusPtr` offset) (count - offset)
            when (received == 0) (ioError (userError "file ended during snapshot acquisition"))
            fill pointer (offset + received)
  if count == 0 then pure B.empty else mask $ \restore ->
    bracketOnError acquire release $ \pointer -> do
      restore (fill pointer 0)
      owner <- Foreign.newForeignPtr pointer (release pointer)
      pure (B.fromForeignPtr owner 0 count)
