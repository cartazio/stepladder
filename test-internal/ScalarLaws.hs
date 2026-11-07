{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
module ScalarLaws (checkScalar) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString.Char8 as B
import qualified Data.Text.Encoding as T
import Stepladder.Codec (parseStepValue)
import Stepladder.Internal.Scalar (Scalar(..), ScalarCases(..), scalarCases, toValue)
import Stepladder.Internal.Scalar.Decode (decodeScalar, decodeScalarWith, decodeReference64With)

checkScalar :: IO ()
checkScalar = do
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
