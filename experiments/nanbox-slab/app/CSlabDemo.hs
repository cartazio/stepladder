{-# LANGUAGE OverloadedStrings #-}

-- | End-to-end Haskell demo: zero-copy C pre-syntax FFI + smeared segment-by-segment
-- decoding into managed Haskell values (CodecVia types) with immediate C segment release.
module Main (main) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Short as SBS
import Data.Word (Word64)
import Foreign.Ptr (Ptr)
import Foreign.Storable (peekElemOff)
import GHC.Clock (getMonotonicTimeNSec)
import qualified MappedFile
import Stepladder.Syntax.CSlab
import Stepladder.Syntax.CodecVia
import Stepladder.Syntax.Slot
import System.Environment (getArgs)
import System.Exit (die)
import Text.Printf (printf)

data Stats = Stats
  { stPoints      :: !Int
  , stDirections  :: !Int
  , stColours     :: !Int
  , stVertices    :: !Int
  , stAxes        :: !Int
  , stOther       :: !Int
  , stMinX        :: !Double
  , stMaxX        :: !Double
  , stMinY        :: !Double
  , stMaxY        :: !Double
  , stMinZ        :: !Double
  , stMaxZ        :: !Double
  , stRefSum      :: !Word64
  , stLabelBytes  :: !Int
  }

emptyStats :: Stats
emptyStats = Stats 0 0 0 0 0 0 big (-big) big (-big) big (-big) 0 0
  where big = 1e300

decodeSegment :: CSegment -> Stats -> IO Stats
decodeSegment seg initSt =
  withCSegment seg $ \slab@(PtrSlab base _) entsPtr nEnts ->
    go base slab entsPtr nEnts 0 initSt
  where
    go :: Ptr Word64 -> PtrSlab -> Ptr Word64 -> Int -> Int -> Stats -> IO Stats
    go !base !slab !entsPtr !nEnts !i !st
      | i >= nEnts = pure st
      | otherwise = do
          assignSlot <- SlotWord <$> peekElemOff entsPtr i
          case asRef assignSlot of
            Nothing -> die ("bad ASSIGNMENT slot at " ++ show i)
            Just (WordOffset aOff) -> do
              -- ASSIGNMENT (kind 11): p[1] = #id box, p[2] = record ref
              recSlot <- SlotWord <$> peekElemOff base (aOff + 2)
              case asRef recSlot of
                Nothing -> go base slab entsPtr nEnts (i + 1) st { stOther = stOther st + 1 }
                Just (WordOffset rOff) -> do
                  rHdr <- peekElemOff base rOff
                  let (rKind, rCnt) = unpackHeader rHdr
                  if rKind /= 1 || rCnt < 1
                    then go base slab entsPtr nEnts (i + 1) st { stOther = stOther st + 1 }
                    else do
                      nameSlot <- SlotWord <$> peekElemOff base (rOff + 1)
                      case asRef nameSlot of
                        Nothing -> die "missing record name ref"
                        Just nameOff -> do
                          (_, nameLen) <- ptrAtomHeader slab nameOff
                          let argsBase = rOff + 2
                              arity    = rCnt - 1
                          st' <- dispatch slab nameOff nameLen argsBase arity st
                          go base slab entsPtr nEnts (i + 1) st'

    dispatch !slab !nameOff !nameLen !argsBase !arity !st =
      case nameLen of
        15 -> do
          isCP <- ptrAtomEquals slab 2 nameOff "CARTESIAN_POINT"
          if isCP
            then do
              e <- ptrDecodeCartesianPoint slab argsBase arity
              case e of
                Left err -> die ("CARTESIAN_POINT decode error: " ++ show err)
                Right (CartesianPoint (Label l) (x, y, z)) ->
                  pure st
                    { stPoints     = stPoints st + 1
                    , stMinX       = min (stMinX st) x
                    , stMaxX       = max (stMaxX st) x
                    , stMinY       = min (stMinY st) y
                    , stMaxY       = max (stMaxY st) y
                    , stMinZ       = min (stMinZ st) z
                    , stMaxZ       = max (stMaxZ st) z
                    , stLabelBytes = stLabelBytes st + SBS.length l
                    }
            else pure st { stOther = stOther st + 1 }
        9 -> do
          isDir <- ptrAtomEquals slab 2 nameOff "DIRECTION"
          if isDir
            then do
              e <- ptrDecodeDirection slab argsBase arity
              case e of
                Left err -> die ("DIRECTION decode error: " ++ show err)
                Right (Direction (Label l) (x, y, z)) ->
                  let !_ = x + y + z
                  in pure st
                    { stDirections = stDirections st + 1
                    , stLabelBytes = stLabelBytes st + SBS.length l
                    }
            else pure st { stOther = stOther st + 1 }
        10 -> do
          isCol <- ptrAtomEquals slab 2 nameOff "COLOUR_RGB"
          if isCol
            then do
              e <- ptrDecodeColourRgb slab argsBase arity
              case e of
                Left err -> die ("COLOUR_RGB decode error: " ++ show err)
                Right (ColourRgb (Label l) r g b) ->
                  let !_ = r + g + b
                  in pure st
                    { stColours    = stColours st + 1
                    , stLabelBytes = stLabelBytes st + SBS.length l
                    }
            else pure st { stOther = stOther st + 1 }
        12 -> do
          isVP <- ptrAtomEquals slab 2 nameOff "VERTEX_POINT"
          if isVP
            then do
              e <- ptrDecodeVertexPoint slab argsBase arity
              case e of
                Left err -> die ("VERTEX_POINT decode error: " ++ show err)
                Right (VertexPoint (Label l) (StepRef refId)) ->
                  pure st
                    { stVertices   = stVertices st + 1
                    , stRefSum     = stRefSum st + refId
                    , stLabelBytes = stLabelBytes st + SBS.length l
                    }
            else pure st { stOther = stOther st + 1 }
        18 -> do
          isAx <- ptrAtomEquals slab 2 nameOff "AXIS2_PLACEMENT_3D"
          if isAx
            then do
              e <- ptrDecodeAxis2Placement3d slab argsBase arity
              case e of
                Left err -> die ("AXIS2_PLACEMENT_3D decode error: " ++ show err)
                Right (Axis2Placement3d (Label l) (StepRef loc) mAx mRef) ->
                  let extra = maybe 0 unStepRef mAx + maybe 0 unStepRef mRef
                  in pure st
                    { stAxes       = stAxes st + 1
                    , stRefSum     = stRefSum st + loc + extra
                    , stLabelBytes = stLabelBytes st + SBS.length l
                    }
            else pure st { stOther = stOther st + 1 }
        _ -> pure st { stOther = stOther st + 1 }

main :: IO ()
main = do
  -- Quick FFI error-handling check (ensuring C errors return Left cleanly, never exit())
  badRes <- loadCSegmentedSlab defaultCLoadOptions "ISO-10303-21;HEADER;ENDSEC;DATA;#0=A();ENDSEC;END-ISO-10303-21;"
  case badRes of
    Left (PreSyntaxError ErrNumeric _ _) -> pure ()
    other -> die ("unexpected badRes: " ++ show (fmap csegTotalEntities other))

  args <- getArgs
  (threads, path) <- case args of
    [p]    -> pure (8, p)
    [t, p] -> pure (read t, p)
    _      -> die "usage: step-cslab-demo [THREADS] INPUT.step"

  t0 <- getMonotonicTimeNSec
  bs <- MappedFile.readFile path
  tMap <- getMonotonicTimeNSec

  let opts = defaultCLoadOptions { cOptThreads = threads, cOptCpu0 = 8 }
  res <- loadCSegmentedSlab opts bs
  tC <- getMonotonicTimeNSec

  slab <- case res of
    Left err -> die ("C pre-syntax error: " ++ show err)
    Right s  -> pure s

  -- Stream segment by segment, immediately freeing each C segment's memory!
  let streamSegs [] !st = pure st
      streamSegs (seg : rest) !st = do
        st' <- decodeSegment seg st
        releaseCSegment seg
        streamSegs rest st'

  finalSt <- streamSegs (csegSegments slab) emptyStats
  tEnd <- getMonotonicTimeNSec

  let nBytes = B.length bs
      mapS = fromIntegral (tMap - t0) / 1e9 :: Double
      cS   = fromIntegral (tC - tMap) / 1e9 :: Double
      hsS  = fromIntegral (tEnd - tC) / 1e9 :: Double
      totS = fromIntegral (tEnd - t0) / 1e9 :: Double
      decoded = stPoints finalSt + stDirections finalSt + stColours finalSt
              + stVertices finalSt + stAxes finalSt
  printf "input=%s (%d bytes, %d C segments)\n" path nBytes (length (csegSegments slab))
  printf "mmap=%.4fs  c_presyntax=%.4fs (%.1f MB/s)  hs_decode+release=%.4fs  total=%.4fs (%.1f MB/s)\n"
    mapS cS (fromIntegral nBytes / cS / 1e6) hsS totS (fromIntegral nBytes / totS / 1e6)
  printf "entities=%d  decoded_typed=%d (points=%d dirs=%d colours=%d vertices=%d axes=%d)  other=%d\n"
    (csegTotalEntities slab) decoded
    (stPoints finalSt) (stDirections finalSt) (stColours finalSt)
    (stVertices finalSt) (stAxes finalSt) (stOther finalSt)
  printf "bbox_x=[%.3f, %.3f]  bbox_y=[%.3f, %.3f]  bbox_z=[%.3f, %.3f]  ref_sum=%d  label_bytes=%d\n"
    (stMinX finalSt) (stMaxX finalSt) (stMinY finalSt) (stMaxY finalSt)
    (stMinZ finalSt) (stMaxZ finalSt) (stRefSum finalSt) (stLabelBytes finalSt)
