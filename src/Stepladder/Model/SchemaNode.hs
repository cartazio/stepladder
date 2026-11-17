-- Author: Carter Schonwald
-- Static schema topology.  Edges use source names so metadata does not force
-- Haskell datatype imports or create module cycles.
module Stepladder.Model.SchemaNode
  ( NodeKind(..)
  , SchemaNode(..)
  ) where

import Data.Typeable (Typeable)
import Data.Text (Text)

data NodeKind
  = EntityNode
  | DefinedNode
  | SelectNode

class Typeable a => SchemaNode a where
  schemaName :: proxy a -> Text
  schemaKind :: proxy a -> NodeKind
  -- | Direct EXPRESS supertypes. Multiple inheritance gives multiple parents.
  -- Non-entity declarations use the empty list.
  directParents :: proxy a -> [Text]
  -- | Direct alternatives only.  A nested SELECT remains a SelectNode child.
  -- Non-SELECT declarations use the empty list.
  directChildren :: proxy a -> [Text]
