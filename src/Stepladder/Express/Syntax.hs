-- | Names and diagnostics shared by EXPRESS syntax readers.
module Stepladder.Express.Syntax (TypeName(..), ParseError(..)) where

import qualified Data.ByteString as B

-- | ASCII case-folded identifier of a type or a name within its declaration.
-- Resolution to a binding is a separate operation.
newtype TypeName = TypeName B.ByteString deriving (Eq, Ord, Show)

-- | Token index, physical byte offset, expected construct.
data ParseError = ParseError !Int !Int !String deriving (Eq, Show)
