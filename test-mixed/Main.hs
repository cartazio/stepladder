{-# LANGUAGE GADTs, OverloadedStrings, OverloadedRecordDot #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString as B
import qualified Data.ByteString.Builder as Builder
import qualified Data.ByteString.Lazy as Lazy
import qualified Data.Map.Strict as Map
import qualified Stepladder.Model.Instances as Instances
import qualified Stepladder.Mixed.Model as Model
import qualified Stepladder.AP203.Dispatch as AP203
import qualified Stepladder.AP203 as Domain203
import qualified Stepladder.AP214.Dispatch as AP214
import qualified Stepladder.Model.Schema as S
import Stepladder.Model.Types (Ref(..))

save :: Model.Model -> B.ByteString
save = Lazy.toStrict . Builder.toLazyByteString . Model.encode

main :: IO ()
main = do
  let source = "ISO-10303-21;HEADER;\nFILE_DESCRIPTION(('mixed vocabulary'),'2;1');\n" <>
        "FILE_NAME('model','2026-11-07',('Carter'),(''),'stepladder','','');\n" <>
        "FILE_SCHEMA(('CONFIG_CONTROL_DESIGN'));\nENDSEC;\nDATA;" <>
        "#1=CC_DESIGN_DATE_AND_TIME_ASSIGNMENT(#2,#3,(#4));" <>
        "#5=DESIGN_CONTEXT('',#6,'design');#7=MECHANICAL_CONTEXT('',#6,'mechanical');" <>
        "#8=MECHANICAL_DESIGN_GEOMETRIC_PRESENTATION_REPRESENTATION('',(#9),#10);" <>
        "#9=CARTESIAN_POINT($,(1.,2.,3.));" <>
        "#11=(REPRESENTATION_RELATIONSHIP($,$,#12,#13)" <>
        "REPRESENTATION_RELATIONSHIP_WITH_TRANSFORMATION(#14)SHAPE_REPRESENTATION_RELATIONSHIP());" <>
        "ENDSEC;END-ISO-10303-21;"
  direct <- either (fail . show) pure (Model.readBytesDirect source)
  unless (save direct == source) (fail ("typed schema composition output: " ++ show (save direct)))
  case Map.lookup 1 (Instances.unique (snd direct)) of
    Just (S.Simple (S.Extension AP203.IsCcDesignDateAndTimeAssignment)
          (Domain203.CcDesignDateAndTimeAssignment date role _)) ->
      unless (date == Ref 2 && role == Ref 3)
        (fail "AP203 assignment operands changed")
    _ -> fail "AP203 extension was not constructed as its actual domain type"
  case Map.lookup 9 (Instances.unique (snd direct)) of
    Just (S.Simple (S.Primary AP214.IsCartesianPoint) _) -> pure ()
    _ -> fail "overlapping name did not select the primary schema"
  forM_ [0 .. B.length source] $ \split -> do
    streamed <- either (fail . show) pure
      (Model.readCompleteChunks [B.take split source, B.empty, B.drop split source])
    unless (save streamed == source) (fail "mixed direct/evented model mismatch")
  restored <- either (fail . show) pure (Model.readCompleteChunks [save direct])
  unless (save restored == source) (fail "mixed model canonical round trip failed")
  putStrLn "Mixed typed schemas: original domain indices, primary selection, every chunk split and round trip passed"
