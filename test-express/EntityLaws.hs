{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE BangPatterns #-}
module EntityLaws (checkEntities) where

import Control.Monad (unless, forM_)
import qualified Data.ByteString.Char8 as B
import qualified Data.Map.Strict as Map
import Data.Primitive.SmallArray (smallArrayFromList, sizeofSmallArray)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Entity
import Stepladder.Express.Type

checkEntities :: L.Tokens -> IO ()
checkEntities schema = do
  entities <- collect 0 Map.empty
  unless (Map.size entities == 2407) (fail "did not parse every AP242 entity layout")
  point <- lookupEntity entities "CARTESIAN_POINT"
  unless (entitySupertypes point == smallArrayFromList [TypeName "POINT"]
       && entityExplicitAttributes point == smallArrayFromList
         [Attribute (DeclaredAttribute (TypeName "COORDINATES")) Required
           (ListType (Just (Bounds (BoundInteger 1) (BoundInteger 3))) Repeated (NamedType (TypeName "LENGTH_MEASURE")))])
    (fail "cartesian_point layout differs")
  curve <- lookupEntity entities "B_SPLINE_CURVE"
  unless (entityExplicitAttributes curve == smallArrayFromList
      [ attribute "DEGREE" "INTEGER"
      , Attribute (DeclaredAttribute (TypeName "CONTROL_POINTS_LIST")) Required
          (ListType (Just (Bounds (BoundInteger 2) IndeterminateBound)) Repeated (NamedType (TypeName "CARTESIAN_POINT")))
      , attribute "CURVE_FORM" "B_SPLINE_CURVE_FORM"
      , attribute "CLOSED_CURVE" "LOGICAL"
      , attribute "SELF_INTERSECT" "LOGICAL"
      ]) (fail "b_spline_curve layout differs")
  parent <- lookupEntity entities "REPRESENTATION_ITEM"
  unless (entityExplicitAttributes parent == smallArrayFromList [attribute "NAME" "LABEL"])
    (fail "representation_item explicit name attribute differs")
  tape <- lexed "ENTITY child ABSTRACT SUPERTYPE OF (ONEOF(a,b) ANDOR c AND d) SUBTYPE OF (left,right); x,y : OPTIONAL LIST [1:?] OF REAL; SELF\\left.z RENAMED q : INTEGER; WHERE"
  (layout,end) <- either (fail . show) pure (parseEntityLayoutAt tape 0)
  let named = SubtypeName . TypeName
      expectedConstraint = AndOr (OneOf (smallArrayFromList [named "A",named "B"])) (AllOf (named "C") (named "D"))
      field label = Attribute (DeclaredAttribute (TypeName label)) Optional
        (ListType (Just (Bounds (BoundInteger 1) IndeterminateBound)) Repeated (RealType Nothing))
  unless (entityInstantiation layout == Abstract
       && entitySubtypeConstraint layout == Just expectedConstraint
       && entitySupertypes layout == smallArrayFromList [TypeName "LEFT",TypeName "RIGHT"]
       && entityExplicitAttributes layout == smallArrayFromList
          [field "X",field "Y",Attribute (RedeclaredAttribute (TypeName "LEFT") (TypeName "Z") (Just (TypeName "Q"))) Required IntegerType]
       && fmap third (L.tokenAt tape end) == Just "WHERE")
    (fail ("structured entity layout differs: " ++ show layout))
  forM_ ["ENTITY;", "ENTITY x SUPERTYPE; END_ENTITY", "ENTITY x SUBTYPE OF (); END_ENTITY",
         "ENTITY x; y : OPTIONAL; END_ENTITY", "ENTITY x; SELF.z : INTEGER; END_ENTITY",
         "ENTITY x; y : REAL", "ENTITY x; y : LIST OF OPTIONAL REAL; END_ENTITY"] $ \source -> do
    invalid <- lexed source
    case parseEntityLayoutAt invalid 0 of
      Left _ -> pure ()
      Right result -> fail ("accepted invalid entity layout: " ++ show (source,result))
  let count = sum (map (sizeofSmallArray . entityExplicitAttributes) (Map.elems entities))
  putStrLn ("EXPRESS entity layouts: all 2407 parsed; " ++ show count ++ " declared/redeclared explicit attributes")
  where
    third (_,_,text) = text
    attribute label typeName = Attribute (DeclaredAttribute (TypeName label)) Required $ case typeName of
      "INTEGER" -> IntegerType
      "LOGICAL" -> LogicalType
      _ -> NamedType (TypeName typeName)
    collect !i !entities = case L.tokenAt schema i of
      Nothing -> pure entities
      Just (L.Name,_,"ENTITY") -> do
        (layout,end) <- either (fail . show) pure (parseEntityLayoutAt schema i)
        case L.tokenAt schema end of
          Just (L.Name,_,marker) | marker `elem` ["DERIVE","INVERSE","UNIQUE","WHERE","END_ENTITY"] -> pure ()
          result -> fail ("entity layout did not end at a section boundary: " ++ show result)
        let key = entityTypeName layout
        unless (Map.notMember key entities) (fail ("duplicate fixture entity: " ++ show key))
        collect end (Map.insert key layout entities)
      Just _ -> collect (i+1) entities

lookupEntity :: Map.Map TypeName (EntityLayout TypeName) -> B.ByteString -> IO (EntityLayout TypeName)
lookupEntity entities label = maybe (fail ("missing entity: " ++ show label)) pure (Map.lookup (TypeName label) entities)

lexed :: B.ByteString -> IO L.Tokens
lexed = either (fail . show) pure . L.lexExpress
