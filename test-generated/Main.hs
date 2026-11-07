{-# LANGUAGE OverloadedStrings, OverloadedRecordDot #-}
-- Author: Carter Schonwald
module Main (main) where

import Control.Monad (unless)
import qualified GeneratedNaming as Names
import qualified GeneratedNamingDecode as Read
import Stepladder.Model.Decoder (decodeBytes)

main :: IO ()
main = do
  value <- either (fail . show) pure (decodeBytes Read.decodeVector "(2.5,3.5,42)")
  unless (value.class_ == Names.Constructor_Value__CHOICE_uITEM 2.5 &&
      value.field_VECTOR__A_uB == Names.Type_A_uB 3.5 &&
      value.field_VECTOR__A_u_uB == Names.Type_A_u_uB 42)
    (fail "allocated field/type/constructor names did not preserve decoded values")
  choice <- either (fail . show) pure (decodeBytes Read.decodeChoice ".ITEM.")
  unless (choice == Names.Constructor_Alternative__CHOICE__ITEM)
    (fail "enum alternative collided with the numeric constructor")
  putStrLn "Generated naming: reserved fields, type collisions, constructor collisions and CAD Vector exports passed"
