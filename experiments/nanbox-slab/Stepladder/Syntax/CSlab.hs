{-# LANGUAGE ForeignFunctionInterface #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE ScopedTypeVariables #-}

-- | Zero-copy Haskell FFI bridge over sl_presyntax.{h,c}.
--
-- Pre-syntax slabs stay in C-allocated memory behind ForeignPtrs (0 GC scan
-- cost, 0 bulk copy into GHC heap). In segmented mode (1..16 C threads), each
-- segment is an independent 0-based slab whose ForeignPtr can be released
-- immediately via 'releaseCSegment' after streaming its entities into managed
-- Haskell values — smearing managed allocation and releasing C memory as you go.
module Stepladder.Syntax.CSlab
  ( PreSyntaxErrorKind(..)
  , PreSyntaxError(..)
  , CLoadOptions(..)
  , defaultCLoadOptions
  , CSegment(..)
  , CSegmentedSlab(..)
  , CUnifiedSlab(..)
  , PtrSlab(..)
  , loadCSegmentedSlab
  , loadCUnifiedSlab
  , releaseCSegment
  , releaseCSegmentedSlab
  , releaseCUnifiedSlab
  , withCSegment
  , withCUnifiedSlab
    -- * Zero-copy Ptr Word64 readers (sharing CodecVia schema types)
  , ptrReadWord
  , ptrAtomHeader
  , ptrAtomEquals
  , ptrAtomShortBS
  , ptrDecodeDouble
  , ptrDecodeInt64
  , ptrDecodeRef
  , ptrDecodeLabel
  , ptrDecodeVec3
  , ptrDecodeMaybeRef
  , ptrDecodeCartesianPoint
  , ptrDecodeDirection
  , ptrDecodeColourRgb
  , ptrDecodeVertexPoint
  , ptrDecodeAxis2Placement3d
  ) where

import Control.Exception (bracket, mask_, onException)
import Data.Bits (shiftL, shiftR)
import qualified Data.ByteString as B
import qualified Data.ByteString.Short as SBS
import Data.ByteString.Short (ShortByteString)
import Data.ByteString.Unsafe (unsafeUseAsCStringLen)
import Data.Int (Int64)
import Data.Word (Word8, Word32, Word64)
import Foreign.C.String (CString, peekCString)
import Foreign.C.Types (CInt(..), CSize(..))
import Foreign.ForeignPtr (ForeignPtr, finalizeForeignPtr, newForeignPtr, withForeignPtr)
import Foreign.Marshal.Alloc (alloca, finalizerFree)
import Foreign.Ptr (Ptr, castPtr, nullPtr, plusPtr)
import Foreign.Storable (peek, peekByteOff, peekElemOff)
import Stepladder.Syntax.CodecVia
  ( Axis2Placement3d(..)
  , CartesianPoint(..)
  , ColourRgb(..)
  , DecodeError(..)
  , Direction(..)
  , Label(..)
  , StepRef(..)
  , VertexPoint(..)
  )
import Stepladder.Syntax.Slot

data PreSyntaxErrorKind
  = ErrLexical
  | ErrSyntax
  | ErrNumeric
  | ErrLimit
  | ErrAlloc
  | ErrThread
  | ErrUnknown !Int
  deriving (Eq, Show)

toErrKind :: CInt -> PreSyntaxErrorKind
toErrKind 1 = ErrLexical
toErrKind 2 = ErrSyntax
toErrKind 3 = ErrNumeric
toErrKind 4 = ErrLimit
toErrKind 5 = ErrAlloc
toErrKind 6 = ErrThread
toErrKind k = ErrUnknown (fromIntegral k)

data PreSyntaxError = PreSyntaxError
  { preErrKind    :: !PreSyntaxErrorKind
  , preErrOffset  :: !Int
  , preErrMessage :: !String
  } deriving (Eq, Show)

data CLoadOptions = CLoadOptions
  { cOptThreads      :: !Word32
  , cOptCpu0         :: !Int
  , cOptCpu1         :: !Int
  , cOptRecordStarts :: !Bool
  } deriving (Eq, Show)

defaultCLoadOptions :: CLoadOptions
defaultCLoadOptions = CLoadOptions
  { cOptThreads      = 8
  , cOptCpu0         = -1
  , cOptCpu1         = -1
  , cOptRecordStarts = False
  }

data CSegment = CSegment
  { segWordsFP    :: !(ForeignPtr Word64)
  , segWordCount  :: !Int
  , segEntitiesFP :: !(ForeignPtr Word64)
  , segEntityCount :: !Int
  , segStartsFP   :: !(Maybe (ForeignPtr Word64))
  , segObjects    :: !Int
  }

data CSegmentedSlab = CSegmentedSlab
  { csegSegments      :: ![CSegment]
  , csegHeaderRef     :: !SlotWord
  , csegTotalEntities :: !Int
  , csegTotalWords    :: !Int
  , csegTotalObjects  :: !Int
  , csegBuildNs       :: !Word64
  }

data CUnifiedSlab = CUnifiedSlab
  { cuniWordsFP     :: !(ForeignPtr Word64)
  , cuniWordCount   :: !Int
  , cuniRootSlot    :: !SlotWord
  , cuniEntities    :: !Int
  , cuniObjects     :: !Int
  , cuniStartsFP    :: !(Maybe (ForeignPtr Word64))
  , cuniBuildNs     :: !Word64
  , cuniFinalizeNs  :: !Word64
  }

-- | Borrowed read-only pointer view inside a 'withCSegment' / 'withCUnifiedSlab' scope.
data PtrSlab = PtrSlab
  { ptrSlabBase  :: !(Ptr Word64)
  , ptrSlabWords :: !Int
  }

-- Opaque C handle tag
data SlSegHandle

foreign import ccall safe "sl_ffi_load_segmented"
  c_load_segmented
    :: Ptr Word8 -> CSize -> Word32 -> CInt -> CInt
    -> Ptr (Ptr SlSegHandle) -> Ptr CInt -> Ptr CSize -> Ptr CString
    -> IO CInt

foreign import ccall unsafe "sl_ffi_seg_count"
  c_seg_count :: Ptr SlSegHandle -> IO CSize

foreign import ccall unsafe "sl_ffi_seg_build_ns"
  c_seg_build_ns :: Ptr SlSegHandle -> IO Word64

foreign import ccall unsafe "sl_ffi_seg_total_entities"
  c_seg_total_entities :: Ptr SlSegHandle -> IO CSize

foreign import ccall unsafe "sl_ffi_seg_total_words"
  c_seg_total_words :: Ptr SlSegHandle -> IO CSize

foreign import ccall unsafe "sl_ffi_seg_total_objects"
  c_seg_total_objects :: Ptr SlSegHandle -> IO CSize

foreign import ccall unsafe "sl_ffi_seg_header_ref"
  c_seg_header_ref :: Ptr SlSegHandle -> IO Word64

foreign import ccall unsafe "sl_ffi_seg_take"
  c_seg_take
    :: Ptr SlSegHandle -> CSize
    -> Ptr (Ptr Word64) -> Ptr CSize
    -> Ptr (Ptr Word64) -> Ptr CSize
    -> Ptr (Ptr Word64) -> Ptr CSize
    -> IO ()

foreign import ccall unsafe "sl_ffi_seg_handle_free"
  c_seg_handle_free :: Ptr SlSegHandle -> IO ()

foreign import ccall safe "sl_ffi_load_unified"
  c_load_unified
    :: Ptr Word8 -> CSize -> Word32 -> CInt -> CInt -> CInt
    -> Ptr (Ptr Word64) -> Ptr CSize -> Ptr Word64
    -> Ptr CSize -> Ptr CSize -> Ptr (Ptr Word64)
    -> Ptr Word64 -> Ptr Word64
    -> Ptr CInt -> Ptr CSize -> Ptr CString
    -> IO CInt

wrapMallocPtr :: Ptr Word64 -> IO (ForeignPtr Word64)
wrapMallocPtr p = newForeignPtr finalizerFree p

-- | Zero-copy N-way parallel load into independent 0-based CSegments.
loadCSegmentedSlab :: CLoadOptions -> B.ByteString -> IO (Either PreSyntaxError CSegmentedSlab)
loadCSegmentedSlab opts bs =
  unsafeUseAsCStringLen bs $ \(cptr, len) ->
    alloca $ \hPtr ->
    alloca $ \ekPtr ->
    alloca $ \eoPtr ->
    alloca $ \emPtr -> do
      ok <- c_load_segmented
        (castPtr cptr)
        (fromIntegral len)
        (cOptThreads opts)
        (fromIntegral (cOptCpu0 opts))
        (if cOptRecordStarts opts then 1 else 0)
        hPtr ekPtr eoPtr emPtr
      if ok == 0
        then do
          ek <- peek ekPtr
          eo <- peek eoPtr
          em <- peek emPtr >>= peekCString
          pure (Left (PreSyntaxError (toErrKind ek) (fromIntegral eo) em))
        else do
          h <- peek hPtr
          bracket (pure h) c_seg_handle_free $ \hdl -> do
            nSegs   <- (fromIntegral :: CSize -> Int) <$> c_seg_count hdl
            buildNs <- c_seg_build_ns hdl
            totEnts <- fromIntegral <$> c_seg_total_entities hdl
            totWrds <- fromIntegral <$> c_seg_total_words hdl
            totObjs <- fromIntegral <$> c_seg_total_objects hdl
            hdrRef  <- SlotWord <$> c_seg_header_ref hdl
            segs <- traverse (takeOne hdl) [0 .. nSegs - 1]
            pure (Right CSegmentedSlab
              { csegSegments      = segs
              , csegHeaderRef     = hdrRef
              , csegTotalEntities = totEnts
              , csegTotalWords    = totWrds
              , csegTotalObjects  = totObjs
              , csegBuildNs       = buildNs
              })
  where
    takeOne hdl idx = mask_ $
      alloca $ \wp -> alloca $ \wc ->
      alloca $ \ep -> alloca $ \ec ->
      alloca $ \sp -> alloca $ \oc -> do
        c_seg_take hdl (fromIntegral idx) wp wc ep ec sp oc
        wRaw <- peek wp
        wCnt <- fromIntegral <$> peek wc
        eRaw <- peek ep
        eCnt <- fromIntegral <$> peek ec
        sRaw <- peek sp
        oCnt <- fromIntegral <$> peek oc
        wFP <- wrapMallocPtr wRaw
        eFP <- wrapMallocPtr eRaw `onException` finalizeForeignPtr wFP
        sFP <- if sRaw == nullPtr
                 then pure Nothing
                 else Just <$> (wrapMallocPtr sRaw `onException` (finalizeForeignPtr eFP >> finalizeForeignPtr wFP))
        pure CSegment
          { segWordsFP     = wFP
          , segWordCount   = wCnt
          , segEntitiesFP  = eFP
          , segEntityCount = eCnt
          , segStartsFP    = sFP
          , segObjects     = oCnt
          }

-- | Zero-copy unified 0-based slab load (single ForeignPtr Word64).
loadCUnifiedSlab :: CLoadOptions -> B.ByteString -> IO (Either PreSyntaxError CUnifiedSlab)
loadCUnifiedSlab opts bs =
  unsafeUseAsCStringLen bs $ \(cptr, len) ->
    alloca $ \wp -> alloca $ \wc -> alloca $ \rp ->
    alloca $ \ec -> alloca $ \oc -> alloca $ \sp ->
    alloca $ \bns -> alloca $ \fns ->
    alloca $ \ekp -> alloca $ \eop -> alloca $ \emp -> do
      ok <- c_load_unified
        (castPtr cptr) (fromIntegral len)
        (cOptThreads opts) (fromIntegral (cOptCpu0 opts)) (fromIntegral (cOptCpu1 opts))
        (if cOptRecordStarts opts then 1 else 0)
        wp wc rp ec oc sp bns fns ekp eop emp
      if ok == 0
        then do
          ek <- peek ekp
          eo <- peek eop
          em <- peek emp >>= peekCString
          pure (Left (PreSyntaxError (toErrKind ek) (fromIntegral eo) em))
        else mask_ $ do
          wRaw <- peek wp
          wCnt <- fromIntegral <$> peek wc
          root <- SlotWord <$> peek rp
          eCnt <- fromIntegral <$> peek ec
          oCnt <- fromIntegral <$> peek oc
          sRaw <- peek sp
          bNs  <- peek bns
          fNs  <- peek fns
          wFP  <- wrapMallocPtr wRaw
          sFP  <- if sRaw == nullPtr
                    then pure Nothing
                    else Just <$> (wrapMallocPtr sRaw `onException` finalizeForeignPtr wFP)
          pure (Right CUnifiedSlab
            { cuniWordsFP    = wFP
            , cuniWordCount  = wCnt
            , cuniRootSlot   = root
            , cuniEntities   = eCnt
            , cuniObjects    = oCnt
            , cuniStartsFP   = sFP
            , cuniBuildNs    = bNs
            , cuniFinalizeNs = fNs
            })

-- | Deterministically free a segment's C memory right after decoding its entities.
releaseCSegment :: CSegment -> IO ()
releaseCSegment seg = do
  finalizeForeignPtr (segWordsFP seg)
  finalizeForeignPtr (segEntitiesFP seg)
  case segStartsFP seg of
    Nothing -> pure ()
    Just fp -> finalizeForeignPtr fp

releaseCSegmentedSlab :: CSegmentedSlab -> IO ()
releaseCSegmentedSlab = mapM_ releaseCSegment . csegSegments

releaseCUnifiedSlab :: CUnifiedSlab -> IO ()
releaseCUnifiedSlab s = do
  finalizeForeignPtr (cuniWordsFP s)
  case cuniStartsFP s of
    Nothing -> pure ()
    Just fp -> finalizeForeignPtr fp

withCSegment :: CSegment -> (PtrSlab -> Ptr Word64 -> Int -> IO a) -> IO a
withCSegment seg action =
  withForeignPtr (segWordsFP seg) $ \wPtr ->
    withForeignPtr (segEntitiesFP seg) $ \ePtr ->
      action (PtrSlab wPtr (segWordCount seg)) ePtr (segEntityCount seg)

withCUnifiedSlab :: CUnifiedSlab -> (PtrSlab -> IO a) -> IO a
withCUnifiedSlab slab action =
  withForeignPtr (cuniWordsFP slab) $ \wPtr ->
    action (PtrSlab wPtr (cuniWordCount slab))

-- ============================================================================
-- Zero-copy Ptr Word64 readers (0 bulk copy; only decoded values enter GHC heap)
-- ============================================================================

ptrReadWord :: PtrSlab -> Int -> IO Word64
ptrReadWord (PtrSlab base _) off = peekElemOff base off

ptrAtomHeader :: PtrSlab -> WordOffset -> IO (Word8, Int)
ptrAtomHeader slab (WordOffset off) = unpackHeader <$> ptrReadWord slab off

-- | Zero-allocation wire-name comparison directly against C slab memory.
ptrAtomEquals :: PtrSlab -> Word8 -> WordOffset -> ShortByteString -> IO Bool
ptrAtomEquals (PtrSlab base nWords) expectedKind (WordOffset off) want
  | off < 0 || off >= nWords = pure False
  | otherwise = do
      hdr <- peekElemOff base off
      let (kind, nBytes) = unpackHeader hdr
      if kind /= expectedKind || nBytes /= SBS.length want
        then pure False
        else go (castPtr (base `plusPtr` ((off + 1) `shiftL` 3)) :: Ptr Word8) 0 nBytes
  where
    go !p !i !len
      | i >= len = pure True
      | otherwise = do
          b <- peekByteOff p i :: IO Word8
          if b /= SBS.index want i
            then pure False
            else go p (i + 1) len

-- | Materialize a single short STEP string/name atom into managed ShortByteString.
ptrAtomShortBS :: PtrSlab -> Word8 -> WordOffset -> IO (Either DecodeError ShortByteString)
ptrAtomShortBS (PtrSlab base nWords) expectedKind (WordOffset off)
  | off < 0 || off >= nWords = pure (Left (DecodeError (WordOffset off) "atom offset out of bounds"))
  | otherwise = do
      hdr <- peekElemOff base off
      let (kind, nBytes) = unpackHeader hdr
          pWords = (nBytes + 7) `shiftR` 3
      if kind /= expectedKind
        then pure (Left (DecodeError (WordOffset off) "unexpected atom kind"))
        else if off + 1 + pWords > nWords
          then pure (Left (DecodeError (WordOffset off) "atom payload out of bounds"))
          else do
            let cptr = castPtr (base `plusPtr` ((off + 1) `shiftL` 3))
            sbs <- SBS.packCStringLen (cptr, nBytes)
            pure (Right sbs)

ptrDecodeDouble :: SlotWord -> Either DecodeError Double
ptrDecodeDouble slot =
  case asReal slot of
    Just x  -> Right x
    Nothing -> Left (DecodeError (WordOffset 0) "expected binary64 real")

ptrDecodeInt64 :: PtrSlab -> SlotWord -> IO (Either DecodeError Int64)
ptrDecodeInt64 slab slot =
  case asSmallInt slot of
    Just i  -> pure (Right i)
    Nothing ->
      case asIntBox slot of
        Nothing -> pure (Left (DecodeError (WordOffset 0) "expected integer"))
        Just (WordOffset off) -> do
          hdr <- ptrReadWord slab off
          val <- ptrReadWord slab (off + 1)
          pure $ case decodeIntBox hdr val of
            Just i  -> Right i
            Nothing -> Left (DecodeError (WordOffset off) "invalid int box")

ptrDecodeRef :: PtrSlab -> SlotWord -> IO (Either DecodeError (StepRef tag))
ptrDecodeRef (PtrSlab base nWords) slot =
  case asRef slot of
    Nothing -> pure (Left (DecodeError (WordOffset 0) "expected #id box ref"))
    Just (WordOffset off)
      | off < 0 || off + 2 > nWords ->
          pure (Left (DecodeError (WordOffset off) "#id box out of bounds"))
      | otherwise -> do
          hdr <- peekElemOff base off
          let (kind, cnt) = unpackHeader hdr
          if kind /= 6 || cnt /= 1
            then pure (Left (DecodeError (WordOffset off) "expected kind 6 #id box"))
            else Right . StepRef <$> peekElemOff base (off + 1)

ptrDecodeMaybeRef :: PtrSlab -> SlotWord -> IO (Either DecodeError (Maybe (StepRef tag)))
ptrDecodeMaybeRef slab slot
  | slot == missingSlot = pure (Right Nothing)
  | otherwise = fmap Just <$> ptrDecodeRef slab slot

ptrDecodeLabel :: PtrSlab -> SlotWord -> IO (Either DecodeError Label)
ptrDecodeLabel slab slot =
  case asRef slot of
    Nothing  -> pure (Left (DecodeError (WordOffset 0) "expected label string ref"))
    Just off -> fmap Label <$> ptrAtomShortBS slab 3 off

ptrDecodeVec3 :: PtrSlab -> SlotWord -> IO (Either DecodeError (Double, Double, Double))
ptrDecodeVec3 (PtrSlab base nWords) slot =
  case asRef slot of
    Nothing -> pure (Left (DecodeError (WordOffset 0) "expected 3-tuple aggregate ref"))
    Just (WordOffset off)
      | off < 0 || off + 4 > nWords ->
          pure (Left (DecodeError (WordOffset off) "3-tuple aggregate out of bounds"))
      | otherwise -> do
          hdr <- peekElemOff base off
          let (kind, n) = unpackHeader hdr
          if kind /= 0 || n /= 3
            then pure (Left (DecodeError (WordOffset off) "expected 3-element aggregate"))
            else do
              w1 <- SlotWord <$> peekElemOff base (off + 1)
              w2 <- SlotWord <$> peekElemOff base (off + 2)
              w3 <- SlotWord <$> peekElemOff base (off + 3)
              pure ((,,) <$> ptrDecodeDouble w1 <*> ptrDecodeDouble w2 <*> ptrDecodeDouble w3)

-- Positional decoders over PtrSlab (argsBase = off + 2, arity = n - 1)

ptrDecodeCartesianPoint :: PtrSlab -> Int -> Int -> IO (Either DecodeError CartesianPoint)
ptrDecodeCartesianPoint slab base arity
  | arity /= 2 = pure (Left (DecodeError (WordOffset base) "CARTESIAN_POINT expects 2 attrs"))
  | otherwise = do
      s0 <- SlotWord <$> ptrReadWord slab base
      s1 <- SlotWord <$> ptrReadWord slab (base + 1)
      e0 <- ptrDecodeLabel slab s0
      e1 <- ptrDecodeVec3 slab s1
      pure (CartesianPoint <$> e0 <*> e1)

ptrDecodeDirection :: PtrSlab -> Int -> Int -> IO (Either DecodeError Direction)
ptrDecodeDirection slab base arity
  | arity /= 2 = pure (Left (DecodeError (WordOffset base) "DIRECTION expects 2 attrs"))
  | otherwise = do
      s0 <- SlotWord <$> ptrReadWord slab base
      s1 <- SlotWord <$> ptrReadWord slab (base + 1)
      e0 <- ptrDecodeLabel slab s0
      e1 <- ptrDecodeVec3 slab s1
      pure (Direction <$> e0 <*> e1)

ptrDecodeColourRgb :: PtrSlab -> Int -> Int -> IO (Either DecodeError ColourRgb)
ptrDecodeColourRgb slab base arity
  | arity /= 4 = pure (Left (DecodeError (WordOffset base) "COLOUR_RGB expects 4 attrs"))
  | otherwise = do
      s0 <- SlotWord <$> ptrReadWord slab base
      s1 <- SlotWord <$> ptrReadWord slab (base + 1)
      s2 <- SlotWord <$> ptrReadWord slab (base + 2)
      s3 <- SlotWord <$> ptrReadWord slab (base + 3)
      e0 <- ptrDecodeLabel slab s0
      pure (ColourRgb <$> e0 <*> ptrDecodeDouble s1 <*> ptrDecodeDouble s2 <*> ptrDecodeDouble s3)

ptrDecodeVertexPoint :: PtrSlab -> Int -> Int -> IO (Either DecodeError VertexPoint)
ptrDecodeVertexPoint slab base arity
  | arity /= 2 = pure (Left (DecodeError (WordOffset base) "VERTEX_POINT expects 2 attrs"))
  | otherwise = do
      s0 <- SlotWord <$> ptrReadWord slab base
      s1 <- SlotWord <$> ptrReadWord slab (base + 1)
      e0 <- ptrDecodeLabel slab s0
      e1 <- ptrDecodeRef slab s1
      pure (VertexPoint <$> e0 <*> e1)

ptrDecodeAxis2Placement3d :: PtrSlab -> Int -> Int -> IO (Either DecodeError Axis2Placement3d)
ptrDecodeAxis2Placement3d slab base arity
  | arity /= 4 = pure (Left (DecodeError (WordOffset base) "AXIS2_PLACEMENT_3D expects 4 attrs"))
  | otherwise = do
      s0 <- SlotWord <$> ptrReadWord slab base
      s1 <- SlotWord <$> ptrReadWord slab (base + 1)
      s2 <- SlotWord <$> ptrReadWord slab (base + 2)
      s3 <- SlotWord <$> ptrReadWord slab (base + 3)
      e0 <- ptrDecodeLabel slab s0
      e1 <- ptrDecodeRef slab s1
      e2 <- ptrDecodeMaybeRef slab s2
      e3 <- ptrDecodeMaybeRef slab s3
      pure (Axis2Placement3d <$> e0 <*> e1 <*> e2 <*> e3)
