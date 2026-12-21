{-# LANGUAGE MagicHash, OverloadedStrings, BangPatterns #-}
module Main where

import qualified IndexedScalarLaws
import Control.Monad (unless)
import Control.Monad.STE (handleSTE)
import qualified Data.Primitive.PrimArray as A
import qualified Data.Primitive.SmallArray as S
import qualified Data.Text as T
import qualified Data.ByteString as B
import qualified Data.ByteString.Builder as Builder
import qualified Stepladder.AP214 as D
import qualified Stepladder.AP214.Wip as W
import qualified Stepladder.AP214.IndexedBuild as Build
import qualified Stepladder.AP214.IndexedModel as Indexed
import qualified Stepladder.AP214.Model as Native
import qualified Stepladder.Model.Types as M
import qualified Stepladder.Internal.PDA.Spans as P
import qualified Stepladder.Internal.PDA.Build as Runtime
import qualified Stepladder.Internal.PDA.String as String

main :: IO ()
main = do
  -- Destinations are in encounter order; stack traversal is the opposite.
  -- The decoded UTF-8 scalar has no separately allocated source Text/array.
  strings <- either fail pure $ handleSTE id $
    P.materialize "firstSECOND" (P.DestinationOffset 15#)
      (P.EmitUtf8 (P.DestinationOffset 11#) 2157486064## (P.ByteWidth 4#)
        (P.CopySpan (P.DestinationOffset 5#) (P.SourceOffset 5#) (P.ByteWidth 6#)
          (P.CopySpan (P.DestinationOffset 0#) (P.SourceOffset 0#) (P.ByteWidth 5#) P.NoSpans)))
  let first = W.WipLabel (P.SuppliedTextSpan (P.DestinationOffset 0#) (P.ByteWidth 5#))
      second = W.WipText (P.SuppliedTextSpan (P.DestinationOffset 5#) (P.ByteWidth 6#))
      point = W.WipCartesianPoint first (A.primArrayFromList [D.LengthMeasure 1, D.LengthMeasure 2])
  case W.renderCartesianPoint strings point of
    D.CartesianPoint (D.Label name) coordinates -> do
      unless (name == M.SuppliedText "first") (fail "rendered label")
      unless (A.primArrayToList coordinates == [D.LengthMeasure 1, D.LengthMeasure 2])
        (fail "rendered coordinates")
  unless (W.renderText strings second == D.Text (M.SuppliedText "SECOND"))
    (fail "reverse span walk changed order")
  unless (P.renderText strings (P.TextSpan (P.DestinationOffset 11#) (P.ByteWidth 4#)) == T.singleton '\x1f600')
    (fail "UTF-8 literal bytes")
  let empty = W.WipLabel (P.SuppliedTextSpan (P.DestinationOffset 0#) (P.ByteWidth 0#))
      absent = W.WipLabel P.MissingTextSpan
  unless (W.renderLabel strings empty == D.Label (M.SuppliedText T.empty) &&
          W.renderLabel strings absent == D.Label M.MissingText)
    (fail "empty and absent text were conflated")
  let selected = W.WipMeasureValueDescriptiveMeasure
        (W.WipDescriptiveMeasure (P.SuppliedTextSpan (P.DestinationOffset 0#) (P.ByteWidth 5#)))
  case W.renderMeasureValue strings selected of
    D.MeasureValueDescriptiveMeasure (D.DescriptiveMeasure text) ->
      unless (text == M.SuppliedText "first") (fail "pending SELECT child")
    _ -> fail "SELECT tag changed"
  let header = W.WipFileDescription
        (S.smallArrayFromList [P.TextSpan (P.DestinationOffset 0#) (P.ByteWidth 5#)])
        (P.TextSpan (P.DestinationOffset 5#) (P.ByteWidth 6#))
  W.renderFileDescription strings header `seq` pure ()
  indexedLaws
  IndexedScalarLaws.runLaws
  putStrLn "PDA payloads: generated typed WIP -> native; absent/empty; SELECT; header aggregate; LIFO spans and UTF-8 emission passed"

indexedLaws :: IO ()
indexedLaws = do
  let literal input expected = case Runtime.buildValue String.text input of
        Left err -> fail (show err)
        Right (value, buffer) -> unless (P.renderText buffer value == expected)
          (fail ("indexed string: " ++ show input))
  mapM_ (uncurry literal)
    [ ("''", ""), ("'a''b'", "a'b"), ("'a\\\\b'", "a\\b")
    , ("'\\X2\\D83DDE00\\X0\\'", T.singleton '\x1f600')
    , ("'\\X4\\0001f600\\X0\\'", T.singleton '\x1f600')
    , ("'A\nB\\N\\C'", "ABC"), ("'\\X\\e9'", T.singleton '\xe9')
    , (B.pack [39, 0xc3, 10, 0xa9, 39], T.singleton '\xe9') ]
  mapM_ (\input -> case Runtime.buildValue String.text input of
    Left _ -> pure ()
    Right _ -> fail ("accepted invalid string " ++ show input))
    ["'\\X2\\D800\\X0\\'", "'\\X4\\00110000\\X0\\'", "'\\X2\\\\X0\\'", B.pack [39,0xc0,0xaf,39]]
  case Runtime.buildValue Build.buildCartesianPoint "('point',(1.,2.,3.))" of
    Left err -> fail (show err)
    Right (value, buffer) -> case W.renderCartesianPoint buffer value of
      D.CartesianPoint (D.Label name) coordinates ->
        unless (name == M.SuppliedText "point" &&
                A.primArrayToList coordinates == map D.LengthMeasure [1,2,3])
          (fail "indexed constructor-shaped point builder")
  case Runtime.buildValue Build.buildMeasureValue "DESCRIPTIVE_MEASURE('nested')" of
    Left err -> fail (show err)
    Right (value, buffer) -> case W.renderMeasureValue buffer value of
      D.MeasureValueDescriptiveMeasure (D.DescriptiveMeasure text) ->
        unless (text == M.SuppliedText "nested") (fail "indexed named SELECT payload")
      _ -> fail "indexed SELECT constructor"
  let input = "ISO-10303-21;HEADER;FILE_DESCRIPTION(('unit'),'2;1');FILE_NAME('a','',(''),(''),'','','');FILE_SCHEMA(('AUTOMOTIVE_DESIGN'));ENDSEC;DATA;#1=CARTESIAN_POINT('first',(1.,2.,3.));#2=DIRECTION('',(0.,0.,1.));#1=CARTESIAN_POINT('last',(4.,5.,6.));ENDSEC;END-ISO-10303-21;"
  indexed <- either (fail . show) pure (Indexed.readBytes input)
  native <- either (fail . show) pure (Native.readChunks [input])
  unless (Builder.toLazyByteString (Indexed.encode indexed) == Builder.toLazyByteString (Native.encode native))
    (fail "indexed exchange differs from native: header, source order, duplicate identity")
  putStrLn "Indexed unit laws: strings, scalar rejection, point, SELECT, complete exchange and last-definition identity passed"
