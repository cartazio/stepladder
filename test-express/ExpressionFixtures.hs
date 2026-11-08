{-# LANGUAGE OverloadedStrings #-}
-- Structural expectations built independently of the parser. Sentinel spans
-- are intentional: BoundExpr equality ignores positions, not expression shape.
module ExpressionFixtures
  ( integerBound, unknownBound, nameBound, callBound
  , negativeBound, parenthesizedBound, binaryBound
  ) where

import qualified Data.ByteString.Char8 as B
import Data.Primitive.SmallArray (SmallArray)
import qualified Stepladder.Express.Expression as E
import Stepladder.Express.Type (BoundExpr(..), TypeName)

bound :: E.ExpressionNode -> BoundExpr
bound = BoundExpr . E.Expression (E.SourceSpan 0 0)

integerBound :: Integer -> BoundExpr
integerBound value
  | value < 0 = negativeBound (integerBound (negate value))
  | otherwise = bound (E.Literal E.IntegerLiteral (B.pack (show value)))

unknownBound :: BoundExpr
unknownBound = bound (E.Constant E.Indeterminate)

nameBound :: TypeName -> BoundExpr
nameBound = bound . E.Reference

callBound :: TypeName -> SmallArray BoundExpr -> BoundExpr
callBound name arguments = bound (E.Call name (fmap boundExpression arguments))

negativeBound :: BoundExpr -> BoundExpr
negativeBound = bound . E.Unary E.Negative . boundExpression

parenthesizedBound :: BoundExpr -> BoundExpr
parenthesizedBound = bound . E.Parenthesized . boundExpression

binaryBound :: E.BinaryOperator -> BoundExpr -> BoundExpr -> BoundExpr
binaryBound operation left right = bound (E.Binary operation (boundExpression left) (boundExpression right))
