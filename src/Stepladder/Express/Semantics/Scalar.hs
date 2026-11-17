-- Author: Carter Schonwald
-- Evaluate known scalar work; preserve normalized neutral expressions using
-- the SAME layer as the source parser. Binding is supplied by the surrounding
-- schema/entity elaborator, not guessed from spelling here.
module Stepladder.Express.Semantics.Scalar (Value(..), Error(..), normalize) where
import qualified Stepladder.Express.Expression as X
import qualified Stepladder.Express.Evaluate as E
import Stepladder.Express.Scope (Scope, BindingAddress)
import Stepladder.Express.Type (TypeName)

data Value name = Known !(E.Scalar name)
  | Neutral !(X.ExpressionLayer name (Value name))
  deriving (Eq, Ord, Show)
data Error = Preparation !E.PreparationError | Evaluation !E.EvaluationError
  | Unsupported !X.Expression | Unbound !TypeName | Ambiguous !TypeName | ForeignIdentity
  deriving Show

normalize :: Eq name => Scope -> (BindingAddress -> name) -> (name -> Either Error BindingAddress)
          -> (X.Expression -> Either Error (Maybe name))
          -> (TypeName -> Either Error name) -> X.Expression -> Either Error (Value name)
normalize scope qualify unqualify bind resolveCall = go
  where
    go source@(X.Expression position node) = do
      bound <- bind source
      case bound of
        Just name -> Right (Neutral (X.Reference name))
        Nothing -> case node of
          X.Reference _ -> closed source
          X.Parenthesized value -> go value
          X.Unary operator value -> go value >>= reduce source . X.Unary operator
          X.Binary operator left right -> do
            a <- go left
            b <- go right
            reduce source (X.Binary operator a b)
          X.Interval lower lowerOp item upperOp upper -> do
            a <- go lower
            b <- go item
            c <- go upper
            reduce source (X.Interval a lowerOp b upperOp c)
          X.Call name arguments -> do
            values <- traverse go arguments
            case traverse known values of
              Just actual -> case E.reduceScalarLayer position (X.Call name actual) of
                Just result -> Known <$> either (Left . Evaluation) Right result
                Nothing -> do
                  function <- either (Left . Preparation) Right (E.prepareScalarFunction scope name)
                  runtimeArguments <- traverse (traverse unqualify) actual
                  reify <$> either (Left . Evaluation) Right (E.executeScalar function runtimeArguments)
              Nothing -> do
                target <- resolveCall name
                Right (Neutral (X.Call target values))
          X.Qualified value (X.Index index) -> do
            a <- go value
            b <- go index
            Right (Neutral (X.Qualified a (X.Index b)))
          X.Qualified value (X.Slice lower upper) -> do
            a <- go value
            b <- go lower
            c <- go upper
            Right (Neutral (X.Qualified a (X.Slice b c)))
          X.Literal _ _ -> closed source
          X.Constant _ -> closed source
          _ -> Left (Unsupported source)
    closed source = do
      body <- either (Left . Preparation) Right (E.prepareScalarExpression scope source)
      reify <$> either (Left . Evaluation) Right (E.executeScalarExpression body)
    reify = Known . fmap qualify
    known (Known value) = Just value
    known (Neutral _) = Nothing
    -- Only scalar operator cases arrive here, so there are no names to resolve.
    reduce source layer = case scalarLayer layer of
      Just scalar -> case E.reduceScalarLayer (X.expressionSpan source) scalar of
        Just result -> Known <$> either (Left . Evaluation) Right result
        Nothing -> Left (Unsupported source)
      Nothing -> Right (Neutral layer)
    scalarLayer layer = case layer of
      X.Unary operator value -> X.Unary operator <$> known value
      X.Binary operator a b -> X.Binary operator <$> known a <*> known b
      X.Interval a lower b upper c -> X.Interval <$> known a <*> pure lower <*> known b <*> pure upper <*> known c
      _ -> Nothing
