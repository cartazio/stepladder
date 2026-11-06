{
{-# LANGUAGE BangPatterns #-}
-- Author: Carter Schonwald
-- Experimental Alex DFA over an owned strict byte buffer. No String conversion.
module GeneratedScanner (scan, tokenCount, tokenAt, tokensAdjacent) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Unsafe as BU
import Data.Word (Word8)
import Control.Monad (void)
import Control.Monad.STE
import Data.Primitive.PrimArray
import qualified Stepladder.Internal.Arena as Arena
import Stepladder.Internal.Scanner (ScanError (..))
}

%encoding "latin1"
$letter = [A-Za-z_]
$digit = [0-9]
$word = [A-Za-z_0-9\-]
$number = [0-9\.E\+\-]
$anybyte = [\x00-\xff]

tokens :-
<0> \ +                         ;
<0> \\ [NF] \\                  ;
<0> "/*"                        { Open comment }
<0> \'                          { Open quoted }
<0> \"                          { Open binary }
<0> [$letter\!] $word*           { Emit }
<0> [$digit\+\-] $number*        { Emit }
<0> [\#\@] $word*               { Emit }
<0> \. [$letter$digit]* \.?     { Emit }
<0> [\(\)\,\;\=\$\*\<\>]    { Emit }
<comment> "*/"                  { CloseComment }
<comment> [^\*]+                ;
<comment> \*                    ;
<binary> \"                    { Close }
<binary> [^\"]+                ;
<quoted> \\ \\                ;
<quoted> \\ S \\ $anybyte      ;
<quoted> \\ P [A-I] \\         ;
<quoted> \\ X [024] \\         ;
<quoted> \\ [NFX] \\           ;
<quoted> \' \'                 ;
<quoted> \'                     { Close }
<quoted> [^\'\\]+              ;
<quoted> \\                    ;

{
data AlexInput = Input !B.ByteString !Int

alexGetByte :: AlexInput -> Maybe (Word8, AlexInput)
alexGetByte (Input source offset)
  | offset == B.length source = Nothing
  | otherwise = Just (BU.unsafeIndex source offset, Input source (offset+1))
{-# INLINE alexGetByte #-}

-- No rules use left context.
alexInputPrevChar :: AlexInput -> Char
alexInputPrevChar _ = '\n'

data Action = Emit | Open !Int | Close | CloseComment
data Tape = Tape !B.ByteString !(PrimArray Int)

tokenCount :: Tape -> Int
tokenCount (Tape _ spans) = sizeofPrimArray spans `quot` 2

tokenAt :: Tape -> Int -> Maybe B.ByteString
tokenAt tape@(Tape source spans) i
  | i < 0 || i >= tokenCount tape = Nothing
  | otherwise = Just (BU.unsafeTake (indexPrimArray spans (2*i+1)) (BU.unsafeDrop (indexPrimArray spans (2*i)) source))

tokensAdjacent :: Tape -> Int -> Bool
tokensAdjacent tape@(Tape _ spans) i
  | i < 0 || i >= tokenCount tape-1 = False
  | otherwise = indexPrimArray spans (2*i) + indexPrimArray spans (2*i+1) == indexPrimArray spans (2*i+2)

scan :: B.ByteString -> Either ScanError Tape
scan source
  | not (B.any control source) = logical source
  | otherwise = case logical (B.filter (not . control) source) of
      Left (Unterminated offset) -> Left (Unterminated (physicalOffset offset))
      Left (Unexpected offset byte) -> Left (Unexpected (physicalOffset offset) byte)
      Right tape -> Right tape
  where
    control byte = byte < 32 || byte == 127
    physicalOffset target = go 0 0
      where
        go !physical !offset
          | physical == B.length source = physical
          | control (B.index source physical) = go (physical+1) offset
          | offset == target = physical
          | otherwise = go (physical+1) (offset+1)

logical :: B.ByteString -> Either ScanError Tape
logical source = Tape source <$> Arena.build (\arena -> loop arena (Input source 0) 0 0)
  where
    emit :: Arena.Arena s -> Int -> Int -> STE ScanError s ()
    emit arena start end = do
      void (Arena.append arena start)
      void (Arena.append arena (end-start))
    loop :: Arena.Arena s -> AlexInput -> Int -> Int -> STE ScanError s ()
    loop arena input@(Input _ offset) !mode !start = case alexScan input mode of
      AlexEOF | mode == 0 -> pure ()
              | otherwise -> throwSTE (Unterminated start)
      AlexError _ -> throwSTE (Unexpected offset (B.index source offset))
      AlexSkip next _ -> loop arena next mode start
      AlexToken next@(Input _ end) _ action -> case action of
        Emit -> emit arena offset end >> loop arena next 0 0
        Open code -> loop arena next code offset
        Close -> emit arena start end >> loop arena next 0 0
        CloseComment -> loop arena next 0 0
}
