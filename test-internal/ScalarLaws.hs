{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module ScalarLaws (checkScalar) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString.Char8 as B
import qualified Data.Text.Encoding as T
import Stepladder.Codec (parseStepValue)
import qualified Stepladder.Types as Surface
import Stepladder.Internal.Scalar (Scalar(..), ScalarCases(..), scalarCases, toValue)
import Stepladder.Internal.Scalar.Decode (decodeScalar, decodeScalarWith, decodeIntegerWith, decodeReference64With, decodeStringWith)

checkScalar :: IO ()
checkScalar = do
  forM_ [("'GrundgestellVerst\\X2\\00e4\\X0\\rker'", "GrundgestellVerst\x00e4rker"),
         ("'\\X4\\0001f600\\X0\\'", "\x1f600"),
         ("'\\X\\e9'", "\x00e9"),
         ("'\\X2\\d83Dde00\\X0\\'", "\x1f600")] $ \(token, expected) ->
    unless (decodeStringWith (const Nothing) Just token == Just expected)
      (fail ("exporter string escape meaning differs: " ++ show token))
  forM_ ["'\\X2\\d800\\X0\\'", "'\\X4\\00110000\\X0\\'",
         "'\\X2\\00eg\\X0\\'", "'\\X2\\0e4\\X0\\'"] $ \token ->
    unless (decodeStringWith (const Nothing) Just token == Nothing)
      (fail ("invalid exporter string escape accepted: " ++ show token))
  forM_ (map (B.pack . show) ([-512..512] :: [Integer]) ++
      ["+0", "-0", "+00042", "-00042", "9223372036854775807",
       "9223372036854775808", "-9223372036854775808", "-9223372036854775809",
       "18446744073709551616", "", "+", "--1", "1x", "1.0", "1E3",
       "#1", ".T.", "$", "*", "'x'", "(1)", "1 2"]) $ \token -> do
    let expected = case parseStepValue "selected integer oracle" (T.decodeUtf8 token) of
          Right (Surface.IntegerValue value) -> Just value
          _ -> Nothing
        small value = Just (toInteger value)
    unless (decodeIntegerWith Nothing small Just token == expected)
      (fail ("selected integer decoder differs: " ++ show token))
  unless (decodeIntegerWith False (== minBound) (const False) "-9223372036854775808")
    (fail "selected integer minimum did not use the Int64 continuation")
  forM_ ([B.pack ['\'', c, '\''] | c <- [' '..'~']] ++
      ["''", "'it''s a name'", "'\\X2\\03BB\\X0\\'", "'\\X4\\0001F600\\X0\\'",
       "'\\S\\D'", "'\\PA\\\\S\\D'", "'\\\\'", "'unterminated", "'a' 'b'",
       "'\\X2\\D800\\X0\\'", "\"0F\"", "#1", "1.0", ".T.", "$", "*"]) $ \token -> do
    let expected = case parseStepValue "selected string oracle" (T.decodeUtf8 token) of
          Right (Surface.StringValue value) -> Just value
          _ -> Nothing
    unless (decodeStringWith (const Nothing) Just token == expected)
      (fail ("selected string decoder differs: " ++ show token))
  forM_ ([B.pack ('#' : show n) | n <- [-512..512 :: Integer]] ++
      ["#9223372036854775807", "#9223372036854775808", "#0000000000000000000001",
       "#", "#+1", "#1x", "#1.0", "'x'", ".T.", "$", "*", "42", "#1 #2"]) $ \token -> do
    let expected = case decodeScalar token of
          Right (Reference64 n) -> Just n
          _ -> Nothing
    unless (decodeReference64With Nothing Just token == expected)
      (fail ("selected reference decoder differs: " ++ show token))
  forM_ [minBound, -1, 0, 1, maxBound] $ \n ->
    unless (decodeScalar (B.pack (show n)) == Right (Integer64 n))
      (fail "machine-sized integer was boxed as Integer")
  unless (decodeScalar "#9223372036854775807" == Right (Reference64 maxBound))
    (fail "machine-sized reference was boxed as Integer")
  let onlyReference = (fmap (\_ -> error "unselected scalar continuation evaluated") scalarCases)
        { referenceCase = Right }
  unless (decodeScalarWith Left onlyReference "#123" == Right 123)
    (fail "reference continuation did not receive its payload")
  unless (decodeScalarWith (const True)
      (fmap (\_ -> error "malformed token invoked a success continuation") scalarCases) "#12x")
    (fail "malformed token did not invoke failure")
  let literals = map (B.pack . show) ([-512..512] :: [Integer]) ++
        [ "$", "*", ".T.", ".UNSPECIFIED.", "#1", "#9223372036854775808"
        , "9223372036854775807", "9223372036854775808"
        , "-9223372036854775808", "-9223372036854775809"
        , "0.", "-0.0", "+1.25E-7", "1.E+300", "''", "'a''b'"
        , "'\\X2\\03BB\\X0\\'", "\"0F\"", "\"31\""
        ]
  forM_ literals $ \token -> do
    expected <- either (fail . show) pure (parseStepValue "scalar reference" (T.decodeUtf8 token))
    actual <- either fail pure (decodeScalar token)
    unless (toValue actual == expected) (fail ("scalar meaning differs: " ++ show token))
  -- In particular, the literal fallback must not admit recursive values.
  forM_ ["()", "(1,2)", "LENGTH_MEASURE(1.)", "#0", "#-1", "1E3", "1.0junk", "'a' 'b'", "\"3F\""] $ \token ->
    case decodeScalar token of
      Left _ -> pure ()
      Right _ -> fail ("not one scalar token: " ++ show token)
  putStrLn (show (length literals) ++ " scalar meanings and composite/malformed rejection checks passed")
