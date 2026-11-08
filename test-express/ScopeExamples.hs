{-# LANGUAGE OverloadedStrings #-}
module ScopeExamples (checkScopes) where

import Control.Monad (forM_, unless)
import qualified Data.ByteString.Char8 as B
import Data.Foldable (toList)
import Data.Primitive.SmallArray (sizeofSmallArray)
import qualified Stepladder.Express.Lexer as L
import Stepladder.Express.Routine
import Stepladder.Express.Scope
import Stepladder.Express.Source
import Stepladder.Express.Type

checkScopes :: L.Tokens -> IO ()
checkScopes ap242 = do
  source <- either (fail . show) pure (parseSchemaSource ap242)
  checkSourceScopes source
  forM_ ["ap203.exp", "ap214e3.exp", "ap238.exp"] $ \file -> do
    bytes <- B.readFile ("test/upstream/express/" ++ file)
    parsed bytes >>= checkSourceScopes
  example <- parsed "SCHEMA s; FUNCTION f(t : t) : t; FUNCTION g : t; RETURN(t); END_FUNCTION; LOCAL e : e; END_LOCAL; RETURN(g()); END_FUNCTION; TYPE t = REAL; END_TYPE; ENTITY e; END_ENTITY; TYPE a = ENUMERATION OF (shared,left); END_TYPE; TYPE b = ENUMERATION OF (shared,right); END_TYPE; END_SCHEMA;"
  root <- either (fail . show) pure (schemaScope example)
  f <- routine root "F"
  inner <- either (fail . show) pure (routineScope root f)
  case scopedValue <$> lookupBinding (TypeName "t") inner of
    Just (ParameterBinding ByValue (NamedType (TypeName "T"))) -> pure ()
    _ -> fail "parameter did not shadow outer value lookup"
  case scopedValue <$> lookupType (TypeName "t") inner of
    Right (SourceType (TypeName "T") (RealType Nothing) _) -> pure ()
    _ -> fail "same-spelled parameter hid the outer type"
  case scopedValue <$> lookupType (TypeName "E") inner of
    Right (SourceEntity _) -> pure ()
    _ -> fail "same-spelled local hid the outer entity type"
  g <- routine inner "G"
  nested <- either (fail . show) pure (routineScope inner g)
  unless (bindingAddress (TypeName "f") root == bindingAddress (TypeName "F") nested)
    (fail "outer declaration address changed with lookup scope or case")
  siblings <- parsed "SCHEMA s; FUNCTION f : INTEGER; FUNCTION h : INTEGER; RETURN(1); END_FUNCTION; RETURN(h()); END_FUNCTION; FUNCTION g : INTEGER; FUNCTION h : INTEGER; RETURN(2); END_FUNCTION; RETURN(h()); END_FUNCTION; END_SCHEMA;"
  siblingsRoot <- either (fail . show) pure (schemaScope siblings)
  siblingF <- routine siblingsRoot "F"
  siblingG <- routine siblingsRoot "G"
  frameF <- either (fail . show) pure (routineScope siblingsRoot siblingF)
  frameG <- either (fail . show) pure (routineScope siblingsRoot siblingG)
  case (bindingAddress (TypeName "H") frameF,bindingAddress (TypeName "H") frameG) of
    (Just a,Just b) | a /= b -> pure ()
    _ -> fail "same-spelled sibling declarations shared an address"
  unless (bindingAddress (TypeName "MISSING") frameF == Nothing)
    (fail "unresolved name acquired a declaration address")
  case scopedValue <$> lookupType (TypeName "T") nested of
    Right (SourceType _ _ _) -> pure ()
    _ -> fail "nested scope lost outer type/value coexistence"
  unless (sizeofSmallArray (enumerationCandidates (TypeName "shared") root) == 2)
    (fail "ambiguous enumeration member was overwritten")
  unless (sizeofSmallArray (enumerationCandidates (TypeName "left") root) == 1)
    (fail "unique enumeration member lost")
  lexical <- parsed "SCHEMA s; TYPE t = u; END_TYPE; TYPE u = REAL; END_TYPE; FUNCTION f : t; TYPE u = INTEGER; END_TYPE; RETURN(1.); END_FUNCTION; END_SCHEMA;"
  lexicalRoot <- either (fail . show) pure (schemaScope lexical)
  lexicalRoutine <- routine lexicalRoot "F"
  lexicalInner <- either (fail . show) pure (routineScope lexicalRoot lexicalRoutine)
  outerType <- either (fail . show) pure (lookupType (TypeName "T") lexicalInner)
  case scopedValue outerType of
    SourceType _ body _ -> do
      resolved <- either (fail . show) pure (resolveTypeNames (definingScope outerType) body)
      case resolved of
        NamedType target | SourceType _ (RealType Nothing) _ <- scopedValue target -> pure ()
        _ -> fail "outer type resolved in caller scope instead of defining scope"
    _ -> fail "expected outer alias"
  case scopedValue <$> lookupType (TypeName "U") lexicalInner of
    Right (SourceType _ IntegerType _) -> pure ()
    _ -> fail "local type did not shadow outer type"
  case scopedValue <$> resolveTypeHead lexicalInner (NamedType (TypeName "T")) of
    Right (RealType Nothing) -> pure ()
    _ -> fail "alias unfolding captured a caller's local type"
  -- The two T declarations are distinct: inner T -> outer U -> outer T.
  repeated <- parsed "SCHEMA s; TYPE t = INTEGER; END_TYPE; TYPE u = t; END_TYPE; FUNCTION f : t; TYPE t = u; END_TYPE; RETURN(1); END_FUNCTION; END_SCHEMA;"
  repeatedRoot <- either (fail . show) pure (schemaScope repeated)
  repeatedRoutine <- routine repeatedRoot "F"
  repeatedFrame <- either (fail . show) pure (routineScope repeatedRoot repeatedRoutine)
  case scopedValue <$> resolveTypeHead repeatedFrame (NamedType (TypeName "T")) of
    Right IntegerType -> pure ()
    _ -> fail "same-spelled aliases in distinct scopes were mistaken for a cycle"
  forM_ ["TYPE t = t; END_TYPE;", "TYPE t = u; END_TYPE; TYPE u = t; END_TYPE;"] $ \body -> do
    cyclic <- parsed ("SCHEMA s; " <> body <> " END_SCHEMA;")
    cyclicRoot <- either (fail . show) pure (schemaScope cyclic)
    case resolveTypeHead cyclicRoot (NamedType (TypeName "T")) of
      Left (CyclicTypeAlias _) -> pure ()
      _ -> fail "cyclic aliases escaped head resolution"
  repeatedMember <- parsed "SCHEMA s; TYPE e = ENUMERATION OF (x,x); END_TYPE; END_SCHEMA;"
  case schemaScope repeatedMember of
    Left (DuplicateEnumerationMember (TypeName "E") (TypeName "X")) -> pure ()
    _ -> fail "duplicate member within one enumeration was accepted"
  shadow <- parsed "SCHEMA s; TYPE t = REAL; END_TYPE; FUNCTION f : REAL; CONSTANT t : INTEGER := 1; END_CONSTANT; RETURN(t); END_FUNCTION; END_SCHEMA;"
  shadowRoot <- either (fail . show) pure (schemaScope shadow)
  shadowRoutine <- routine shadowRoot "F"
  shadowScope <- either (fail . show) pure (routineScope shadowRoot shadowRoutine)
  case scopedValue <$> lookupType (TypeName "T") shadowScope of
    Right (SourceType (TypeName "T") (RealType Nothing) _) -> pure ()
    _ -> fail "inner constant hid outer named type (Part 11:2004 10.2(d))"
  case scopedValue <$> lookupBinding (TypeName "T") shadowScope of
    Just (ConstantBinding _) -> pure ()
    _ -> fail "outer type replaced the inner constant in value lookup"
  functionShadow <- parsed "SCHEMA s; TYPE t = REAL; END_TYPE; FUNCTION f : REAL; FUNCTION t : INTEGER; RETURN(1); END_FUNCTION; RETURN(t()); END_FUNCTION; END_SCHEMA;"
  functionRoot <- either (fail . show) pure (schemaScope functionShadow)
  functionOuter <- routine functionRoot "F"
  functionFrame <- either (fail . show) pure (routineScope functionRoot functionOuter)
  case scopedValue <$> lookupType (TypeName "T") functionFrame of
    Right (SourceType _ (RealType Nothing) _) -> pure ()
    _ -> fail "inner function hid outer named type"
  _ <- routine functionFrame "T"
  case lookupType (TypeName "F") functionFrame of
    Left (NotTypeName (TypeName "F")) -> pure ()
    _ -> fail "non-type name without outer type resolved as a type"
  case lookupType (TypeName "MISSING") functionFrame of
    Left (UnknownName (TypeName "MISSING")) -> pure ()
    _ -> fail "missing name confused with visible non-type binding"
  ruleSource <- parsed "SCHEMA s; ENTITY e; END_ENTITY; RULE r FOR (e); LOCAL n : INTEGER; END_LOCAL; n := SIZEOF(e); WHERE nonempty: n > 0; END_RULE; END_SCHEMA;"
  ruleRoot <- either (fail . show) pure (schemaScope ruleSource)
  case scopedValue <$> lookupBinding (TypeName "R") ruleRoot of
    Just (DeclarationBinding (SourceRule value)) -> do
      ruleFrame <- either (fail . show) pure (ruleScope ruleRoot value)
      case scopedValue <$> lookupBinding (TypeName "E") ruleFrame of
        Just (PopulationBinding target) | sourceEntityName (scopedValue target) == TypeName "E" -> pure ()
        _ -> fail "rule population did not resolve to its entity"
      case scopedValue <$> lookupType (TypeName "E") ruleFrame of
        Right (SourceEntity _) -> pure ()
        _ -> fail "rule population hid its entity type"
      case scopedValue <$> lookupBinding (TypeName "N") ruleFrame of
        Just (LocalBinding IntegerType) -> pure ()
        _ -> fail "rule algorithm local unavailable to its WHERE scope"
    _ -> fail "missing global rule"
  forM_ ["SCHEMA s; TYPE t = REAL; END_TYPE; RULE r FOR(t); WHERE TRUE; END_RULE; END_SCHEMA;",
         "SCHEMA s; RULE r FOR(missing); WHERE TRUE; END_RULE; END_SCHEMA;"] $ \input -> do
    invalid <- parsed input
    outer <- either (fail . show) pure (schemaScope invalid)
    case scopedValue <$> lookupBinding (TypeName "R") outer of
      Just (DeclarationBinding (SourceRule value)) -> case ruleScope outer value of
        Left _ -> pure ()
        Right _ -> fail "non-entity rule population accepted"
      _ -> fail "missing invalid rule fixture"
  forM_ ["SCHEMA s; TYPE x = REAL; END_TYPE; FUNCTION x : REAL; RETURN(1.); END_FUNCTION; END_SCHEMA;",
         "SCHEMA s; FUNCTION f(x : REAL) : REAL; LOCAL x : REAL; END_LOCAL; RETURN(x); END_FUNCTION; END_SCHEMA;"] $ \input -> do
    duplicate <- parsed input
    case schemaScope duplicate of
      Left (DuplicateName _) -> pure ()
      Left problem -> fail (show problem)
      Right outer -> do
        f' <- routine outer "F"
        case routineScope outer f' of
          Left (DuplicateName _) -> pure ()
          _ -> fail "duplicate routine binding was accepted"
  putStrLn "EXPRESS scopes: four schemas, routine/rule type names and rule populations; lexical owners, shadowing and enum ambiguity passed"

checkSourceScopes :: SchemaSource -> IO ()
checkSourceScopes source = do
  root <- either (fail . show) pure (schemaScope source)
  descend root (sourceDeclarations source)
  where
    descend outer declarations = forM_ (toList declarations) $ \declaration -> case declaration of
      SourceRoutine value -> do
        inner <- either (fail . show) pure (routineScope outer value)
        let resolve valueType = either (fail . show) (const (pure ())) (resolveTypeNames inner valueType)
        forM_ (toList (routineParameters value)) (resolve . parameterType)
        case routineKind value of
          Function result -> resolve result
          Procedure -> pure ()
        forM_ (toList (algorithmLocals (routineAlgorithm value))) $ \(Local _ valueType _) -> resolve valueType
        forM_ (toList (algorithmConstants (routineAlgorithm value))) $ \(ConstantDeclaration _ valueType _) -> resolve valueType
        descend inner (algorithmNested (routineAlgorithm value))
      SourceRule value -> do
        inner <- either (fail . show) pure (ruleScope outer value)
        let body = ruleAlgorithm value
            resolve valueType = either (fail . show) (const (pure ())) (resolveTypeNames inner valueType)
        forM_ (toList (algorithmLocals body)) $ \(Local _ valueType _) -> resolve valueType
        forM_ (toList (algorithmConstants body)) $ \(ConstantDeclaration _ valueType _) -> resolve valueType
        descend inner (algorithmNested body)
      _ -> pure ()

routine :: Scope -> B.ByteString -> IO (Routine SourceDeclaration)
routine scope name = case scopedValue <$> lookupBinding (TypeName name) scope of
  Just (DeclarationBinding (SourceRoutine value)) -> pure value
  _ -> fail ("missing routine " ++ show name)

parsed :: B.ByteString -> IO SchemaSource
parsed source = do
  tape <- either (fail . show) pure (L.lexExpress source)
  either (fail . show) pure (parseSchemaSource tape)
