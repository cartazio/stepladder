{-# LANGUAGE DataKinds #-}
{-# LANGUAGE DerivingVia #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE PatternSynonyms #-}
{-# LANGUAGE ScopedTypeVariables #-}
{-# LANGUAGE TypeApplications #-}
{-# LANGUAGE UndecidableInstances #-}

-- | Zero-Generic DerivingVia + positional NaN-boxed Slab codecs for STEP.
--
-- Design boundary (see Design Standard):
--   * DEFINED newtypes, TYPED value wrappers, and ENUMERATIONs use DerivingVia
--     with NO GHC.Generics (pure Coercible / KnownSymbol dispatch, 1 line per type).
--   * ENTITY product records use direct 3-5 line positional SlotWord reads off
--     the NaN-boxed Slab (1 arity check + O(1) indexByteArray per field),
--     avoiding both Generic Rep compile blowup at AP242 scale (2,935 types)
--     and unspecialized Rep dictionary overhead at runtime.
module Stepladder.Syntax.CodecVia
  ( DecodeError(..)
  , StepSlot(..)
  , StepRecord(..)
  , StepText(..)
  , StepRef(..)
  , StepTyped(..)
  , StepEnum(..)
  , MatchEnum(..)
  , checkArity
  , fieldAt
  , decodeNamedObject
  , atomBytes
  , atomEquals
    -- * Example STEP schema types demonstrating the pattern
  , Label(..)
  , LengthMeasure(..)
  , LengthMeasureValue(..)
  , TransitionCode(..)
  , pattern Discontinuous
  , pattern Continuous
  , pattern ContSameGradient
  , pattern ContSameGradientSameCurvature
  , CartesianPoint(..)
  , Direction(..)
  , ColourRgb(..)
  , VertexPoint(..)
  , Axis2Placement3d(..)
  ) where

import Data.Bits (shiftL, shiftR)
import qualified Data.ByteString.Short as SBS
import Data.ByteString.Short (ShortByteString)
import Data.Coerce (Coercible, coerce)
import Data.Int (Int64)
import Data.Primitive.ByteArray (ByteArray, indexByteArray, sizeofByteArray)
import Data.Proxy (Proxy(..))
import Data.Word (Word8, Word64)
import GHC.TypeLits (KnownNat, KnownSymbol, Nat, Symbol, natVal, symbolVal)
import Stepladder.Syntax.Slot

data DecodeError = DecodeError
  { decodeWordOffset :: !WordOffset
  , decodeReason     :: !String
  } deriving (Eq, Show)

wordCount :: ByteArray -> Int
wordCount arr = sizeofByteArray arr `shiftR` 3

readWord :: ByteArray -> Int -> Either DecodeError Word64
readWord arr off
  | off < 0 || off >= wordCount arr =
      Left (DecodeError (WordOffset off) "word offset out of bounds")
  | otherwise = Right (indexByteArray arr off)

-- | Read raw inline atom payload bytes for object kinds 2 (name), 3 ('...'),
-- 4 (.ENUM.), or 7 ("...").
atomBytes :: ByteArray -> Word8 -> WordOffset -> Either DecodeError ShortByteString
atomBytes arr expectedKind (WordOffset off) = do
  hdr <- readWord arr off
  let (kind, nBytes) = unpackHeader hdr
      payloadWords = (nBytes + 7) `shiftR` 3
  if kind /= expectedKind
    then Left (DecodeError (WordOffset off) ("unexpected atom kind " ++ show kind))
    else if off + 1 + payloadWords > wordCount arr
      then Left (DecodeError (WordOffset off) "atom payload out of bounds")
      else Right (SBS.pack [indexByteArray arr ((off + 1) `shiftL` 3 + i) | i <- [0 .. nBytes - 1]])

-- | Zero-allocation equality check of an inline atom against an ASCII ByteString.
atomEquals :: ByteArray -> Word8 -> WordOffset -> ShortByteString -> Either DecodeError Bool
atomEquals arr expectedKind (WordOffset off) want = do
  hdr <- readWord arr off
  let (kind, nBytes) = unpackHeader hdr
      payloadWords = (nBytes + 7) `shiftR` 3
  if kind /= expectedKind
    then Left (DecodeError (WordOffset off) ("unexpected atom kind " ++ show kind))
    else if off + 1 + payloadWords > wordCount arr
      then Left (DecodeError (WordOffset off) "atom payload out of bounds")
      else if nBytes /= SBS.length want
        then Right False
        else Right (go 0)
  where
    baseByte = (off + 1) `shiftL` 3
    len = SBS.length want
    go !i
      | i >= len = True
      | (indexByteArray arr (baseByte + i) :: Word8) /= SBS.index want i = False
      | otherwise = go (i + 1)

-- | Decode a single NaN-boxed SlotWord from a Slab ByteArray.
class StepSlot a where
  decodeSlot :: ByteArray -> SlotWord -> Either DecodeError a

instance StepSlot Double where
  decodeSlot _ slot =
    case asReal slot of
      Just x  -> Right x
      Nothing -> Left (DecodeError (WordOffset 0) "expected binary64 real slot")

instance StepSlot Int64 where
  decodeSlot arr slot =
    case asSmallInt slot of
      Just i  -> Right i
      Nothing ->
        case asIntBox slot of
          Just (WordOffset off) -> do
            hdr <- readWord arr off
            val <- readWord arr (off + 1)
            case decodeIntBox hdr val of
              Just i  -> Right i
              Nothing -> Left (DecodeError (WordOffset off) "invalid integer box header")
          Nothing -> Left (DecodeError (WordOffset 0) "expected integer slot")

instance StepSlot Bool where
  decodeSlot arr slot =
    case asRef slot of
      Nothing -> Left (DecodeError (WordOffset 0) "expected boolean enum ref")
      Just off -> do
        isT <- atomEquals arr 4 off ".T."
        if isT
          then Right True
          else do
            isF <- atomEquals arr 4 off ".F."
            if isF
              then Right False
              else Left (DecodeError off "expected .T. or .F.")

instance StepSlot a => StepSlot (Maybe a) where
  decodeSlot arr slot
    | slot == missingSlot = Right Nothing
    | otherwise = Just <$> decodeSlot arr slot

instance StepSlot a => StepSlot [a] where
  decodeSlot arr slot =
    case asRef slot of
      Nothing -> Left (DecodeError (WordOffset 0) "expected aggregate ref")
      Just (WordOffset off) -> do
        hdr <- readWord arr off
        let (kind, n) = unpackHeader hdr
        if kind /= 0
          then Left (DecodeError (WordOffset off) ("expected aggregate kind 0, got " ++ show kind))
          else if off + 1 + n > wordCount arr
            then Left (DecodeError (WordOffset off) "aggregate out of bounds")
            else go (off + 1) (off + 1 + n)
    where
      go !i !end
        | i >= end = Right []
        | otherwise = do
            x <- decodeSlot arr (SlotWord (indexByteArray arr i))
            xs <- go (i + 1) end
            Right (x : xs)

instance (StepSlot a, StepSlot b, StepSlot c) => StepSlot (a, b, c) where
  decodeSlot arr slot =
    case asRef slot of
      Nothing -> Left (DecodeError (WordOffset 0) "expected 3-tuple aggregate ref")
      Just (WordOffset off) -> do
        hdr <- readWord arr off
        let (kind, n) = unpackHeader hdr
        if kind /= 0 || n /= 3
          then Left (DecodeError (WordOffset off) "expected 3-element aggregate")
          else if off + 4 > wordCount arr
            then Left (DecodeError (WordOffset off) "3-element aggregate out of bounds")
            else do
              x <- decodeSlot arr (SlotWord (indexByteArray arr (off + 1)))
              y <- decodeSlot arr (SlotWord (indexByteArray arr (off + 2)))
              z <- decodeSlot arr (SlotWord (indexByteArray arr (off + 3)))
              Right (x, y, z)

-- | Raw STEP single-quoted literal ('...'), preserving exact source bytes.
newtype StepText = StepText { unStepText :: ShortByteString }
  deriving (Eq, Ord, Show)

instance StepSlot StepText where
  decodeSlot arr slot =
    case asRef slot of
      Nothing  -> Left (DecodeError (WordOffset 0) "expected string ref")
      Just off -> StepText <$> atomBytes arr 3 off

-- | Typed STEP entity reference (#id), phantom-tagged by EXPRESS entity name.
newtype StepRef (entity :: Symbol) = StepRef { unStepRef :: Word64 }
  deriving (Eq, Ord, Show)

instance StepSlot (StepRef entity) where
  decodeSlot arr slot =
    case asRef slot of
      Nothing -> Left (DecodeError (WordOffset 0) "expected #id box ref")
      Just (WordOffset off) -> do
        hdr <- readWord arr off
        let (kind, cnt) = unpackHeader hdr
        if kind /= 6 || cnt /= 1
          then Left (DecodeError (WordOffset off) "expected #id box (kind 6)")
          else StepRef <$> readWord arr (off + 1)

-- | DerivingVia wrapper for STEP TYPED values, e.g. LENGTH_MEASURE(1.5).
newtype StepTyped (wireName :: Symbol) a = StepTyped a

instance (KnownSymbol wireName, StepSlot a) => StepSlot (StepTyped wireName a) where
  decodeSlot arr slot =
    case asRef slot of
      Nothing -> Left (DecodeError (WordOffset 0) "expected TYPED value ref")
      Just (WordOffset off) -> do
        hdr <- readWord arr off
        let (kind, n) = unpackHeader hdr
        if kind /= 1 || n /= 2
          then Left (DecodeError (WordOffset off) "expected TYPED object (kind 1, arity 2)")
          else do
            nameSlot <- SlotWord <$> readWord arr (off + 1)
            valSlot  <- SlotWord <$> readWord arr (off + 2)
            case asRef nameSlot of
              Nothing -> Left (DecodeError (WordOffset off) "missing TYPED name atom")
              Just nameOff -> do
                let want = SBS.pack (packAscii (symbolVal (Proxy @wireName)))
                matched <- atomEquals arr 2 nameOff want
                if matched
                  then StepTyped <$> decodeSlot arr valSlot
                  else Left (DecodeError nameOff ("expected TYPED " ++ symbolVal (Proxy @wireName)))

packAscii :: String -> [Word8]
packAscii = map (fromIntegral . fromEnum)

-- | Type-level enum table lookup (zero Generic, zero generated to/from tables).
class MatchEnum (entries :: [(Symbol, Nat)]) where
  matchEnum :: ByteArray -> WordOffset -> Proxy entries -> Either DecodeError Word8

instance MatchEnum '[] where
  matchEnum _ off _ = Left (DecodeError off "unrecognized STEP enumeration value")

instance (KnownSymbol sym, KnownNat tag, MatchEnum rest) => MatchEnum ('(sym, tag) ': rest) where
  matchEnum arr off _ = do
    let want = SBS.pack (0x2E : packAscii (symbolVal (Proxy @sym)) ++ [0x2E])
    matched <- atomEquals arr 4 off want
    if matched
      then Right (fromIntegral (natVal (Proxy @tag)))
      else matchEnum arr off (Proxy @rest)

-- | DerivingVia wrapper for STEP ENUMERATIONs stored as Word8 + pattern synonyms.
newtype StepEnum (entries :: [(Symbol, Nat)]) a = StepEnum a

instance (MatchEnum entries, Coercible Word8 a) => StepSlot (StepEnum entries a) where
  decodeSlot arr slot =
    case asRef slot of
      Nothing -> Left (DecodeError (WordOffset 0) "expected enumeration ref")
      Just off -> do
        tag <- matchEnum arr off (Proxy @entries)
        Right (StepEnum (coerce tag))

-- | Direct positional decoder for STEP ENTITY records over a NaN-boxed Slab.
-- argsBase points to the first attribute slot p[2]; arity is (count - 1).
class StepRecord a where
  recordWireName :: Proxy a -> ShortByteString
  decodeRecord   :: ByteArray -> Int -> Int -> Either DecodeError a

checkArity :: Int -> Int -> Int -> Either DecodeError ()
checkArity base want got
  | want == got = Right ()
  | otherwise = Left (DecodeError (WordOffset base)
      ("expected " ++ show want ++ " attributes, got " ++ show got))

fieldAt :: StepSlot a => ByteArray -> Int -> Int -> Either DecodeError a
fieldAt arr base idx = decodeSlot arr (SlotWord (indexByteArray arr (base + idx)))

-- | Decode a NAMED object (kind 1) at WordOffset, verifying its wire name.
decodeNamedObject :: forall a. StepRecord a => ByteArray -> WordOffset -> Either DecodeError a
decodeNamedObject arr (WordOffset off) = do
  hdr <- readWord arr off
  let (kind, n) = unpackHeader hdr
  if kind /= 1 || n < 1
    then Left (DecodeError (WordOffset off) "expected NAMED record (kind 1)")
    else if off + 1 + n > wordCount arr
      then Left (DecodeError (WordOffset off) "NAMED record out of bounds")
      else do
        let nameSlot = SlotWord (indexByteArray arr (off + 1))
        case asRef nameSlot of
          Nothing -> Left (DecodeError (WordOffset off) "missing NAMED record name ref")
          Just nameOff -> do
            matched <- atomEquals arr 2 nameOff (recordWireName (Proxy @a))
            if matched
              then decodeRecord arr (off + 2) (n - 1)
              else Left (DecodeError nameOff "record wire name mismatch")

-- ============================================================================
-- Example STEP schema declarations (ZERO Generic, minimal generated LOC)
-- ============================================================================

newtype Label = Label ShortByteString
  deriving (Eq, Ord, Show)
  deriving StepSlot via StepText

newtype LengthMeasure = LengthMeasure Double
  deriving (Eq, Ord, Show)
  deriving StepSlot via Double

newtype LengthMeasureValue = LengthMeasureValue Double
  deriving (Eq, Ord, Show)
  deriving StepSlot via (StepTyped "LENGTH_MEASURE" Double)

newtype TransitionCode = TransitionCode Word8
  deriving (Eq, Ord, Show)
  deriving StepSlot via
    (StepEnum
      '[ '("DISCONTINUOUS", 0)
       , '("CONTINUOUS", 1)
       , '("CONT_SAME_GRADIENT", 2)
       , '("CONT_SAME_GRADIENT_SAME_CURVATURE", 3)
       ] Word8)

pattern Discontinuous, Continuous, ContSameGradient, ContSameGradientSameCurvature :: TransitionCode
pattern Discontinuous                 = TransitionCode 0
pattern Continuous                    = TransitionCode 1
pattern ContSameGradient              = TransitionCode 2
pattern ContSameGradientSameCurvature = TransitionCode 3
{-# COMPLETE Discontinuous, Continuous, ContSameGradient, ContSameGradientSameCurvature #-}

data CartesianPoint = CartesianPoint
  { cpName        :: !Label
  , cpCoordinates :: !(Double, Double, Double)
  } deriving (Eq, Show)

instance StepRecord CartesianPoint where
  recordWireName _ = "CARTESIAN_POINT"
  decodeRecord arr base n = do
    checkArity base 2 n
    CartesianPoint <$> fieldAt arr base 0 <*> fieldAt arr base 1

data Direction = Direction
  { dirName   :: !Label
  , dirRatios :: !(Double, Double, Double)
  } deriving (Eq, Show)

instance StepRecord Direction where
  recordWireName _ = "DIRECTION"
  decodeRecord arr base n = do
    checkArity base 2 n
    Direction <$> fieldAt arr base 0 <*> fieldAt arr base 1

data ColourRgb = ColourRgb
  { crName  :: !Label
  , crRed   :: !Double
  , crGreen :: !Double
  , crBlue  :: !Double
  } deriving (Eq, Show)

instance StepRecord ColourRgb where
  recordWireName _ = "COLOUR_RGB"
  decodeRecord arr base n = do
    checkArity base 4 n
    ColourRgb <$> fieldAt arr base 0 <*> fieldAt arr base 1
              <*> fieldAt arr base 2 <*> fieldAt arr base 3

data VertexPoint = VertexPoint
  { vpName     :: !Label
  , vpGeometry :: !(StepRef "POINT")
  } deriving (Eq, Show)

instance StepRecord VertexPoint where
  recordWireName _ = "VERTEX_POINT"
  decodeRecord arr base n = do
    checkArity base 2 n
    VertexPoint <$> fieldAt arr base 0 <*> fieldAt arr base 1

data Axis2Placement3d = Axis2Placement3d
  { a2pName         :: !Label
  , a2pLocation     :: !(StepRef "CARTESIAN_POINT")
  , a2pAxis         :: !(Maybe (StepRef "DIRECTION"))
  , a2pRefDirection :: !(Maybe (StepRef "DIRECTION"))
  } deriving (Eq, Show)

instance StepRecord Axis2Placement3d where
  recordWireName _ = "AXIS2_PLACEMENT_3D"
  decodeRecord arr base n = do
    checkArity base 4 n
    Axis2Placement3d <$> fieldAt arr base 0 <*> fieldAt arr base 1
                     <*> fieldAt arr base 2 <*> fieldAt arr base 3
