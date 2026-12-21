{-# LANGUAGE ForeignFunctionInterface #-}
-- A read-only mapping owns the source bytes until the last slice is dead.
-- Input files must not be modified or truncated while a load is in progress.
module MappedFile (readFile) where

import Prelude hiding (readFile)
import Control.Exception (mask_, onException)
import qualified Data.ByteString as B
import qualified Data.ByteString.Internal as BI
import qualified Foreign.Concurrent as F
import Foreign.C.Error (throwErrnoPathIfMinus1_)
import Foreign.C.String (CString, withCString)
import Foreign.C.Types (CInt(..), CSize(..))
import Foreign.Marshal.Alloc (alloca)
import Foreign.Ptr (Ptr)
import Foreign.Storable (peek)
import Data.Word (Word8)

foreign import ccall safe "sl_map_file"
  mapFile :: CString -> Ptr (Ptr Word8) -> Ptr CSize -> IO CInt
foreign import ccall unsafe "sl_unmap_file"
  unmapFile :: Ptr Word8 -> CSize -> IO ()

readFile :: FilePath -> IO B.ByteString
readFile path = mask_ $ withCString path $ \name -> alloca $ \address -> alloca $ \extent -> do
  throwErrnoPathIfMinus1_ "mmap" path (mapFile name address extent)
  count <- peek extent
  if count == 0 then pure B.empty else do
    base <- peek address
    owner <- F.newForeignPtr base (unmapFile base count)
      `onException` unmapFile base count
    pure (BI.fromForeignPtr owner 0 (fromIntegral count))
