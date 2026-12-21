{-# LANGUAGE OverloadedStrings, BangPatterns #-}
module Main (main) where

import Control.Monad (forM_, unless)
import Control.Exception (evaluate)
import Control.Monad.Primitive (unsafeIOToPrim)
import Data.List (isPrefixOf)
import qualified Stepladder.Internal.EventDecoder as E
import Control.Monad.STE
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import qualified Data.ByteString.Lazy as L
import qualified Data.ByteString.Builder as Builder
import qualified Data.Text as T
import qualified Data.Text.Encoding as Encoding
import Data.Text.Internal (Text(..))
import qualified Stepladder.Internal.StringPool as Pool
import Stepladder.Internal.Scalar.Decode (decodeStringWith)
import qualified Stepladder.AP214.Model as Model
import System.Mem (performGC)

assert :: String -> Bool -> IO ()
assert label good = unless good (fail label)

materialized :: Int -> [B.ByteString] -> Either String ([T.Text], (Int,Int,Int,Int))
materialized capacity strings = handleSTE id $ do
  pool <- Pool.newSized capacity
  values <- mapM (\bytes -> Pool.stage pool bytes 0 (B.length bytes) >>= either throwSTE pure) strings
  info <- Pool.statistics pool
  unsafeIOToPrim performGC
  Pool.finish pool
  Pool.finish pool
  pure (values, info)

only :: [a] -> a
only [value] = value
only _ = error "expected one test result"

main :: IO ()
main = do
  let literals = ["''", "'abc'", "'it''s'", "'\\\\'", "'\\N\\\\F\\'",
         "'\\X2\\03bb\\X0\\'", "'\\X4\\0001f600\\X0\\'", "'\\X2\\d83Dde00\\X0\\'",
         "'\\X\\e9'", "'a\r\nb'", Encoding.encodeUtf8 "'λ😀'", "'\\X2\\0000\\X0\\'"]
        ++ [C.pack ("'\\P" ++ [page] ++ "\\\\S\\" ++ [c] ++ "'") | page <- ['A'..'I'], c <- [' '..'~']]
        ++ [B.pack [39,c,39] | c <- [0..255]]
        ++ ["'\\X2\\D800\\X0\\'", "'\\X4\\00110000\\X0\\'", "'\\X2\\00eg\\X0\\'",
            "'\\X2\\0e4\\X0\\'", "'\\X2\\\\X0\\'", "'unterminated", "'a' 'b'", "$", "#1", "'\\ZZ\\'"]
  forM_ literals $ \token -> do
    let expected = decodeStringWith Left Right token
        actual = fmap (only . fst) (materialized 17 [token])
    assert ("pooled string meaning/diagnostic " ++ show token) (actual == expected)
  let valid = [token | token <- literals, Right _ <- [decodeStringWith Left Right token]]
      expected = traverse (decodeStringWith Left Right) (concat (replicate 3 valid))
      actual = materialized 31 (concat (replicate 3 valid))
  complete <- evaluate actual
  performGC
  assert "growth, owner changes, slab boundaries and replay order" (fmap fst complete == expected)
  let big = "'" <> B.replicate 100000 65 <> "'"
  assert "oversized string" (fmap (T.length . only . fst) (materialized 7 [big]) == Right 100000)
  let shared = "'abc''def'"
      sameOwner = handleSTE id $ do
        pool <- Pool.newSized 64
        a <- Pool.stage pool shared 0 5 >>= either throwSTE pure
        b <- Pool.stage pool shared 5 5 >>= either throwSTE pure
        -- Read representation metadata only; bytes remain private until finish.
        let Text _ ao al = a; Text _ bo bl = b
        info <- Pool.statistics pool
        Pool.finish pool
        pure (ao,al,bo,bl,a,b,info)
  assert "single owner, unboxed ranges and bump offsets"
    (sameOwner == Right (0,3,3,3,"abc","def",(1,2,6,64)))
  assert "empty text has no owner, range or slab"
    (materialized 17 ["''","'\\N\\'"] == Right (["",""],(0,0,0,0)))
  let prefix = "ISO-10303-21;HEADER;FILE_DESCRIPTION(('pool'),'2;1');FILE_NAME('x','',(''),(''),'','','');FILE_SCHEMA(('AUTOMOTIVE_DESIGN'));ENDSEC;DATA;"
      suffix = "ENDSEC;END-ISO-10303-21;"
      body = "#1=CARTESIAN_POINT('plain',(1.,2.,3.));#2=DIRECTION('\\X2\\03bb\\X0\\',(1.,0.,0.));#3=CARTESIAN_POINT($,(4.,5.,6.));#4=CARTESIAN_POINT('',(7.,8.,9.));#1=CARTESIAN_POINT('last',(0.,0.,0.));"
      source = prefix <> body <> suffix
      chunks n bytes | B.null bytes = []
                     | otherwise = let (a,b) = B.splitAt n bytes in a : chunks n b
  -- The reference must succeed independently. Comparing two Eithers alone
  -- would let matching failures masquerade as a successful chunking law.
  reference <- either (fail . ("direct reference failed: " ++) . show) pure (Model.readBytesDirect source)
  let expectedModel = L.toStrict (Builder.toLazyByteString (Model.encode reference))
  forM_ ([1..64] ++ [B.length source]) $ \width -> do
    candidate <- either (fail . ("valid chunked model failed: " ++) . show) pure
      (Model.readChunks (chunks width source))
    let actualModel = L.toStrict (Builder.toLazyByteString (Model.encode candidate))
    assert ("full model direct/event chunk width " ++ show width) (actualModel == expectedModel)
  forM_ ["'\\X2\\D800\\X0\\'", "'\\X4\\00110000\\X0\\'", "'\\ZZ\\'"] $ \bad -> do
    expectedError <- case decodeStringWith Left Right bad of
      Left message -> pure message
      Right _ -> fail "malformed test literal was accepted by scalar reference"
    let early = prefix <> "#1=CARTESIAN_POINT(" <> bad <> ",(1.,2.,3.));"
        broken = early <> "#2=BOGUS();" <> suffix
    forM_ [1,7,B.length broken] $ \width -> do
      let assertFirst result = case result of
            Left (E.InvalidScalar message) -> do
              assert "original string diagnostic" (expectedError `isPrefixOf` message)
              pure message
            Left other -> fail ("wrong first error: " ++ show other)
            Right _ -> fail "malformed model unexpectedly succeeded"
      withLater <- assertFirst (Model.readChunks (chunks width broken))
      withoutLater <- assertFirst (Model.readChunks (chunks width (early <> suffix)))
      assert "string error precedes later malformed record" (withLater == withoutLater)
  putStrLn (show (length literals) ++ " pooled string meanings/diagnostics, range replay, slab/owner growth, oversized/empty strings, full-model chunk partitions and error ordering passed")
