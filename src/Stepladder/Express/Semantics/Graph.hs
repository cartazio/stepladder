{-# LANGUAGE DeriveTraversable #-}
-- Author: Carter Schonwald
-- Structural semantic domain: finite unions of guarded regular values.
-- Constructor meanings and resolved field origins are supplied by elaboration.
-- No EXPRESS arithmetic table, import resolver, or constraint erasure lives here.
module Stepladder.Express.Semantics.Graph
  ( Layer(..), Term(..), Evaluation, Normal(..), Residual(..), Equation(..)
  , evaluate, quoteRoot, residualRoot, traverseResidual, nodeCount
  ) where

import Control.Monad.Trans.State.Strict (State, get, put, modify', runState)
import qualified Data.Map.Strict as M
import qualified Data.Set as S
import qualified Data.IntMap.Strict as I
import Data.Foldable (toList)

-- The SAME case vocabulary is traversed in terms, values, and normal forms.
data Layer name tag label child
  = Constructor !tag ![child]
  | Record !(M.Map label child)
  | Neutral !name
  deriving (Eq, Ord, Show, Functor, Foldable, Traversable)

data Term name tag label obligation
  = Reference !name
  | Union ![Term name tag label obligation]
  | Node !(Layer name tag label (Term name tag label obligation))
  | Constrained !obligation !(Term name tag label obligation)
  deriving (Eq, Show)

-- Handles are private allocation identities, never equality keys.
newtype Value = Value (S.Set Int) deriving Show
data Equation name tag label obligation
  = Redirect !Int | Join ![Int] | Guard !(Layer name tag label Int)
  | Check !obligation !Int
  deriving (Eq, Show, Functor, Foldable, Traversable)
data Build name tag label obligation = Build !Int !(I.IntMap (Equation name tag label obligation))
type Builder name tag label obligation = State (Build name tag label obligation)
data Evaluation name tag label obligation = Evaluation !(M.Map name Value)
  !(I.IntMap (Layer name tag label Value)) !(M.Map name Int)
  !(I.IntMap (Equation name tag label obligation))
-- A reachable slice of the SAME evaluated equation graph, not a predicate bag.
-- Join preserves alternatives; Guard preserves field/constructor positions.
data Residual name tag label obligation = Residual !Int
  !(I.IntMap (Equation name tag label obligation)) deriving (Eq, Show)
data Normal name tag label = Normal !(S.Set Int)
  !(I.IntMap (Layer name tag label (S.Set Int))) deriving (Eq, Ord, Show)

fresh :: Builder name tag label obligation Int
fresh = do
  Build next equations <- get
  put (Build (next+1) equations)
  pure next

compileAt :: Ord name => M.Map name Int -> Int -> Term name tag label obligation
  -> Builder name tag label obligation ()
compileAt names here term = do
  equation <- case term of
    Reference name -> pure $ maybe (Guard (Neutral name)) Redirect (M.lookup name names)
    Union terms -> Join <$> traverse child terms
    Node layer -> Guard <$> traverse child layer
    Constrained obligation body -> Check obligation <$> child body
  modify' (\(Build next equations) -> Build next (I.insert here equation equations))
  where
    child term' = do
      index <- fresh
      compileAt names index term'
      pure index

evaluate :: Ord name => M.Map name (Term name tag label obligation) -> Evaluation name tag label obligation
evaluate environment = Evaluation roots nodes names equations
  where
    names = M.fromList (zip (M.keys environment) [0..])
    (_, Build _ equations) = runState
      (mapM_ (\(name,term) -> compileAt names (names M.! name) term) (M.toList environment))
      (Build (M.size names) I.empty)
    -- Simultaneous least fixed point: no path-dependent recursive memoization.
    step approximation = I.mapWithKey (\index eq -> case eq of
      Guard _ -> S.singleton index
      Redirect target -> approximation I.! target
      Check _ target -> approximation I.! target
      Join targets -> S.unions [approximation I.! target | target <- targets]) equations
    fixed approximation = let next = step approximation in if next == approximation then approximation else fixed next
    values = fixed (S.empty <$ equations)
    roots = M.map (Value . (values I.!)) names
    nodes = I.mapMaybe (\eq -> case eq of
      Guard layer -> Just (fmap (Value . (values I.!)) layer)
      _ -> Nothing) equations

quoteRoot :: (Ord name, Ord tag, Ord label)
  => name -> Evaluation name tag label obligation -> Maybe (Normal name tag label)
quoteRoot name evaluation@(Evaluation roots _ _ _) = quote evaluation <$> M.lookup name roots

residualRoot :: Ord name => name -> Evaluation name tag label obligation
  -> Maybe (Residual name tag label obligation)
residualRoot name (Evaluation _ _ names equations) = do
  root <- M.lookup name names
  let edges eq = case eq of
        Redirect target -> [target]
        Check _ target -> [target]
        Join targets -> targets
        Guard layer -> toList layer
      visit seen [] = seen
      visit seen (index:rest)
        | S.member index seen = visit seen rest
        | otherwise = visit (S.insert index seen) (edges (equations I.! index) ++ rest)
      live = visit S.empty [root]
  pure (Residual root (I.filterWithKey (\index _ -> S.member index live) equations))

nodeCount :: Evaluation name tag label obligation -> Int
nodeCount (Evaluation _ nodes _ _) = I.size nodes

quote :: (Ord name, Ord tag, Ord label)
  => Evaluation name tag label obligation -> Value -> Normal name tag label
quote (Evaluation _ allNodes _ _) (Value roots) = Normal (colors roots) quotient
  where
    reachable seen pending = case S.minView pending of
      Nothing -> seen
      Just (index, rest)
        | S.member index seen -> reachable seen rest
        | otherwise -> let children = S.unions [xs | Value xs <- toList (allNodes I.! index)]
          in reachable (S.insert index seen) (S.union rest children)
    live = reachable S.empty roots
    nodes = I.filterWithKey (\index _ -> S.member index live) allNodes
    -- Partition refinement computes the regular-tree structural quotient.
    refine old =
      let signatures = I.mapWithKey (\index layer ->
            (old I.! index, fmap (\(Value ids) -> S.map (old I.!) ids) layer)) nodes
          classes = M.fromList (zip (S.toAscList (S.fromList (I.elems signatures))) [0..])
          next = fmap (classes M.!) signatures
      in if S.size (S.fromList (I.elems old)) == S.size (S.fromList (I.elems next))
         then next else refine next
    partition = refine (0 <$ nodes)
    colors = S.map (partition I.!)
    quotient = I.fromList [(partition I.! index, fmap (\(Value ids) -> colors ids) layer)
                          | (index,layer) <- I.toList nodes]

-- Transform obligations in place: graph references, guards, joins and sharing
-- remain exactly the same. Preparation does not expand or rebuild the graph.
traverseResidual :: Applicative f => (obligation -> f prepared)
  -> Residual name tag label obligation -> f (Residual name tag label prepared)
traverseResidual prepare (Residual root equations) =
  Residual root <$> traverse (traverse prepare) equations
