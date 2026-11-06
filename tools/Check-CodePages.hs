-- Author: Carter Schonwald
-- Check the generated Haskell table against the retained Unicode source files.
-- Compile with the staged CodePage.hs in the project's Cabal environment.
module Main (main) where

import Control.Monad (forM_, unless)
import Data.Char (chr)
import Data.Maybe (mapMaybe)
import Stepladder.Internal.CodePage (pageCharacter)
import System.Environment (getArgs)
import System.FilePath ((</>))
import Text.Read (readMaybe)

main :: IO ()
main = do
  arguments <- getArgs
  directory <- case arguments of
    [path] -> pure path
    _ -> fail "Usage: check-code-pages MAPPING_DIRECTORY"
  forM_ [1..9] $ \page -> do
    source <- readFile (directory </> ("8859-" ++ show page ++ ".TXT"))
    let mappings = mapMaybe mappingLine (lines source)
    forM_ [32..126] $ \payload -> do
      let expected = chr <$> lookup (payload + 128) mappings
      unless (pageCharacter page payload == expected)
        (fail ("Generated table mismatch: " ++ show (page, payload)))
    forM_ [minBound, 31, 127, maxBound] $ \payload ->
      unless (pageCharacter page payload == Nothing) (fail "Payload bounds failure")
  forM_ [minBound, 0, 10, maxBound] $ \page ->
    unless (pageCharacter page 32 == Nothing) (fail "Page bounds failure")
  putStrLn "855 native Haskell page mappings and all table boundaries verified"

mappingLine :: String -> Maybe (Int, Int)
mappingLine line = case words (takeWhile (/= '#') line) of
  [byte, codepoint] -> (,) <$> readMaybe byte <*> readMaybe codepoint
  _ -> Nothing
