-- Author: Carter Schonwald
module Stepladder.Internal.Binary (packBinary) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Short as Short
import Data.Char (digitToInt)
import Data.Text (Text)
import qualified Data.Text as Text
import Stepladder.Model.Types (Binary(..))

-- The scalar codec has checked hexadecimal digits and unused leading bits.
-- Storage is big endian, right aligned, with the exact bit count retained.
packBinary :: Text -> Binary
packBinary spelling =
  let padding = digitToInt (Text.head spelling)
      digits = Text.tail spelling
      count = Text.length digits
      nibble index = fromIntegral (digitToInt (Text.index digits index))
      bytes = B.unfoldr (\index -> if index >= count then Nothing
        else if index == 0 && odd count then Just (nibble 0, 1)
        else Just (16 * nibble index + nibble (index+1), index+2)) 0
  in Binary (4*count-padding) (Short.toShort bytes)
