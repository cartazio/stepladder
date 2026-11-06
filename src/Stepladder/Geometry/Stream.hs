{-# LANGUAGE OverloadedStrings #-}
-- Author: Carter Schonwald
-- | Stream Cartesian-point payloads directly from Part 21. This is a semantic
-- projection, not validation or retention of the rest of the CAD model. Source
-- identities are emitted separately; equal coordinates never merge identities.
module Stepladder.Geometry.Stream
  ( Coordinates(..), PointReadError(..), foldCartesianPoints ) where

import Control.Monad.IO.Class (liftIO)
import Control.Monad.Trans.Except (ExceptT, except, runExceptT, throwE)
import qualified Data.ByteString as B
import qualified Data.ByteString.Char8 as C
import Stepladder.Geometry
import qualified Stepladder.Internal.DocumentStream as D
import qualified Stepladder.Internal.Incremental as I
import qualified Stepladder.Internal.Scanner as L
import qualified Stepladder.Internal.Structure as S
import Stepladder.Numeric (decodeReal, isFiniteReal)
import Stepladder.Types (EntityId(..))
import System.IO (Handle)

data Coordinates = Coordinates1 !Point1 | Coordinates2 !Point2 | Coordinates3 !Point3
  deriving (Eq, Show)

data PointReadError
  = PointLexicalError !L.ScanError
  | PointStructureError !D.Error
  | InvalidCartesianPoint !EntityId !String
  deriving (Eq, Show)

data Selection = Ignore | Selected !Int !Int !Double !Double !Double !Bool !Bool
-- coordinate argument index, dimension, x/y/z, aggregate closed, arity checked
data PointState = PointState !EntityId !Selection

-- | Fold selected entities from the handle's current position to EOF. The
-- callback receives packed coordinate values as soon as their record closes.
-- No generic Core, whole-file bytes, token tape or list of points is retained.
-- Other entities are structurally traversed but not semantically validated.
-- Callback/IO exceptions propagate normally. Validation is not transactional:
-- callbacks for earlier records may have run before a later error is reported.
foldCartesianPoints :: (a -> EntityId -> Coordinates -> IO a) -> a -> Handle
                    -> IO (Either PointReadError a)
foldCartesianPoints consume initial handle = runExceptT $
  loop I.initial (D.initial, PointState (EntityId 0) Ignore, initial)
  where
    loop lexer state = do
      bytes <- liftIO (B.hGetSome handle 65536)
      if B.null bytes then do
        result <- I.finishSpansM token state lexer
        (document, _, output) <- except (mapLeft PointLexicalError result)
        except (mapLeft PointStructureError (D.finish 0 document))
        pure output
      else do
        result <- I.feedSpansM token state lexer bytes
        (next, updated) <- except (mapLeft PointLexicalError result)
        loop next updated
    token (document, selection, output) offset buffer start count =
      D.stepWith (throwE . PointStructureError)
        (\next (updated, value) -> pure (next, updated, value))
        event (selection, output) document offset buffer start count
    {-# INLINE token #-}
    event (state@(PointState identity selection), output) item = case item of
      D.BeginEntity label -> pure (PointState (EntityId label) Ignore, output)
      D.BeginRecord kind name
        | kind /= D.HeaderRecord && name == "CARTESIAN_POINT" ->
            pure (PointState identity (Selected (if kind == D.SimpleRecord then 1 else 0) 0 0 0 0 False False), output)
        | otherwise -> pure (PointState identity Ignore, output)
      D.EndRecord -> case selection of
        Ignore -> pure (state, output)
        Selected _ dimension x y z closed arity
          | not (closed && arity) -> invalid identity "missing coordinate aggregate"
          | otherwise -> do
              coordinates <- case dimension of
                1 -> pure (Coordinates1 (Point1 x))
                2 -> pure (Coordinates2 (Point2 x y))
                3 -> pure (Coordinates3 (Point3 x y z))
                _ -> invalid identity "coordinate dimension must be 1, 2 or 3"
              updated <- liftIO (consume output identity coordinates)
              pure (PointState identity Ignore, updated)
      D.Parameter parameter -> case selection of
        Ignore -> pure (state, output)
        Selected argument dimension x y z closed arity -> do
          next <- case parameter of
            S.Atom (S.AggregateAt S.Root position) index buffer start count
              | position == argument && index == dimension && index < 3 -> do
                  number <- numberAt identity (B.take count (B.drop start buffer))
                  pure (Selected argument (dimension+1)
                    (if index == 0 then number else x) (if index == 1 then number else y)
                    (if index == 2 then number else z) closed arity)
            S.Atom S.Root 0 buffer start count
              | argument == 1 && count >= 2 && B.index buffer start == 39 -> pure selection
            S.OpenAggregate S.Root position | position == argument && dimension == 0 && not closed -> pure selection
            S.CloseAggregate S.Root position count
              | position == argument && count == dimension -> pure (Selected argument dimension x y z True arity)
            S.EndArguments count
              | count == argument+1 -> pure (Selected argument dimension x y z closed True)
            _ -> invalid identity "unexpected Cartesian-point parameter structure"
          pure (PointState identity next, output)
      _ -> pure (state, output)
    {-# INLINE event #-}
{-# INLINE foldCartesianPoints #-}

invalid :: EntityId -> String -> ExceptT PointReadError IO a
invalid identity = throwE . InvalidCartesianPoint identity

numberAt :: EntityId -> B.ByteString -> ExceptT PointReadError IO Double
numberAt identity spelling = do
  number <- if B.any (\b -> b == 46 || b == 69) spelling
    then either (const (invalid identity "invalid REAL coordinate")) pure (decodeReal spelling)
    else case C.readInteger spelling of
      Just (integer, rest) | B.null rest -> pure (fromInteger integer)
      _ -> invalid identity "expected numeric coordinate"
  if isFiniteReal number then pure number else invalid identity "coordinate outside finite binary64 range"

mapLeft :: (a -> b) -> Either a c -> Either b c
mapLeft f = either (Left . f) Right
