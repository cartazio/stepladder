{-# LANGUAGE GADTs, RankNTypes, OverloadedStrings, OverloadedRecordDot #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString as B
import qualified Data.ByteString.Builder as Build
import qualified Data.ByteString.Lazy as L
import Data.Primitive.PrimArray (primArrayToList)
import qualified Stepladder.Model.Decoder as Token
import qualified Stepladder.Model.EventDecoder as Event
import Stepladder.Model.Types (Ref(..), TextValue(..))
import qualified Stepladder.Model.Recovery as Recovery
import qualified SharedDomain as Domain
import qualified SharedOld as Old
import qualified SharedModern as Modern
import qualified SharedGeometry as Geometry
import qualified SharedAP203 as AP203
import qualified SharedAP214 as AP214
import qualified SharedAP242 as AP242
import Generate (checkGenerated)

data Wire a = Wire (Token.Decoder a) (forall s. Event.Decoder s a)
                   (a -> Either String Build.Builder)
data Fixture where
  Fixture :: String -> B.ByteString -> Wire a -> Wire a -> Wire a -> Fixture

bytes :: Build.Builder -> B.ByteString
bytes = L.toStrict . Build.toLazyByteString

save :: Wire a -> a -> IO B.ByteString
save (Wire _ _ encode) value = bytes <$> either fail pure (encode value)

readToken :: Wire a -> B.ByteString -> IO a
readToken (Wire decoder _ _) = either (fail . show) pure . Token.decodeBytes decoder

checkFixture :: Fixture -> IO ()
checkFixture (Fixture name input old middle modern) = do
  reference <- readToken modern input >>= save modern
  forM_ [old,middle,modern] $ \source -> do
    value <- readToken source input
    actual <- save modern value
    unless (actual == reference) (fail (name ++ ": token reader changed common value"))
    forM_ [old,middle,modern] $ \target -> do
      encoded <- save target value
      restored <- readToken target encoded >>= save modern
      unless (restored == reference) (fail (name ++ ": cross-edition save/load changed common value"))
    case source of Wire _ decoder _ ->
                    forM_ [0 .. B.length input] $ \split -> do
                      streamed <- either (fail . show) pure (Event.decodeCompleteArgumentChunks decoder
                        [B.take split input,B.empty,B.drop split input])
                      result <- save modern streamed
                      unless (result == reference) (fail (name ++ ": chunk boundary changed common value"))

main :: IO ()
main = do
  checkGenerated
  unless (length Old.fields_Sample == 4 && length Modern.fields_Sample == 5)
    (fail "diagnostic field count followed common storage instead of native wire layout")
  case Old.fields_Setting of
    [Recovery.Field owner label decoder] -> do
      unless (owner == "SETTING" && label == "AMOUNT") (fail "native diagnostic provenance changed")
      case Token.decodeBytes decoder "$" of
        Left _ -> pure ()
        Right _ -> fail "common optionality erased the old required-field diagnostic"
    _ -> fail "missing old setting field check"
  case Modern.fields_Setting of
    [Recovery.Field _ _ decoder] -> case Token.decodeBytes decoder "$" of
      Right () -> pure ()
      Left _ -> fail "modern optional field acquired an old required-field diagnostic"
    _ -> fail "missing modern setting field check"
  let oldSample = "('sample',(1.,2.5),7,#42)"
      newSample = "(7,'sample',$,#42,(1.,2.5))"
      checkSample value = unless
        (value.count == 7 && value.label == SuppliedText "sample" &&
         value.description == Nothing && value.link == Just (Ref 42) &&
         primArrayToList value.point == [Domain.Distance 1,Domain.Distance 2.5])
        (fail "older layout did not construct the common newer datatype")
  loaded <- either (fail . show) pure (Token.decodeBytes Old.decodeToken_Sample oldSample)
  checkSample loaded
  loadedModern <- either (fail . show) pure (Token.decodeBytes Modern.decodeToken_Sample newSample)
  checkSample loadedModern
  forM_ [0 .. B.length oldSample] $ \split -> do
    value <- either (fail . show) pure (Event.decodeCompleteArgumentChunks Old.decodeEvent_Sample
      [B.take split oldSample,B.empty,B.drop split oldSample])
    checkSample value
  forM_ [(Old.encode_Sample,Old.decodeToken_Sample),(Modern.encode_Sample,Modern.decodeToken_Sample)] $ \(encode,decode) -> do
    encoded <- bytes <$> either fail pure (encode loaded)
    restored <- either (fail . show) pure (Token.decodeBytes decode encoded)
    checkSample restored
  let enriched = Domain.Sample 7 (SuppliedText "sample") (Just (SuppliedText "extra"))
        (Just (Ref 42)) loaded.point
  case Old.encode_Sample enriched of
    Left message | not (null message) -> pure ()
    _ -> fail "old writer silently dropped new information"
  case Old.encode_Setting (Domain.Setting Nothing) of
    Left _ -> pure ()
    _ -> fail "old writer fabricated a missing required value"
  unless (fmap bytes (Modern.encode_Setting (Domain.Setting Nothing)) == Right "($)")
    (fail "modern writer lost optionality")
  setting <- either (fail . show) pure (Token.decodeBytes Old.decodeToken_Setting "(42)")
  unless (setting.amount == Just 42 && fmap bytes (Old.encode_Setting setting) == Right "(42)")
    (fail "required-to-optional embedding failed")
  renamed <- either (fail . show) pure (Token.decodeBytes Old.decodeToken_OldName "(71)")
  unless (renamed.newField == 71 && fmap bytes (Old.encode_OldName renamed) == Right "(71)")
    (fail "explicit entity/field rename failed")
  empty <- either (fail . show) pure (Token.decodeBytes Old.decodeToken_Empty "()")
  unless (fmap bytes (Modern.encode_Empty empty) == Right "()") (fail "empty entity mapping failed")
  forM_ [0..20] $ \split -> do
    narrowed <- either (fail . show) pure (Event.decodeCompleteArgumentChunks Old.decodeEvent_Narrowed
      [B.take split "(9007199254740993.0)",B.drop split "(9007199254740993.0)"])
    unless (narrowed.amount == 9007199254740993 &&
      fmap bytes (Modern.encode_Narrowed narrowed) == Right "(9007199254740993)")
      (fail "mapping lost exact inherited NUMBER-to-INTEGER decoding")
  choice <- either (fail . show) pure (Token.decodeBytes Old.decodeToken_ChoiceBox "(DISTANCE(2.),.ON.)")
  unless (choice.mode == Domain.StateOn && choice.payload == Domain.ChoiceDistance (Domain.Distance 2))
    (fail "SELECT/enum declaration ordering changed the common value")
  modernChoice <- bytes <$> either fail pure (Modern.encode_ChoiceBox choice)
  unless (B.isPrefixOf "(.ON.,DISTANCE(" modernChoice) (fail "writer used old field order for modern choice")
  forM_ [0..B.length modernChoice] $ \split -> do
    restored <- either (fail . show) pure (Event.decodeCompleteArgumentChunks Modern.decodeEvent_ChoiceBox
      [B.take split modernChoice,B.empty,B.drop split modernChoice])
    unless (restored.payload == choice.payload && restored.mode == choice.mode) (fail "SELECT chunk mapping failed")
  computed <- either (fail . show) pure (Token.decodeBytes Old.decodeToken_ComputedSample "(*)")
  unless (computed.extra == Nothing && fmap bytes (Old.encode_ComputedSample computed) == Right "(*)" &&
      fmap bytes (Modern.encode_ComputedSample computed) == Right "(*,$)")
    (fail "computed marker was confused with a supplied or missing field")
  let wideInput = "(1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20)"
  wide <- either (fail . show) pure (Token.decodeBytes Old.decodeToken_Wide wideInput)
  unless (wide.commonWideBase.f01 == 1 && wide.commonWideBase.f18 == 18 &&
    wide.tailA == 19 && wide.tailB == 20 && wide.extra == Nothing &&
    fmap bytes (Old.encode_Wide wide) == Right wideInput)
    (fail "wide-record grouping followed the wire schema instead of the common datatype")
  forM_ [0..B.length wideInput] $ \split -> do
    streamed <- either (fail . show) pure (Event.decodeCompleteArgumentChunks Old.decodeEvent_Wide
      [B.take split wideInput,B.empty,B.drop split wideInput])
    unless (fmap bytes (Old.encode_Wide streamed) == Right wideInput) (fail "wide record chunk mapping failed")
  forM_ geometryFixtures checkFixture
  point <- either (fail . show) pure (Token.decodeBytes AP203.decodeToken_CartesianPoint "('p',(1.,2.,3.))")
  unless (primArrayToList point.coordinates == map Geometry.LengthMeasure [1,2,3])
    (fail "real AP203 coordinates did not land in the AP242 datatype")
  putStrLn "Shared datatypes: reorder, inherited refactoring, optional enrichment, rename, empty records and exact numeric narrowing passed"
  putStrLn "Real STEP: fourteen AP203/AP214/AP242 entity families share AP242 datatypes; cross-edition token round trips and every event chunk split passed"

geometryFixtures :: [Fixture]
geometryFixtures =
  [ Fixture "CartesianPoint" "('p',(1.,2.,3.))"
      (Wire AP203.decodeToken_CartesianPoint AP203.decodeEvent_CartesianPoint AP203.encode_CartesianPoint)
      (Wire AP214.decodeToken_CartesianPoint AP214.decodeEvent_CartesianPoint AP214.encode_CartesianPoint)
      (Wire AP242.decodeToken_CartesianPoint AP242.decodeEvent_CartesianPoint AP242.encode_CartesianPoint)
  , Fixture "Direction" "('d',(1.,0.,0.))"
      (Wire AP203.decodeToken_Direction AP203.decodeEvent_Direction AP203.encode_Direction)
      (Wire AP214.decodeToken_Direction AP214.decodeEvent_Direction AP214.encode_Direction)
      (Wire AP242.decodeToken_Direction AP242.decodeEvent_Direction AP242.encode_Direction)
  , Fixture "Vector" "('v',#2,3.)"
      (Wire AP203.decodeToken_Vector AP203.decodeEvent_Vector AP203.encode_Vector)
      (Wire AP214.decodeToken_Vector AP214.decodeEvent_Vector AP214.encode_Vector)
      (Wire AP242.decodeToken_Vector AP242.decodeEvent_Vector AP242.encode_Vector)
  , Fixture "Axis1Placement" "('a',#1,#2)"
      (Wire AP203.decodeToken_Axis1Placement AP203.decodeEvent_Axis1Placement AP203.encode_Axis1Placement)
      (Wire AP214.decodeToken_Axis1Placement AP214.decodeEvent_Axis1Placement AP214.encode_Axis1Placement)
      (Wire AP242.decodeToken_Axis1Placement AP242.decodeEvent_Axis1Placement AP242.encode_Axis1Placement)
  , Fixture "Axis2Placement2D" "('a',#1,$)"
      (Wire AP203.decodeToken_Axis2Placement2D AP203.decodeEvent_Axis2Placement2D AP203.encode_Axis2Placement2D)
      (Wire AP214.decodeToken_Axis2Placement2D AP214.decodeEvent_Axis2Placement2D AP214.encode_Axis2Placement2D)
      (Wire AP242.decodeToken_Axis2Placement2D AP242.decodeEvent_Axis2Placement2D AP242.encode_Axis2Placement2D)
  , Fixture "Axis2Placement3D" "('a',#1,#2,#3)"
      (Wire AP203.decodeToken_Axis2Placement3D AP203.decodeEvent_Axis2Placement3D AP203.encode_Axis2Placement3D)
      (Wire AP214.decodeToken_Axis2Placement3D AP214.decodeEvent_Axis2Placement3D AP214.encode_Axis2Placement3D)
      (Wire AP242.decodeToken_Axis2Placement3D AP242.decodeEvent_Axis2Placement3D AP242.encode_Axis2Placement3D)
  , Fixture "Line" "('l',#1,#2)"
      (Wire AP203.decodeToken_Line AP203.decodeEvent_Line AP203.encode_Line)
      (Wire AP214.decodeToken_Line AP214.decodeEvent_Line AP214.encode_Line)
      (Wire AP242.decodeToken_Line AP242.decodeEvent_Line AP242.encode_Line)
  , Fixture "Circle" "('c',#1,2.)"
      (Wire AP203.decodeToken_Circle AP203.decodeEvent_Circle AP203.encode_Circle)
      (Wire AP214.decodeToken_Circle AP214.decodeEvent_Circle AP214.encode_Circle)
      (Wire AP242.decodeToken_Circle AP242.decodeEvent_Circle AP242.encode_Circle)
  , Fixture "Ellipse" "('e',#1,3.,2.)"
      (Wire AP203.decodeToken_Ellipse AP203.decodeEvent_Ellipse AP203.encode_Ellipse)
      (Wire AP214.decodeToken_Ellipse AP214.decodeEvent_Ellipse AP214.encode_Ellipse)
      (Wire AP242.decodeToken_Ellipse AP242.decodeEvent_Ellipse AP242.encode_Ellipse)
  , Fixture "Plane" "('p',#1)"
      (Wire AP203.decodeToken_Plane AP203.decodeEvent_Plane AP203.encode_Plane)
      (Wire AP214.decodeToken_Plane AP214.decodeEvent_Plane AP214.encode_Plane)
      (Wire AP242.decodeToken_Plane AP242.decodeEvent_Plane AP242.encode_Plane)
  , Fixture "CylindricalSurface" "('s',#1,2.)"
      (Wire AP203.decodeToken_CylindricalSurface AP203.decodeEvent_CylindricalSurface AP203.encode_CylindricalSurface)
      (Wire AP214.decodeToken_CylindricalSurface AP214.decodeEvent_CylindricalSurface AP214.encode_CylindricalSurface)
      (Wire AP242.decodeToken_CylindricalSurface AP242.decodeEvent_CylindricalSurface AP242.encode_CylindricalSurface)
  , Fixture "ConicalSurface" "('s',#1,2.,0.5)"
      (Wire AP203.decodeToken_ConicalSurface AP203.decodeEvent_ConicalSurface AP203.encode_ConicalSurface)
      (Wire AP214.decodeToken_ConicalSurface AP214.decodeEvent_ConicalSurface AP214.encode_ConicalSurface)
      (Wire AP242.decodeToken_ConicalSurface AP242.decodeEvent_ConicalSurface AP242.encode_ConicalSurface)
  , Fixture "SphericalSurface" "('s',#1,2.)"
      (Wire AP203.decodeToken_SphericalSurface AP203.decodeEvent_SphericalSurface AP203.encode_SphericalSurface)
      (Wire AP214.decodeToken_SphericalSurface AP214.decodeEvent_SphericalSurface AP214.encode_SphericalSurface)
      (Wire AP242.decodeToken_SphericalSurface AP242.decodeEvent_SphericalSurface AP242.encode_SphericalSurface)
  , Fixture "ToroidalSurface" "('s',#1,3.,1.)"
      (Wire AP203.decodeToken_ToroidalSurface AP203.decodeEvent_ToroidalSurface AP203.encode_ToroidalSurface)
      (Wire AP214.decodeToken_ToroidalSurface AP214.decodeEvent_ToroidalSurface AP214.encode_ToroidalSurface)
      (Wire AP242.decodeToken_ToroidalSurface AP242.decodeEvent_ToroidalSurface AP242.encode_ToroidalSurface)
  ]
