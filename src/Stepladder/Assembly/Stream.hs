{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- Unfinished design draft, not a schema-validating reader or exposed library API.
-- Endpoint reference validation and independent semantic tests remain incomplete.
-- | Direct Part 21 projection of immediate assembly usages. Other entities and
-- non-reference attributes are traversed, not retained or schema-validated.
module Stepladder.Assembly.Stream
  ( AssemblyReadError(..), foldAssemblyUsages, readAssemblyGraph ) where

import Control.Monad.IO.Class (liftIO)
import Control.Monad.Trans.Except (except, runExceptT, throwE)
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import qualified Data.Map.Strict as M
import Stepladder.Assembly
import qualified Stepladder.Internal.DocumentStream as D
import qualified Stepladder.Internal.Incremental as I
import qualified Stepladder.Internal.Scanner as L
import qualified Stepladder.Internal.Structure as S
import Stepladder.Types (EntityId(..))
import System.IO (Handle)

data AssemblyReadError
  = AssemblyLexicalError !L.ScanError
  | AssemblyStructureError !D.Error
  | InvalidAssemblyUsage !EntityId !String
  | AssemblyBindingError !AssemblyError
  deriving (Eq, Show)

data Selection = Ignore | Relationship !Int | Marker
data UsageState = UsageState !EntityId !Bool !(Maybe EntityId) !(Maybe EntityId) !Selection

-- | Emits immediate NEXT_ASSEMBLY_USAGE_OCCURRENCE relationships, preserving
-- distinct usages of the same component. Handles both simple inherited layout
-- and complex component layout. Endpoints are not assumed to be locally defined
-- PRODUCT_DEFINITIONs: AP variants can reference occurrences or external data.
-- Callbacks may precede a later error; IO/callback exceptions propagate.
foldAssemblyUsages :: (a -> AssemblyUsage -> IO a) -> a -> Handle
                   -> IO (Either AssemblyReadError a)
foldAssemblyUsages consume initial handle = runExceptT $
  loop I.initial (D.initial, empty (EntityId 0), initial)
  where
    empty identity = UsageState identity False Nothing Nothing Ignore
    loop lexer state = do
      bytes <- liftIO (B.hGetSome handle 65536)
      if B.null bytes then do
        result <- I.finishSpansM token state lexer
        (document, _, output) <- except (mapLeft AssemblyLexicalError result)
        except (mapLeft AssemblyStructureError (D.finish 0 document))
        pure output
      else do
        result <- I.feedSpansM token state lexer bytes
        (next, updated) <- except (mapLeft AssemblyLexicalError result)
        loop next updated
    token (document, state, output) offset buffer start count =
      D.stepWith (throwE . AssemblyStructureError)
        (\next (updated, value) -> pure (next, updated, value))
        event (state, output) document offset buffer start count
    event (state@(UsageState identity isUsage parent child selection), output) item = case item of
      D.BeginEntity source -> pure (empty (EntityId source), output)
      D.BeginRecord kind name
        | kind /= D.HeaderRecord && name == "NEXT_ASSEMBLY_USAGE_OCCURRENCE" ->
            if isUsage then bad identity "duplicate usage component"
            else pure (UsageState identity True parent child
              (if kind == D.SimpleRecord then Relationship 6 else Marker), output)
        | kind == D.ComplexRecord && name == "PRODUCT_DEFINITION_RELATIONSHIP" ->
            if parent /= Nothing || child /= Nothing then bad identity "duplicate relationship component"
            else pure (UsageState identity isUsage parent child (Relationship 5), output)
        | otherwise -> pure (UsageState identity isUsage parent child Ignore, output)
      D.Parameter parameter -> case selection of
        Ignore -> pure (state, output)
        Marker -> case parameter of
          S.EndArguments 0 -> pure (state, output)
          _ -> bad identity "usage marker component must have no explicit arguments"
        Relationship arity -> case parameter of
          S.Atom S.Root index buffer start count
            | index == 3 || index == 4 -> do
                target <- reference identity (B.take count (B.drop start buffer))
                pure (UsageState identity isUsage
                  (if index == 3 then Just target else parent)
                  (if index == 4 then Just target else child) selection, output)
            | index < arity -> pure (state, output)
          S.EndArguments count | count == arity -> pure (state, output)
          _ -> bad identity "unexpected assembly relationship structure"
      D.EndEntity | isUsage -> case (parent, child) of
        (Just assembly, Just component) -> do
          updated <- liftIO (consume output (AssemblyUsage identity assembly component))
          pure (empty identity, updated)
        _ -> bad identity "usage has no product-definition relationship endpoints"
      _ -> pure (state, output)
    bad identity = throwE . InvalidAssemblyUsage identity
    reference identity spelling = case B.uncons spelling of
      Just (35, digits) | not (B.null digits) && B.all (\c -> c >= 48 && c <= 57) digits ->
        case C.readInteger digits of
          Just (value, rest) | B.null rest -> pure (EntityId value)
          _ -> bad identity "invalid endpoint reference"
      _ -> bad identity "assembly endpoint must be an entity reference"

-- | Build packed links and both adjacency indexes without loading generic Core.
-- Duplicate usage identities are rejected; endpoint resolution and cycle
-- checking are separate from this projection.
readAssemblyGraph :: Handle -> IO (Either AssemblyReadError AssemblyGraph)
readAssemblyGraph handle = do
  result <- foldAssemblyUsages collect (Right M.empty) handle
  pure $ do
    collected <- result
    entries <- collected
    mapLeft AssemblyBindingError (fromUsages entries)
  where
    collect (Left problem) _ = pure (Left problem)
    collect (Right entries) usage
      | M.member (usageIdentity usage) entries =
          pure (Left (AssemblyBindingError (DuplicateUsage (usageIdentity usage))))
      | otherwise = pure (Right (M.insert (usageIdentity usage) usage entries))

mapLeft :: (a -> b) -> Either a c -> Either b c
mapLeft f = either (Left . f) Right
