{-# LANGUAGE BangPatterns, MagicHash, OverloadedStrings, RankNTypes #-}
module IndexedScalarLaws (runLaws) where

import Control.Monad (forM_, unless)
import Control.Monad.STE (handleSTE)
import Control.Monad.Trans.State.Strict (evalStateT)
import qualified Data.ByteString as B
import qualified Data.ByteString.Internal as B
import Data.Word (Word8)
import Foreign.ForeignPtr (withForeignPtr)
import Foreign.Ptr (plusPtr)
import GHC.Exts (Int(I#))
import qualified Stepladder.Internal.PDA.Build as R
import qualified Stepladder.Internal.PDA.Spans as P
import qualified Stepladder.Internal.PDA.String as String
import qualified Stepladder.Internal.Scalar.Decode as Scalar
import qualified StructuralTree as T

-- Direct node construction is intentional here: the complete structural pass
-- would reject these malformed comments before a field accessor was installed.
-- These laws exercise the bounded scalar runtime's own diagnostic contract.
atPath :: B.ByteString -> (forall s. R.Node -> R.Build s a) -> Either R.BuildError a
atPath bytes action = handleSTE id $ case B.length bytes of
  I# size ->
    let here = R.Field "value" (T.Count 0#)
          (R.Element (T.Count 2#) (R.Field "record" (T.Count 0#) R.Root))
        node = R.Node (T.Offset 0#) (T.Offset size) T.NoGroups here
    in evalStateT (action node)
      R.BuildState { R.source = bytes, R.destination = P.DestinationOffset 0#, R.spans = P.NoSpans }

sameStart :: B.ByteString -> Int -> B.ByteString -> IO Bool
sameStart source offset slice =
  let (sourceOwner, sourceOffset, _) = B.toForeignPtr source
      (sliceOwner, sliceOffset, _) = B.toForeignPtr slice
  in withForeignPtr sourceOwner $ \sourcePointer ->
       withForeignPtr sliceOwner $ \slicePointer ->
         pure (sourcePointer `plusPtr` (sourceOffset + offset) == slicePointer `plusPtr` sliceOffset)

physical :: Word8 -> Bool
physical c = c < 32 || c == 127

runLaws :: IO ()
runLaws = do
  -- These must remain slices of the input, not copied normalized spellings.
  forM_
    [ ("123\n\t\DEL", 0, "123"), (" \n123\n ", 2, "123")
    , ("123\n/* ignored */\n", 0, "123"), (".T.\r\n", 0, ".T.")
    , ("123\\N\\ \n", 0, "123") ] $ \(input, offset, expected) -> do
      value <- either (fail . show) pure (atPath input R.token)
      unless (value == expected) (fail "scalar token spelling changed")
      shared <- sameStart input offset value
      unless shared (fail "trailing physical controls copied a scalar token")
  value <- either (fail . show) pure (atPath "1\n23\r\n" R.token)
  unless (value == "123") (fail "embedded physical controls were retained")

  let pathError :: B.ByteString -> (forall s. R.Node -> R.Build s a) -> IO ()
      pathError input action = case atPath input action of
        Left err -> unless (R.errorPath err == ["record", "[2]", "value"])
          (fail ("accessor path lost: " ++ show err))
        Right _ -> fail "accepted unterminated comment"
  pathError "/*" (\node -> R.trivia node 0)
  pathError "/*" String.text
  pathError "'ok' /*" String.text

  -- Finite grammar enumeration, compared with the existing scalar decoder.
  -- No random seed, generated corpus, or end-to-end timing is involved.
  let pieces = ["", "abc", "''", "\\\\", "\\N\\", "\\F\\", "\\X\\1f",
                "\\X2\\006100e9\\X0\\", "\\X2\\d83dde00\\X0\\",
                "\\X4\\0001f600\\X0\\", "\\PB\\", "\\S\\'", B.pack [0xc3, 0xa9]]
      valid = ["'" <> first <> second <> "'" | first <- pieces, second <- pieces]
      controls = [B.take position input <> "\n" <> B.drop position input
                 | input <- take 5 (drop 6 valid), position <- [0 .. B.length input]]
      invalid = ["'\\X2\\D800\\X0\\'", "'\\X2\\DC00\\X0\\'", "'\\X4\\00110000\\X0\\'",
                 "'\\X2\\\\X0\\'", "'\\PZ\\'", "'\\X\\G0'", "'unterminated",
                 B.pack [39,0xc0,0xaf,39], B.pack [39,0xed,0xa0,0x80,39]]
  forM_ (valid ++ controls ++ invalid) $ \input -> do
    let expected = Scalar.decodeStringWith (const (Left ())) Right (B.filter (not . physical) input)
        actual = case R.buildValue String.text input of
          Left _ -> Left ()
          Right (value, buffer) -> Right (P.renderText buffer value)
    unless (actual == expected) (fail ("indexed string differs from scalar decoder: " ++ show input))
  putStrLn "Indexed scalar laws: shared token slices, embedded controls, accessor paths and finite string differential passed"
