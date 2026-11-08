{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE BangPatterns #-}
module TypeLaws (checkTypes) where

import Control.Monad (unless, forM_)
import qualified Data.ByteString.Char8 as B
import qualified Data.Map.Strict as Map
import Data.Primitive.SmallArray (smallArrayFromList)
import qualified Stepladder.Express.Lexer as L
import qualified Stepladder.Express.Expression as E
import ExpressionFixtures
import Stepladder.Express.Type

checkTypes :: L.Tokens -> IO ()
checkTypes schema = do
  bounded <- lexed "ARRAY [1:SELF.count] OF REAL"
  (boundedType,_) <- either (fail . show) pure (parseTypeAt bounded 0)
  case boundedType of
    ArrayType (Bounds _ (BoundExpr expression)) _ _ _ ->
      unless (E.expressionSpan expression == E.SourceSpan 9 19)
        (fail "type bound lost its physical source span")
    _ -> fail "expected an array with a located bound"
  forM_ ["ARRAY [1:SELF.count] OF REAL", "STRING(LENGTH(names[1]))",
         "SET [0:SIZEOF(QUERY(x <* xs | x > 0))] OF REAL"] $ \source -> do
    tape <- lexed source
    (_,end) <- either (fail . show) pure (parseTypeAt tape 0)
    unless (end == L.tokenCount tape) (fail "bound expression was not consumed")
  forM_ [("BAG OF GENERIC : INTYPE", BagType Nothing (GenericType (Just (TypeName "INTYPE")))),
         ("AGGREGATE : A OF GENERIC_ENTITY : E", AggregateType (Just (TypeName "A")) (GenericEntityType (Just (TypeName "E")))),
         ("ARRAY OF OPTIONAL UNIQUE GENERIC", GeneralArrayType Optional Unique (GenericType Nothing))] $ \(source, expected) -> do
    tape <- lexed source
    result <- either (fail . show) pure (parseParameterTypeAt tape 0)
    unless (result == (expected,L.tokenCount tape)) (fail ("generalized parameter type differs: " ++ show result))
    case parseTypeAt tape 0 of
      Left _ -> pure ()
      Right _ -> fail "generalized parameter accepted as an ordinary stored type"
  forM_ ["GENERIC :", "AGGREGATE OF", "ARRAY OF UNIQUE OPTIONAL REAL", "SELECT (a,b)"] $ \source -> do
    tape <- lexed source
    case parseParameterTypeAt tape 0 of
      Left _ -> pure ()
      Right (_,end) | end /= L.tokenCount tape -> pure ()
      _ -> fail ("accepted malformed parameter type: " ++ show source)
  let findFunction label i
        | i >= L.tokenCount schema = fail ("missing fixture function " ++ show label)
        | token i == "FUNCTION" && token (i+1) == label = pure i
        | otherwise = findFunction label (i+1)
      token i = case L.tokenAt schema i of Just (_,_,text) -> text; Nothing -> ""
      generic = GenericType (Just (TypeName "INTYPE"))
  bagFunction <- findFunction "bag_to_set" 0
  (bagParameter,bagEnd) <- either (fail . show) pure (parseParameterTypeAt schema (bagFunction+5))
  unless (bagParameter == BagType Nothing generic && token bagEnd == ")" && token (bagEnd+1) == ":")
    (fail "real bag_to_set parameter signature differs")
  (setResult,setEnd) <- either (fail . show) pure (parseParameterTypeAt schema (bagEnd+2))
  unless (setResult == SetType Nothing generic && token setEnd == ";")
    (fail "real bag_to_set result lost the shared generic label")
  aggregateFunction <- findFunction "convert_to_operands" 0
  (aggregateParameter,aggregateEnd) <- either (fail . show) pure (parseParameterTypeAt schema (aggregateFunction+5))
  unless (aggregateParameter == AggregateType Nothing (NamedType (TypeName "MATHS_VALUE")) && token aggregateEnd == ")")
    (fail "real convert_to_operands generalized aggregate differs")
  definitions <- collect 0 Map.empty
  unless (Map.size definitions == 528) (fail "did not parse all 528 AP242 type bodies")
  definition definitions "length_measure" (RealType Nothing)
  definition definitions "label" (StringType Nothing)
  definition definitions "uuid" (StringType (Just (Width (integerBound 36) FixedWidth)))
  definition definitions "spline_knot_values"
    (ListType (Just (Bounds (integerBound 2) unknownBound)) Repeated (RealType Nothing))
  definition definitions "uuid_list_item"
    (ListType (Just (Bounds (integerBound 1) unknownBound)) Unique
      (ListType (Just (Bounds (integerBound 1) unknownBound)) Unique
        (NamedType (TypeName "UUID_ATTRIBUTE_SELECT"))))
  definition definitions "ypr_rotation"
    (ArrayType (Bounds (call "YAW") (call "ROLL")) Required Repeated
      (NamedType (TypeName "PLANE_ANGLE_MEASURE")))
  parsed "list [1:3] of length_measure"
    (ListType (Just (Bounds (integerBound 1) (integerBound 3))) Repeated (NamedType (TypeName "LENGTH_MEASURE")))
  parsed "ARRAY [-2:2**(3**2)] OF OPTIONAL UNIQUE REAL(53)"
    (ArrayType (Bounds (negativeBound (integerBound 2))
      (binaryBound E.Power (integerBound 2) (parenthesizedBound (binaryBound E.Power (integerBound 3) (integerBound 2)))))
      Optional Unique (RealType (Just (integerBound 53))))
  parsed "SET [1+2*3:SIZEOF(xs)-1] OF item"
    (SetType (Just (Bounds
      (binaryBound E.Add (integerBound 1) (binaryBound E.Multiply (integerBound 2) (integerBound 3)))
      (binaryBound E.Subtract (callBound (TypeName "SIZEOF") (smallArrayFromList [nameBound (TypeName "XS")]))
        (integerBound 1)))) (NamedType (TypeName "ITEM")))
  parsed "ENUMERATION OF (a,b)" (EnumerationType (smallArrayFromList [TypeName "A",TypeName "B"]))
  parsed "SELECT (a,b)" (SelectType (smallArrayFromList [TypeName "A",TypeName "B"]))
  parsed "BAG OF BINARY(8) FIXED" (BagType Nothing (BinaryType (Just (Width (integerBound 8) FixedWidth))))
  forM_ ["", "ARRAY OF REAL", "LIST OF OPTIONAL REAL", "SET OF UNIQUE REAL",
         "SELECT ()", "ENUMERATION (a)", "REAL FIXED", "REAL(3", "REAL extra",
         "ARRAY [1:] OF REAL", "LIST [1:2+] OF REAL", "SELECT (END_TYPE)",
         "ARRAY [1:2**3**2] OF REAL"] $ \source -> do
    tape <- lexed source
    case parseTypeAt tape 0 of
      Left _ -> pure ()
      Right (_,end) | end /= L.tokenCount tape -> pure ()
      result -> fail ("accepted malformed type: " ++ show (source,result))
  eofTape <- lexed "LIST OF   -- tail"
  case parseTypeAt eofTape 0 of
    Left (ParseError _ offset _) | offset == L.sourceLength eofTape -> pure ()
    result -> fail ("incorrect end-of-source diagnostic: " ++ show result)
  putStrLn "EXPRESS types: all 528 AP242 bodies, structural expectations and malformed-input checks passed"
  where
    call argument = callBound (TypeName "YPR_INDEX") (smallArrayFromList [nameBound (TypeName argument)])
    collect !i !definitions = case L.tokenAt schema i of
      Nothing -> pure definitions
      Just (L.Name,_,"TYPE") -> case (L.tokenAt schema (i+1), L.tokenAt schema (i+2)) of
        (Just (L.Name,_,name), Just (L.Symbol,_,"=")) -> do
          (body,end) <- either (fail . show) pure (parseTypeAt schema (i+3))
          case L.tokenAt schema end of
            Just (L.Symbol,_,";") -> pure ()
            result -> fail ("type body did not consume through its semicolon: " ++ show (name,result))
          unless (Map.notMember name definitions) (fail ("duplicate fixture type: " ++ show name))
          collect (end+1) (Map.insert name body definitions)
        result -> fail ("invalid fixture TYPE header: " ++ show result)
      Just _ -> collect (i+1) definitions

definition :: Map.Map B.ByteString (TypeExpr TypeName) -> B.ByteString -> TypeExpr TypeName -> IO ()
definition definitions name expected =
  unless (Map.lookup name definitions == Just expected)
    (fail ("schema type meaning differs: " ++ show (name,Map.lookup name definitions,expected)))

lexed :: B.ByteString -> IO L.Tokens
lexed = either (fail . show) pure . L.lexExpress

parsed :: B.ByteString -> TypeExpr TypeName -> IO ()
parsed source expected = do
  tape <- lexed source
  result <- either (fail . show) pure (parseTypeAt tape 0)
  unless (result == (expected,L.tokenCount tape)) (fail ("type structure differs: " ++ show (source,result,expected)))
