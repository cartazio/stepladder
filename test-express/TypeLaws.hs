{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE BangPatterns #-}
module TypeLaws (checkTypes) where

import Control.Monad (unless, forM_)
import qualified Data.ByteString.Char8 as B
import qualified Data.Map.Strict as Map
import Data.Primitive.SmallArray (smallArrayFromList)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Type

checkTypes :: L.Tokens -> IO ()
checkTypes schema = do
  definitions <- collect 0 Map.empty
  unless (Map.size definitions == 528) (fail "did not parse all 528 AP242 type bodies")
  definition definitions "length_measure" (RealType Nothing)
  definition definitions "label" (StringType Nothing)
  definition definitions "uuid" (StringType (Just (Width (BoundInteger 36) FixedWidth)))
  definition definitions "spline_knot_values"
    (ListType (Just (Bounds (BoundInteger 2) IndeterminateBound)) Repeated (RealType Nothing))
  definition definitions "uuid_list_item"
    (ListType (Just (Bounds (BoundInteger 1) IndeterminateBound)) Unique
      (ListType (Just (Bounds (BoundInteger 1) IndeterminateBound)) Unique
        (NamedType (TypeName "UUID_ATTRIBUTE_SELECT"))))
  definition definitions "ypr_rotation"
    (ArrayType (Bounds (call "YAW") (call "ROLL")) Required Repeated
      (NamedType (TypeName "PLANE_ANGLE_MEASURE")))
  parsed "list [1:3] of length_measure"
    (ListType (Just (Bounds (BoundInteger 1) (BoundInteger 3))) Repeated (NamedType (TypeName "LENGTH_MEASURE")))
  parsed "ARRAY [-2:2**3**2] OF OPTIONAL UNIQUE REAL(53)"
    (ArrayType (Bounds (BoundNegate (BoundInteger 2))
      (BoundArithmetic Power (BoundInteger 2) (BoundArithmetic Power (BoundInteger 3) (BoundInteger 2))))
      Optional Unique (RealType (Just (BoundInteger 53))))
  parsed "SET [1+2*3:SIZEOF(xs)-1] OF item"
    (SetType (Just (Bounds
      (BoundArithmetic Add (BoundInteger 1) (BoundArithmetic Multiply (BoundInteger 2) (BoundInteger 3)))
      (BoundArithmetic Subtract (BoundCall (TypeName "SIZEOF") (smallArrayFromList [BoundName (TypeName "XS")]))
        (BoundInteger 1)))) (NamedType (TypeName "ITEM")))
  parsed "ENUMERATION OF (a,b)" (EnumerationType (smallArrayFromList [TypeName "A",TypeName "B"]))
  parsed "SELECT (a,b)" (SelectType (smallArrayFromList [TypeName "A",TypeName "B"]))
  parsed "BAG OF BINARY(8) FIXED" (BagType Nothing (BinaryType (Just (Width (BoundInteger 8) FixedWidth))))
  forM_ ["", "ARRAY OF REAL", "LIST OF OPTIONAL REAL", "SET OF UNIQUE REAL",
         "SELECT ()", "ENUMERATION (a)", "REAL FIXED", "REAL(3", "REAL extra",
         "ARRAY [1:] OF REAL", "LIST [1:2+] OF REAL", "SELECT (END_TYPE)"] $ \source -> do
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
    call argument = BoundCall (TypeName "YPR_INDEX") (smallArrayFromList [BoundName (TypeName argument)])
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
