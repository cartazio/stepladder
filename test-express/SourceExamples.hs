{-# LANGUAGE OverloadedStrings #-}
module SourceExamples (checkSource) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString.Char8 as B
import Data.Foldable (toList)
import Data.Primitive.SmallArray (sizeofSmallArray, smallArrayFromList)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Extract (SchemaLayout(..), layoutFromSource)
import Stepladder.Express.Schema (bindSchema, schemaSize)
import Stepladder.Express.Source
import ExpressionFixtures
import Stepladder.Express.Type
import Stepladder.Express.Entity (AttributeName(..))

checkSource :: L.Tokens -> IO ()
checkSource ap242 = do
  source <- corpus "AP242" ap242 2935
  let entities = [entity | SourceEntity entity <- toList (sourceDeclarations source)]
  unless (sum (map (sizeofSmallArray . sourceDerived) entities) == 555)
    (fail "whole schema lost derived expressions")
  unless (length [() | SourceRule _ <- toList (sourceDeclarations source)] == 58)
    (fail "whole schema lost global rules")
  forM_ [("ap203.exp",323), ("ap214e3.exp",1107), ("ap238.exp",573)] $ \(file,count) -> do
    tape <- lexed =<< B.readFile ("test/upstream/express/" ++ file)
    _ <- corpus file tape count
    pure ()
  example <- lexed "SCHEMA s 'v1'; USE FROM other (a AS b); REFERENCE FROM more; SUBTYPE_CONSTRAINT c FOR base; ABSTRACT SUPERTYPE; TOTAL_OVER(a,b); ONEOF(a,b); END_SUBTYPE_CONSTRAINT; END_SCHEMA;"
  parsed <- either (fail . show) pure (parseSchemaSource example)
  unless (sizeofSmallArray (sourceInterfaces parsed) == 2 && sizeofSmallArray (sourceDeclarations parsed) == 1)
    (fail "imports or standalone subtype constraint were discarded")
  entityTape <- lexed "SCHEMA s; ENTITY child SUBTYPE OF(parent); x : INTEGER; DERIVE y : INTEGER := x+1; INVERSE incoming : SET [0:?] OF edge FOR edge.target; UNIQUE u: SELF\\parent.id,x; WHERE w: x>=0; END_ENTITY; END_SCHEMA;"
  entitySchema <- either (fail . show) pure (parseSchemaSource entityTape)
  case toList (sourceDeclarations entitySchema) of
    [SourceEntity entity] -> do
      unless (sourceInverse entity == smallArrayFromList
        [InverseAttribute (DeclaredAttribute (TypeName "INCOMING"))
          (InverseSet (Just (Bounds (integerBound 0) unknownBound)))
          (TypeName "EDGE") (Role (Just (TypeName "EDGE")) (TypeName "TARGET"))])
        (fail "inverse role qualification or multiplicity lost")
      unless (sourceUnique entity == smallArrayFromList
        [UniqueRule (Just (TypeName "U")) (smallArrayFromList
          [RedeclaredAttribute (TypeName "PARENT") (TypeName "ID") Nothing, DeclaredAttribute (TypeName "X")])])
        (fail "uniqueness tuple or inherited attribute lost")
      unless (sizeofSmallArray (sourceDerived entity) == 1 && sizeofSmallArray (sourceWhere entity) == 1)
        (fail "entity computed field or predicate lost")
    _ -> fail "entity declaration was not retained"
  forM_ [ "SCHEMA s; TYPE t = REAL; WHERE END_TYPE; END_SCHEMA;"
        , "SCHEMA s; ENTITY e; INVERSE x : LIST OF e FOR y; END_ENTITY; END_SCHEMA;"
        , "SCHEMA s; ENTITY e; UNIQUE END_ENTITY; END_SCHEMA;"
        , "SCHEMA s; FUNCTION f : REAL; RETURN(1.); END_SCHEMA;"
        , "SCHEMA s; END_SCHEMA; trailing"
        ] $ \input -> do
    tape <- lexed input
    case parseSchemaSource tape of
      Left _ -> pure ()
      Right _ -> fail ("accepted malformed schema: " ++ show input)

corpus :: String -> L.Tokens -> Int -> IO SchemaSource
corpus label tape expected = do
  source <- either (fail . ((label ++ ": ") ++) . show) pure (parseSchemaSource tape)
  projected <- either fail pure (layoutFromSource source)
  bound <- either (fail . show) pure (bindSchema (toList (schemaLayoutDeclarations projected)))
  unless (schemaSize bound == expected) (fail (label ++ ": projected declaration count changed"))
  putStrLn (label ++ ": complete retained schema parsed; projected layout bindings checked")
  pure source

lexed :: B.ByteString -> IO L.Tokens
lexed = either (fail . show) pure . L.lexExpress
