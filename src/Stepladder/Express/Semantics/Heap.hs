{-# LANGUAGE DeriveFunctor #-}
-- Author: Carter Schonwald
-- Heap diagnostics interpret the existing residual equations. No serialization,
-- pointer-sharing discovery, or separate schema/predicate language lives here.
module Stepladder.Express.Semantics.Heap
  ( Step(..), Decision(..), Status(..), Cause(..), Issue(..), Report(..)
  , HeapAlgebra(..), inspectResidual, inspectEditions, acceptedEditions, status
  ) where

import qualified Data.IntMap.Strict as IntMap
import qualified Data.Set as Set
import qualified Data.Map.Strict as Map
import Data.Foldable (toList)
import Stepladder.Express.Semantics.Graph

data Step label = FieldAt !label | IndexAt !Integer | PayloadAt
  deriving (Eq, Ord, Show)
data Decision = Holds | Fails !String | Stuck !String deriving (Eq, Show)
data Status = Accepted | Rejected | Undecided deriving (Eq, Show)

data Cause name tag label obligation
  = ShapeMismatch !(Layer name tag label ()) !String
  | FailedObligation !obligation !String
  | DeferredObligation !obligation !String
  | FailedNeutral !name !String
  | DeferredNeutral !name !String
  | UnguardedCycle !Int
  | BrokenGraph !Int !String
  deriving Functor

data Issue name tag label obligation value = Issue
  { issuePath :: ![Step label]
  , actualValue :: value
  , cause :: !(Cause name tag label obligation)
  }

-- Keep alternatives correlated. Flattening this into a bag of predicates would
-- change disjunction to conjunction (e.g. PositiveReal OR NegativeReal).
data Report issue = Satisfied | Failure !issue | Deferred !issue
  | Conjunction ![Report issue] | Alternatives ![Report issue]
  deriving Functor

-- This is an algebra over actual loaded values. Layer matching supplies child
-- values and their heap paths; obligations retain their defining source scope.
-- The callbacks must be total: unsupported evaluation returns Stuck.
data HeapAlgebra name tag label obligation value = HeapAlgebra
  { matchLayer :: Layer name tag label Int -> value
      -> Either String [(Step label,Int,value)]
  , evaluateObligation :: obligation -> value -> Decision
  , evaluateNeutral :: name -> value -> Decision
  }

inspectResidual :: HeapAlgebra name tag label obligation value
                -> Residual name tag label obligation -> value
                -> Report (Issue name tag label obligation value)
inspectResidual algebra (Residual root equations) = walk Set.empty [] root
  where
    issue path value reason = Issue (reverse path) value reason
    decision no pending verdict = case verdict of
      Holds -> Satisfied
      Fails reason -> Failure (no reason)
      Stuck reason -> Deferred (pending reason)
    walk active path node value
      | Set.member node active = Failure (issue path value (UnguardedCycle node))
      | otherwise = case IntMap.lookup node equations of
          Nothing -> Deferred (issue path value (BrokenGraph node "missing residual equation"))
          Just equation -> let next = Set.insert node active in case equation of
            Redirect target -> walk next path target value
            Join targets -> Alternatives [walk next path target value | target <- targets]
            Check obligation target -> Conjunction
              [ decision
                  (\reason -> issue path value (FailedObligation obligation reason))
                  (\reason -> issue path value (DeferredObligation obligation reason))
                  (evaluateObligation algebra obligation value)
              , walk next path target value ]
            Guard (Neutral name) -> decision
              (\reason -> issue path value (FailedNeutral name reason))
              (\reason -> issue path value (DeferredNeutral name reason))
              (evaluateNeutral algebra name value)
            Guard layer -> case matchLayer algebra layer value of
              Left reason -> Failure (issue path value (ShapeMismatch (() <$ layer) reason))
              Right children -> Conjunction
                [ if target `elem` toList layer
                    -- A matched constructor consumes structure. Repeated type
                    -- nodes in finite nested values are not epsilon cycles.
                    then walk Set.empty (step:path) target child
                    else Deferred (issue (step:path) child
                      (BrokenGraph target "heap matcher returned an undeclared child edge"))
                | (step,target,child) <- children ]

status :: Report issue -> Status
status report = case report of
  Satisfied -> Accepted
  Failure _ -> Rejected
  Deferred _ -> Undecided
  Conjunction children ->
    let outcomes = map status children in
    if Rejected `elem` outcomes then Rejected else
      if Undecided `elem` outcomes then Undecided else Accepted
  Alternatives children ->
    let outcomes = map status children in
    if Accepted `elem` outcomes then Accepted else
      if Undecided `elem` outcomes then Undecided else Rejected

-- Reports retain all rejected/undecided editions; the accepted subset is only
-- a derived view, never a replacement for diagnostic information.
inspectEditions :: HeapAlgebra name tag label obligation value
                -> Map.Map edition (Residual name tag label obligation) -> value
                -> Map.Map edition (Report (Issue name tag label obligation value))
inspectEditions algebra editions value =
  fmap (\residual -> inspectResidual algebra residual value) editions

acceptedEditions :: Map.Map edition (Report issue) -> Set.Set edition
acceptedEditions = Map.keysSet . Map.filter ((== Accepted) . status)
