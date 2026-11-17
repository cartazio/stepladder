-- Author: Carter Schonwald
-- Backend templates distinguish syntax, names, and data literals. They do not
-- compare meanings, discover sharing, or perform textual name substitution.
module Stepladder.Express.Template
  ( Template, syntax, identifier, literal, separated, render ) where

data Piece name = Syntax !String | Identifier !name | Literal !String
newtype Template name = Template [Piece name]
instance Semigroup (Template name) where
  Template a <> Template b = Template (a ++ b)
instance Monoid (Template name) where
  mempty = Template []
syntax :: String -> Template name
syntax value = Template [Syntax value]
identifier :: name -> Template name
identifier value = Template [Identifier value]
literal :: String -> Template name
literal value = Template [Literal value]
-- The caller chooses the empty syntax: no statements and an empty expression
-- are not the same template.
separated :: Template name -> Template name -> [Template name] -> Template name
separated empty separator values = case values of
  [] -> empty
  first:rest -> first <> foldMap (separator <>) rest

render :: (name -> String) -> Template name -> String
render name (Template pieces) = concatMap piece pieces
  where
    piece (Syntax value) = value
    piece (Identifier value) = name value
    piece (Literal value) = show value
