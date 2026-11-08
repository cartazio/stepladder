{-# LANGUAGE OverloadedStrings #-}
module SchemaLaws (checkSchema) where

import Control.Monad (unless, forM_)
import qualified Data.ByteString.Char8 as B
import Data.Char (toUpper)
import Data.Foldable (toList)
import Data.List (sort, sortOn)
import Data.List.NonEmpty (NonEmpty(..))
import Data.Primitive.SmallArray (smallArrayFromList)
import qualified Stepladder.Express.Lexer as L
import ExpressionFixtures
import Stepladder.Express.Type
import Stepladder.Express.Entity
import Stepladder.Express.Schema
import Stepladder.Express.Extract
import Stepladder.Express.Haskell (generateTypes, generateDecoders, generateEventDecoders, generateEncoders, generateExternalEncoders, generateExternalDecoders, generateComposite, generateRecordDispatch, generateComponents, SchemaModules(..), generateDispatch)
import qualified Stepladder.Express.Names as Names
import Stepladder.Express.Haskell (generateComponentDecoders)
import Stepladder.Express.Layout

-- These are the schema names declared by the large Voron/Scania inputs.
-- Successful layout binding is not instance validation or rule evaluation.
checkBenchmarkSchemas :: IO ()
checkBenchmarkSchemas = forM_
  [("ap203.exp", "CONFIG_CONTROL_DESIGN"),
   ("ap214e3.exp", "AUTOMOTIVE_DESIGN"),
   ("ap238.exp", "INTEGRATED_CNC_SCHEMA")] $ \(file, expectedName) -> do
    bytes <- B.readFile ("test/upstream/express/" ++ file)
    tokens <- either (fail . show) pure (L.lexExpress bytes)
    extracted <- either (fail . show) pure (extractLayout tokens)
    unless (schemaLayoutName extracted == TypeName expectedName)
      (fail ("wrong benchmark schema: " ++ file))
    let declarations = toList (schemaLayoutDeclarations extracted)
    schema <- either (fail . show) pure (bindSchema declarations)
    case [name | (name, EntityType _) <- declarations] of
      first : rest | file == "ap203.exp" -> do
        forM_
          [(".hs", generateTypes "Stepladder.AP203" extracted),
           ("/Decode.hs", generateDecoders "Stepladder.AP203.Decode" "Stepladder.AP203" extracted),
           ("/Events.hs", generateEventDecoders "Stepladder.AP203.Events" "Stepladder.AP203" extracted),
           ("/Components.hs", generateComponents "Stepladder.AP203.Components" "Stepladder.AP203" "Stepladder.AP203.Events" "Stepladder.AP203.Encode" extracted),
           ("/Encode.hs", generateEncoders "Stepladder.AP203.Encode" "Stepladder.AP203" extracted),
           ("/External.hs", generateExternalEncoders "Stepladder.AP203.External" "Stepladder.AP203" "Stepladder.AP203.Encode" extracted),
           ("/Records.hs", generateExternalDecoders "Stepladder.AP203.Records" "Stepladder.AP203" "Stepladder.AP203.Events" extracted),
           ("/Dispatch.hs", generateDispatch "Stepladder.AP203.Dispatch"
             (SchemaModules "Stepladder.AP203" "Stepladder.AP203.Decode" "Stepladder.AP203.Events" "Stepladder.AP203.Encode") extracted),
           ("/RecordDispatch.hs", generateRecordDispatch "Stepladder.AP203.RecordDispatch" "Stepladder.AP203"
             "Stepladder.AP203.Events" "Stepladder.AP203.External" (first :| rest) extracted)] $ \(suffix, generated) -> do
          expected <- either fail pure generated
          actual <- readFile ("schema-ap203/Stepladder/AP203" ++ suffix)
          unless (actual == expected) (fail ("AP203 generated module differs: " ++ suffix))
      _ -> pure ()
    if file == "ap214e3.exp" then
      forM_
        [(".hs", generateTypes "Stepladder.AP214" extracted),
         ("/Decode.hs", generateDecoders "Stepladder.AP214.Decode" "Stepladder.AP214" extracted),
         ("/Events.hs", generateEventDecoders "Stepladder.AP214.Events" "Stepladder.AP214" extracted),
         ("/Encode.hs", generateEncoders "Stepladder.AP214.Encode" "Stepladder.AP214" extracted),
         ("/Components.hs", generateComponents "Stepladder.AP214.Components" "Stepladder.AP214" "Stepladder.AP214.Events" "Stepladder.AP214.Encode" extracted),
         ("/ComponentDecode.hs", generateComponentDecoders "Stepladder.AP214.ComponentDecode" "Stepladder.AP214.Components" "Stepladder.AP214.Decode" extracted),
         ("/Dispatch.hs", generateDispatch "Stepladder.AP214.Dispatch"
           (SchemaModules "Stepladder.AP214" "Stepladder.AP214.Decode" "Stepladder.AP214.Events" "Stepladder.AP214.Encode") extracted)] $ \(suffix, generated) -> do
        expected <- either fail pure generated
        actual <- readFile ("schema-ap214/Stepladder/AP214" ++ suffix)
        unless (actual == expected) (fail ("AP214 generated module differs: " ++ suffix))
      else pure ()
    checkCommonCompositions schema
    forM_ declarations $ \(name, body) -> case body of
      DefinedType _ -> pure ()
      EntityType _ -> do
        declaration <- lookupRequired schema name
        _ <- either (fail . show) pure (compileEntityLayout declaration)
        _ <- either fail pure (componentParameters declaration)
        checkExternalMapping declaration
        _ <- either fail pure (immediateParentViews declaration)
        pure ()
    putStrLn (file ++ ": " ++ show (length declarations) ++ " declarations bound; entity layouts compiled")

-- Every domain parameter occurs once, and regrouping preserves its effective
-- declaration. Empty ancestors remain represented even though they add no slot.
checkExternalMapping :: Declaration -> IO ()
checkExternalMapping declaration = do
  components <- either fail pure (externalComponents declaration)
  lineage <- either (fail . show) (pure . toList) (entityLineage declaration)
  slots <- either (fail . show) (pure . toList) (entityParameterSlots declaration)
  let owners = [declarationName owner | ExternalComponent owner _ <- components]
      flattened = concat [fields | ExternalComponent _ fields <- components]
      signature slot = (declarationName (slotOrigin slot), slotOriginalName slot,
        declarationName (slotDeclaration slot), fmap declarationName (slotAttribute slot), slotMode slot)
  unless (owners == sort (map declarationName lineage) &&
          map fst (sortOn fst flattened) == [0 .. length slots - 1] &&
          map (signature . snd) (sortOn fst flattened) == map signature slots)
    (fail ("external layout is not a lossless parameter permutation: " ++ show declaration))
  forM_ components $ \(ExternalComponent owner fields) -> do
    declared <- either fail pure (componentParameters owner)
    unless (map (slotOriginalName . snd) fields == map slotOriginalName declared)
      (fail ("external component changed original field order: " ++ show owner))

-- Combinations found in the real machine files; these exercise the general
-- merger and are not a registry of hard-coded supported runtime shapes.
checkCommonCompositions :: Schema -> IO ()
checkCommonCompositions schema = forM_
  ["RATIONAL_B_SPLINE_CURVE" :| ["B_SPLINE_CURVE_WITH_KNOTS"],
   "RATIONAL_B_SPLINE_SURFACE" :| ["B_SPLINE_SURFACE_WITH_KNOTS"],
   "REPRESENTATION_RELATIONSHIP_WITH_TRANSFORMATION" :| ["SHAPE_REPRESENTATION_RELATIONSHIP"],
   "GEOMETRIC_REPRESENTATION_CONTEXT" :| ["GLOBAL_UNIT_ASSIGNED_CONTEXT", "GLOBAL_UNCERTAINTY_ASSIGNED_CONTEXT"],
   "SI_UNIT" :| ["LENGTH_UNIT"],
   "CONVERSION_BASED_UNIT" :| ["PLANE_ANGLE_UNIT"]] $ \names -> do
    layout <- either fail pure (composeLayout schema (fmap TypeName names))
    let fields = concat [parameters | ExternalComponent _ parameters <- compositeRecords layout]
        identities = [(declarationName (slotOrigin slot), slotOriginalName slot) | (_,slot) <- fields]
    unless (map fst fields == [0 .. length fields - 1] &&
            and (zipWith (/=) (sort identities) (drop 1 (sort identities))))
      (fail "machine composite has duplicated field identity or noncontiguous positions")

checkSchema :: L.Tokens -> IO ()
checkSchema tokens = do
  checkBenchmarkSchemas
  let range lo hi = Bounds (integerBound lo) (integerBound hi)
  unless (aggregateExtent (ArrayType (range (-2) 0) Required Repeated (RealType Nothing)) == Right (Just (ExactExtent 3)) &&
          aggregateExtent (ListType (Just (range 1 3)) Repeated (RealType Nothing)) == Right (Just (BoundedExtent 1 3)) &&
          aggregateExtent (ListType (Just (range 3 3)) Repeated (RealType Nothing)) == Right (Just (ExactExtent 3)) &&
          aggregateExtent (ListType Nothing Repeated IntegerType) == Right (Just (UnboundedExtent 0)) &&
          aggregateExtent (ArrayType (Bounds (integerBound 1) (nameBound (TypeName "N"))) Required Repeated IntegerType) == Right (Just UnresolvedExtent) &&
          aggregateExtent IntegerType == Right Nothing)
    (fail "aggregate extent confused indices, cardinality, or unresolved bounds")
  forM_ [ListType (Just (range (-1) 3)) Repeated IntegerType,
         ArrayType (range 3 1) Required Repeated IntegerType] $ \invalid ->
    case aggregateExtent invalid of
      Left _ -> pure ()
      Right _ -> fail "invalid static aggregate bounds accepted"
  declarations <- collect 0 []
  extracted <- either (fail . show) pure (extractLayout tokens)
  let choiceNames = TypeName "GEOMETRIC_REPRESENTATION_CONTEXT" :| map TypeName
        ["GEOMETRIC_REPRESENTATION_CONTEXT_WITH_PARAMETER", "NAMED_UNIT", "SI_UNIT", "TIME_UNIT",
         "EDGE", "EDGE_CURVE", "ORIENTED_EDGE", "FACE", "FACE_SURFACE", "ORIENTED_FACE",
         "CONNECTED_FACE_SET", "OPEN_SHELL", "ORIENTED_OPEN_SHELL"]
  generatedChoice <- either fail pure (generateRecordDispatch "GeneratedRecordChoice" "Stepladder.AP242"
    "Stepladder.AP242.Events" "Stepladder.AP242.External"
    choiceNames extracted)
  actualChoice <- readFile "test-ap242/GeneratedRecordChoice.hs"
  unless (generatedChoice == actualChoice) (fail "generated record dispatch differs from schema")
  reversedChoice <- either fail pure (generateRecordDispatch "GeneratedRecordChoice" "Stepladder.AP242"
    "Stepladder.AP242.Events" "Stepladder.AP242.External"
    (TypeName "TIME_UNIT" :| reverse (toList choiceNames)) extracted)
  unless (reversedChoice == generatedChoice) (fail "record dispatch depends on candidate order or duplicates")
  case generateRecordDispatch "UnsupportedChoice" "Stepladder.AP242" "Stepladder.AP242.Events"
      "Stepladder.AP242.External" (TypeName "REPRESENTATION_MAP" :| [TypeName "SYMBOL_REPRESENTATION_MAP"]) extracted of
    Left _ -> pure ()
    Right _ -> fail "record dispatch silently conflated differently typed shared fields"
  let canonical (TypeName name, body) = (TypeName (B.map toUpper name), body)
  unless (toList (schemaLayoutDeclarations extracted) == map canonical declarations)
    (fail "library extraction differs from independent AP242 layout traversal")
  checkExtraction
  expectedTypes <- either fail pure (generateTypes "Stepladder.AP242" extracted)
  expectedDecoders <- either fail pure (generateDecoders "Stepladder.AP242.Decode" "Stepladder.AP242" extracted)
  actualTypes <- readFile "schema-ap242/Stepladder/AP242.hs"
  actualDecoders <- readFile "schema-ap242/Stepladder/AP242/Decode.hs"
  expectedEncoders <- either fail pure (generateEncoders "Stepladder.AP242.Encode" "Stepladder.AP242" extracted)
  actualEncoders <- readFile "schema-ap242/Stepladder/AP242/Encode.hs"
  expectedExternal <- either fail pure (generateExternalEncoders "Stepladder.AP242.External" "Stepladder.AP242" "Stepladder.AP242.Encode" extracted)
  actualExternal <- readFile "schema-ap242/Stepladder/AP242/External.hs"
  unless (actualExternal == expectedExternal) (fail "checked-in external writers differ from generator")
  expectedRecords <- either fail pure (generateExternalDecoders "Stepladder.AP242.Records" "Stepladder.AP242" "Stepladder.AP242.Events" extracted)
  actualRecords <- readFile "schema-ap242/Stepladder/AP242/Records.hs"
  unless (actualRecords == expectedRecords) (fail "checked-in external readers differ from generator")
  forM_ [("GeneratedRationalCurve", TypeName "RATIONAL_B_SPLINE_CURVE" :| [TypeName "B_SPLINE_CURVE_WITH_KNOTS"]),
         ("GeneratedLengthUnit", TypeName "SI_UNIT" :| [TypeName "LENGTH_UNIT"])] $ \(moduleName, leaves) -> do
    generated <- either fail pure (generateComposite moduleName "Stepladder.AP242" "Stepladder.AP242.Events"
      "Stepladder.AP242.Encode" leaves extracted)
    actual <- readFile ("test-ap242/" ++ moduleName ++ ".hs")
    unless (generated == actual) (fail "checked-in composite differs from schema generation")
  expectedEvents <- either fail pure (generateEventDecoders "Stepladder.AP242.Events" "Stepladder.AP242" extracted)
  actualEvents <- readFile "schema-ap242/Stepladder/AP242/Events.hs"
  expectedDispatch <- either fail pure (generateDispatch "Stepladder.AP242.Dispatch"
    (SchemaModules "Stepladder.AP242" "Stepladder.AP242.Decode" "Stepladder.AP242.Events" "Stepladder.AP242.Encode") extracted)
  actualDispatch <- readFile "schema-ap242/Stepladder/AP242/Dispatch.hs"
  unless (actualTypes == expectedTypes && actualDecoders == expectedDecoders && actualEncoders == expectedEncoders && actualEvents == expectedEvents && actualDispatch == expectedDispatch)
    (fail "checked-in AP242 types/decoders/encoders differ from schema generator output")
  schema <- either (fail . show) pure (bindSchema declarations)
  unless (schemaSize schema == 2935) (fail "AP242 declaration environment is incomplete")
  checkCommonCompositions schema
  forM_ declarations $ \(name, body) -> case body of
    DefinedType _ -> pure ()
    EntityType _ -> do
      declaration <- lookupRequired schema name
      _ <- either (fail . show) pure (explicitAttributeSlots declaration)
      _ <- either (fail . show) pure (entityParameterSlots declaration)
      _ <- either (fail . show) pure (compileEntityLayout declaration)
      _ <- either fail pure (immediateParentViews declaration)
      generatedLayout <- either fail pure (recordLayout declaration)
      checkExternalMapping declaration
      unless (constructorArity generatedLayout < 20) (fail "generated record has 20 or more fields")
      ancestors <- either (fail . show) (pure . toList) (entityLineage declaration)
      let check seen [] = unless (take 1 seen == [declarationName declaration])
            (fail "lineage does not end with requested entity")
          check seen (ancestor:rest) = case declarationBody ancestor of
            DefinedType _ -> fail "lineage contains a defined type"
            EntityType layout -> do
              unless (declarationName ancestor `notElem` seen &&
                all ((`elem` seen) . declarationName) (toList (entitySupertypes layout)))
                (fail ("invalid AP242 lineage: " ++ show name))
              check (declarationName ancestor:seen) rest
      check [] ancestors
  point <- entity schema (TypeName "cartesian_point")
  pair <- lookupRequired schema (TypeName "KINEMATIC_PAIR")
  ranged <- lookupRequired schema (TypeName "LOW_ORDER_KINEMATIC_PAIR_WITH_RANGE")
  rangedLayout <- either fail pure (recordLayout ranged)
  unless (constructorArity rangedLayout == 13 &&
      fmap declarationName (inheritedRecord rangedLayout) == Just (TypeName "LOW_ORDER_KINEMATIC_PAIR"))
    (fail "wide kinematic record did not compose its schema-defined parent")
  pairSlots <- either (fail . show) (pure . toList) (entityParameterSlots pair)
  let pairNames = [(declarationName (slotOrigin slot), slotMode slot)
                  | slot <- pairSlots, slotOriginalName slot == TypeName "NAME"]
  unless (pairNames == [(TypeName "REPRESENTATION_ITEM", Supplied),
                       (TypeName "ITEM_DEFINED_TRANSFORMATION", Computed)])
    (fail "kinematic pair merged qualified NAME fields or marked the wrong one computed")
  pointDeclaration <- lookupRequired schema (TypeName "cartesian_point")
  pointSlots <- either (fail . show) (pure . toList) (explicitAttributeSlots pointDeclaration)
  unless (map slotOriginalName pointSlots == map TypeName ["NAME", "COORDINATES"])
    (fail "Cartesian point inherited parameter slots differ")
  pointComponent <- either fail pure (componentParameters pointDeclaration)
  unless (map slotOriginalName pointComponent == [TypeName "COORDINATES"])
    (fail "external Cartesian point component repeated inherited name")
  pointExternal <- either fail pure (externalComponents pointDeclaration)
  unless ([(declarationName owner, map fst fields) | ExternalComponent owner fields <- pointExternal] ==
      [(TypeName "CARTESIAN_POINT", [1]), (TypeName "GEOMETRIC_REPRESENTATION_ITEM", []),
       (TypeName "POINT", []), (TypeName "REPRESENTATION_ITEM", [0])])
    (fail "external mapping lost alphabetical order, empty ancestors or domain positions")
  forM_ [("representation_item", ["NAME"]), ("named_unit", ["DIMENSIONS"]),
         ("si_unit", ["PREFIX", "NAME"]), ("length_unit", []),
         -- Component shapes present in the real Voron and Scania files.
         ("representation_relationship", ["NAME", "DESCRIPTION", "REP_1", "REP_2"]),
         ("representation_relationship_with_transformation", ["TRANSFORMATION_OPERATOR"]),
         ("shape_representation_relationship", []),
         ("conversion_based_unit", ["NAME", "CONVERSION_FACTOR"])] $ \(name, fields) -> do
    component <- lookupRequired schema (TypeName name)
    slots <- either fail pure (componentParameters component)
    unless (map slotOriginalName slots == map TypeName fields)
      (fail ("external component layout differs for " ++ show name))
  pointPlan <- either (fail . show) (pure . toList) (compileEntityLayout pointDeclaration)
  composedCurve <- either fail pure (composeLayout schema
    (TypeName "RATIONAL_B_SPLINE_CURVE" :| [TypeName "B_SPLINE_CURVE_WITH_KNOTS"]))
  reorderedCurve <- either fail pure (composeLayout schema
    (TypeName "B_SPLINE_CURVE_WITH_KNOTS" :| [TypeName "RATIONAL_B_SPLINE_CURVE", TypeName "B_SPLINE_CURVE"]))
  let componentSignature (CompositeLayout leaves records) =
        (map declarationName leaves,
         [(declarationName owner, [(position, declarationName (slotOrigin slot), slotOriginalName slot,
            declarationName (slotDeclaration slot), slotMode slot) | (position,slot) <- fields])
          | ExternalComponent owner fields <- records])
      curveFields = [slotOriginalName slot | ExternalComponent _ fields <- compositeRecords composedCurve,
                     (_,slot) <- fields]
  unless (componentSignature composedCurve == componentSignature reorderedCurve &&
          length curveFields == 10 && length (filter (== TypeName "CONTROL_POINTS_LIST") curveFields) == 1 &&
          TypeName "WEIGHTS_DATA" `elem` curveFields && TypeName "KNOTS" `elem` curveFields)
    (fail "multi-leaf curve composition duplicated shared fields or depended on leaf order")
  composedUnit <- either fail pure (composeLayout schema (TypeName "LENGTH_UNIT" :| [TypeName "SI_UNIT"]))
  unless ([slotMode slot | ExternalComponent _ fields <- compositeRecords composedUnit,
                          (_,slot) <- fields, slotOriginalName slot == TypeName "DIMENSIONS"] == [Computed])
    (fail "SI unit composition lost derived dimensions inherited through the other leaf")
  case map parameterType pointPlan of
    [StringType Nothing, ListType _ Repeated (RealType Nothing)] -> pure ()
    result -> fail ("point reader plan did not resolve numeric element type: " ++ show result)
  let entityWith name parents attributes = (TypeName name, EntityType
        (EntityLayout (TypeName name) Concrete Nothing
          (smallArrayFromList (map TypeName parents)) (smallArrayFromList attributes) (smallArrayFromList [])))
      field name = Attribute (DeclaredAttribute (TypeName name)) Required IntegerType
      replacement = Attribute (RedeclaredAttribute (TypeName "MIDDLE") (TypeName "X")
        (Just (TypeName "Y"))) Required (RealType Nothing)
  recursivePlans <- either (fail . show) pure (bindSchema
    [(TypeName "LOOP", DefinedType (ListType Nothing Repeated (NamedType (TypeName "LOOP"))))
    ,(TypeName "CHOICE", DefinedType (SelectType (smallArrayFromList [TypeName "CHOICE"])))
    ,entityWith "BAD" [] [Attribute (DeclaredAttribute (TypeName "VALUE")) Required (NamedType (TypeName "LOOP"))]
    ,entityWith "GOOD" [] [Attribute (DeclaredAttribute (TypeName "VALUE")) Required (NamedType (TypeName "CHOICE"))]])
  badPlan <- lookupRequired recursivePlans (TypeName "BAD")
  case compileEntityLayout badPlan of
    Left (RecursiveValueType names) | names == map TypeName ["LOOP","LOOP"] -> pure ()
    result -> fail ("recursive aggregate expansion not diagnosed: " ++ show result)
  goodPlan <- lookupRequired recursivePlans (TypeName "GOOD")
  choices <- either (fail . show) (pure . toList) (compileEntityLayout goodPlan)
  case map parameterType choices of
    [SelectType alternatives] | map declarationName (toList alternatives) == [TypeName "CHOICE"] -> pure ()
    result -> fail ("recursive SELECT did not remain finite: " ++ show result)
  renamedSchema <- either (fail . show) pure (bindSchema
    [entityWith "BASE" [] [field "X"], entityWith "MIDDLE" ["BASE"] [],
     entityWith "LEAF" ["MIDDLE"] [replacement, field "Z"]])
  renamedLeaf <- lookupRequired renamedSchema (TypeName "LEAF")
  parentViews <- either fail pure (immediateParentViews renamedLeaf)
  case parentViews of
    [ParentView parent [FieldView declared effective]] ->
      unless (declarationName parent == TypeName "MIDDLE" &&
              slotOriginalName declared == TypeName "X" &&
              declarationName (slotDeclaration declared) == TypeName "BASE" &&
              declarationName (slotDeclaration effective) == TypeName "LEAF")
        (fail "parent view lost original field identity or effective redeclaration")
    _ -> fail "parent views included transitive ancestors or child-only fields"
  renamedSlots <- either (fail . show) (pure . toList) (explicitAttributeSlots renamedLeaf)
  renamedComponent <- either fail pure (componentParameters renamedLeaf)
  unless (map slotOriginalName renamedComponent == [TypeName "Z"])
    (fail "external component repeated a redeclared ancestor field")
  case renamedSlots of
    [first, second] -> do
      unless
        (declarationName (slotOrigin first) == TypeName "BASE" &&
         slotOriginalName first == TypeName "X" &&
         declarationName (slotDeclaration first) == TypeName "LEAF" &&
         slotOriginalName second == TypeName "Z")
        (fail "redeclared inherited field lost storage identity or position")
      case slotAttribute first of
        Attribute (RedeclaredAttribute _ (TypeName "X") (Just (TypeName "Y")))
          Required (RealType Nothing) -> pure ()
        _ -> fail "redeclared field did not retain its effective type and name"
    _ -> fail "redeclaration added an extra parameter"
  unrelatedSchema <- either (fail . show) pure (bindSchema
    [entityWith "MIDDLE" [] [field "X"], entityWith "LEAF" [] [replacement]])
  unrelatedLeaf <- lookupRequired unrelatedSchema (TypeName "LEAF")
  case explicitAttributeSlots unrelatedLeaf of
    Left (InvalidAttributeTarget (TypeName "LEAF") (TypeName "MIDDLE") (TypeName "X")) -> pure ()
    result -> fail ("unrelated qualified attribute accepted: " ++ show result)
  let derivedOwner = TypeName "DERIVED"
      derivedBody = EntityLayout derivedOwner Concrete Nothing
        (smallArrayFromList [TypeName "BASE"]) (smallArrayFromList []) (smallArrayFromList [])
      headers = smallArrayFromList
        [DerivedHeader (RedeclaredAttribute (TypeName "BASE") (TypeName "X") Nothing) IntegerType,
         DerivedHeader (DeclaredAttribute (TypeName "VIRTUAL")) (RealType Nothing)]
  derivedSchema <- either (fail . show) pure (bindSchema
    [entityWith "BASE" [] [field "X"],
     (derivedOwner, EntityType (derivedBody {entityDerivedHeaders = headers}))])
  derivedLeaf <- lookupRequired derivedSchema derivedOwner
  derivedSlots <- either (fail . show) (pure . toList) (entityParameterSlots derivedLeaf)
  unless (map slotMode derivedSlots == [Computed] && map slotOriginalName derivedSlots == [TypeName "X"])
    (fail "derived redeclaration moved a parameter or added a virtual field")
  derivedExternal <- either fail pure (externalComponents derivedLeaf)
  case derivedExternal of
    [ExternalComponent base [(0, effective)], ExternalComponent leafOwner []] ->
      unless (declarationName base == TypeName "BASE" && declarationName leafOwner == derivedOwner &&
              slotMode effective == Computed && declarationName (slotDeclaration effective) == derivedOwner)
        (fail "external ancestor field lost descendant-derived marker")
    _ -> fail "external derived mapping added or lost fields"
  derivedViews <- either fail pure (immediateParentViews derivedLeaf)
  case derivedViews of
    [ParentView _ [FieldView parentField childField]] ->
      unless (slotMode parentField == Supplied && slotMode childField == Computed)
        (fail "parent view hid the need to compute a formerly stored field")
    _ -> fail "derived parent view added an unrelated virtual field"
  fieldDiamond <- either (fail . show) pure (bindSchema
    [entityWith "ROOT" [] [field "X"], entityWith "LEFT" ["ROOT"] [field "L"],
     entityWith "RIGHT" ["ROOT"] [field "R"], entityWith "TIP" ["RIGHT", "LEFT"] [field "T"]])
  fieldTip <- lookupRequired fieldDiamond (TypeName "TIP")
  siblingFields <- either fail pure (composeLayout fieldDiamond (TypeName "RIGHT" :| [TypeName "LEFT", TypeName "ROOT", TypeName "RIGHT"]))
  unless (map declarationName (compositeLeaves siblingFields) == map TypeName ["LEFT","RIGHT"] &&
          [slotOriginalName slot | ExternalComponent _ fields <- compositeRecords siblingFields, (_,slot) <- fields] ==
            map TypeName ["L","R","X"])
    (fail "composite diamond duplicated an ancestor or retained redundant leaves")
  let redeclared target valueType = Attribute (RedeclaredAttribute (TypeName target) (TypeName "X") Nothing) Required valueType
  conflictingSchema <- either (fail . show) pure (bindSchema
    [entityWith "BASE" [] [field "X"],
     entityWith "LEFT" ["BASE"] [redeclared "BASE" IntegerType],
     entityWith "RIGHT" ["BASE"] [redeclared "BASE" (RealType Nothing)]])
  forM_ [TypeName "LEFT" :| [TypeName "RIGHT"], TypeName "RIGHT" :| [TypeName "LEFT"]] $ \leaves ->
    case composeLayout conflictingSchema leaves of
      Left _ -> pure ()
      Right _ -> fail "composite silently chose an incomparable redeclaration"
  diamondViews <- either fail pure (immediateParentViews fieldTip)
  let viewIdentity (ParentView parent fields) =
        (declarationName parent, [(declarationName (slotOrigin effective), slotOriginalName effective)
          | FieldView _ effective <- fields])
  unless (map viewIdentity diamondViews ==
      [(TypeName "RIGHT", [(TypeName "ROOT", TypeName "X"), (TypeName "RIGHT", TypeName "R")]),
       (TypeName "LEFT", [(TypeName "ROOT", TypeName "X"), (TypeName "LEFT", TypeName "L")])])
    (fail "overlapping parent views lost shared identity, parent order, or field restriction")
  pointLineage <- either (fail . show) pure (entityLineage pointDeclaration)
  unless (map declarationName (toList pointLineage) == map TypeName
    ["REPRESENTATION_ITEM", "GEOMETRIC_REPRESENTATION_ITEM", "POINT", "CARTESIAN_POINT"])
    (fail "Cartesian point inherited layout order differs")
  let definition name parents = (TypeName name, EntityType
        (EntityLayout (TypeName name) Concrete Nothing
          (smallArrayFromList (map TypeName parents)) (smallArrayFromList []) (smallArrayFromList [])))
  diamond <- either (fail . show) pure (bindSchema
    [definition "ROOT" [], definition "LEFT" ["ROOT"],
     definition "RIGHT" ["ROOT"], definition "LEAF" ["RIGHT", "LEFT"]])
  leaf <- lookupRequired diamond (TypeName "LEAF")
  lineage <- either (fail . show) pure (entityLineage leaf)
  unless (map declarationName (toList lineage) == map TypeName ["ROOT","RIGHT","LEFT","LEAF"])
    (fail "diamond duplicated ancestor or reordered SUBTYPE OF")
  inheritanceCycle <- either (fail . show) pure (bindSchema
    [definition "A" ["B"], definition "B" ["A"]])
  cycleStart <- lookupRequired inheritanceCycle (TypeName "A")
  case entityLineage cycleStart of
    Left (InheritanceCycle names) | names == map TypeName ["A","B","A"] -> pure ()
    result -> fail ("inheritance cycle not diagnosed: " ++ show result)
  case toList (entityExplicitAttributes point) of
    [Attribute (DeclaredAttribute (TypeName "COORDINATES")) Required
      (ListType _ Repeated (NamedType measure))] -> do
        unless (declarationName measure == TypeName "LENGTH_MEASURE")
          (fail "coordinate measure bound to wrong declaration")
        case declarationBody measure of
          DefinedType (RealType Nothing) -> pure ()
          result -> fail ("coordinate measure is not REAL: " ++ show result)
    result -> fail ("point coordinate domain structure differs: " ++ show result)
  placement <- entity schema (TypeName "axis2_placement_3d")
  unless (map declarationName (toList (entitySupertypes placement)) == [TypeName "PLACEMENT"])
    (fail "3D placement parent not resolved")
  unless (all optionalDirection (toList (entityExplicitAttributes placement))
    && length (toList (entityExplicitAttributes placement)) == 2)
    (fail "3D placement directions not resolved")
  representation <- entity schema (TypeName "representation")
  case toList (entityExplicitAttributes representation) of
    [_, Attribute _ Required (SetType _ (NamedType item)), Attribute _ Required (NamedType context)] ->
      unless (declarationName item == TypeName "REPRESENTATION_ITEM"
        && declarationName context == TypeName "REPRESENTATION_CONTEXT")
        (fail "representation item/context bindings differ")
    result -> fail ("representation fields differ: " ++ show result)
  occurrence <- entity schema (TypeName "next_assembly_usage_occurrence")
  unless (map declarationName (toList (entitySupertypes occurrence)) == [TypeName "ASSEMBLY_COMPONENT_USAGE"])
    (fail "assembly occurrence parent not bound")
  small <- either (fail . show) pure (bindSchema
    [(TypeName "alias", DefinedType (NamedType (TypeName "Measure")))
    ,(TypeName "measure", DefinedType (RealType Nothing))
    ,(TypeName "recursive", DefinedType (SelectType (smallArrayFromList [TypeName "recursive"])))])
  alias <- lookupRequired small (TypeName "ALIAS")
  terminal <- either (fail . show) pure (resolveAlias alias)
  unless (declarationName terminal == TypeName "MEASURE") (fail "alias did not resolve")
  recursive <- lookupRequired small (TypeName "RECURSIVE")
  terminalSelect <- either (fail . show) pure (resolveAlias recursive)
  unless (declarationName terminalSelect == TypeName "RECURSIVE") (fail "SELECT was unfolded as alias")
  cyclic <- either (fail . show) pure (bindSchema
    [(TypeName "A", DefinedType (NamedType (TypeName "B")))
    ,(TypeName "B", DefinedType (NamedType (TypeName "A")))])
  start <- lookupRequired cyclic (TypeName "A")
  case resolveAlias start of
    Left (AliasCycle [TypeName "A",TypeName "B",TypeName "A"]) -> pure ()
    result -> fail ("alias cycle not diagnosed: " ++ show result)
  rejected (DuplicateDeclaration (TypeName "A"))
    [(TypeName "a",DefinedType IntegerType),(TypeName "A",DefinedType IntegerType)]
  rejected (UnknownDeclaration (TypeName "A") (TypeName "MISSING"))
    [(TypeName "A",DefinedType (NamedType (TypeName "missing")))]
  let child = EntityLayout (TypeName "CHILD") Concrete Nothing
        (smallArrayFromList [TypeName "NUMBER"]) (smallArrayFromList []) (smallArrayFromList [])
  rejected (ExpectedEntityDeclaration (TypeName "CHILD") (TypeName "NUMBER"))
    [(TypeName "CHILD",EntityType child),(TypeName "NUMBER",DefinedType IntegerType)]
  putStrLn "EXPRESS binding: all 2935 AP242 declarations; coordinates, placements, representations, occurrences, aliases and errors passed"
  where
    optionalDirection (Attribute _ Optional (NamedType target)) = declarationName target == TypeName "DIRECTION"
    optionalDirection _ = False
    collect i reversed = case L.tokenAt tokens i of
      Nothing -> pure (reverse reversed)
      Just (L.Name,_, "TYPE") -> case (L.tokenAt tokens (i+1),L.tokenAt tokens (i+2)) of
        (Just (L.Name,_,name),Just (L.Symbol,_,"=")) -> do
          (body,end) <- either (fail . show) pure (parseTypeAt tokens (i+3))
          collect (end+1) ((TypeName name,DefinedType body):reversed)
        _ -> fail "invalid AP242 type header"
      Just (L.Name,_, "ENTITY") -> do
        (body,end) <- either (fail . show) pure (parseEntityLayoutAt tokens i)
        (headers, afterDerived) <- case L.tokenAt tokens end of
          Just (L.Name,_,"DERIVE") -> collectDerived (end+1) []
          _ -> pure (smallArrayFromList [], end)
        collect afterDerived ((entityTypeName body,EntityType (body {entityDerivedHeaders = headers})):reversed)
      Just _ -> collect (i+1) reversed
    collectDerived i reversed = case L.tokenAt tokens i of
      Just (L.Name,_,marker) | marker `elem` ["INVERSE","UNIQUE","WHERE","END_ENTITY"] ->
        pure (smallArrayFromList (reverse reversed), i)
      Nothing -> fail "unterminated AP242 derived section"
      _ -> do
        (header, expressionStart) <- either (fail . show) pure (parseDerivedHeaderAt tokens i)
        -- Fixture traversal only; no expression validation claim.
        end <- expressionEnd expressionStart
        collectDerived end (header:reversed)
    expressionEnd i = case L.tokenAt tokens i of
      Just (L.Symbol,_,";") -> pure (i+1)
      Just _ -> expressionEnd (i+1)
      Nothing -> fail "unterminated AP242 derived expression"
    rejected expected definitions = case bindSchema definitions of
      Left actual | actual == expected -> pure ()
      Left actual -> fail ("wrong binding diagnostic: " ++ show actual)
      Right _ -> fail ("missing binding diagnostic: " ++ show expected)

lookupRequired :: Schema -> TypeName -> IO Declaration
lookupRequired schema name = maybe (fail ("missing declaration " ++ show name)) pure (lookupDeclaration name schema)

entity :: Schema -> TypeName -> IO (EntityLayout Declaration)
entity schema name = do
  declaration <- lookupRequired schema name
  case declarationBody declaration of
    EntityType layout -> pure layout
    _ -> fail ("expected entity " ++ show name)

checkExtraction :: IO ()
checkExtraction = do
  let lexed source = either (fail . show) pure (L.lexExpress source)
      valid = "SCHEMA sample; TYPE measure = REAL; END_TYPE; ENTITY base; x : measure; END_ENTITY; ENTITY child SUBTYPE OF (base); DERIVE SELF\\base.x : measure := f('semi;colon', [1,2]); END_ENTITY; FUNCTION outer : REAL; FUNCTION inner : REAL; RETURN(1.0); END_FUNCTION; LOCAL x : REAL; END_LOCAL; RETURN(inner); END_FUNCTION; END_SCHEMA;"
  tokens <- lexed valid
  layout <- either (fail . show) pure (extractLayout tokens)
  unless (schemaLayoutName layout == TypeName "SAMPLE") (fail "schema name lost")
  forM_ ["", "lowercase", "M..N", "M.", "M;injected"] $ \moduleName ->
    case generateTypes moduleName layout of
      Left _ -> pure ()
      Right _ -> fail "invalid generated Haskell module name accepted"
  forM_
    [ "SCHEMA s; TYPE a_b = REAL; END_TYPE; TYPE a__b = REAL; END_TYPE; END_SCHEMA;"
    , "SCHEMA s; ENTITY e; a_b : REAL; a__b : REAL; END_ENTITY; END_SCHEMA;"
    ] $ \source -> do
      collisionTokens <- lexed source
      collisionLayout <- either (fail . show) pure (extractLayout collisionTokens)
      _ <- either fail pure (generateTypes "Collision" collisionLayout)
      _ <- either fail pure (generateDecoders "CollisionDecode" "Collision" collisionLayout)
      pure ()
  namingTokens <- lexed "SCHEMA s; TYPE a = ENUMERATION OF (b); END_TYPE; TYPE a_b = REAL; END_TYPE; TYPE a__b = REAL; END_TYPE; ENTITY vector; class : REAL; a_b : REAL; a__b : REAL; END_ENTITY; END_SCHEMA;"
  namingLayout <- either (fail . show) pure (extractLayout namingTokens)
  namingSchema <- either (fail . show) pure (bindSchema (toList (schemaLayoutDeclarations namingLayout)))
  namingDeclarations <- traverse (lookupRequired namingSchema . fst) (toList (schemaLayoutDeclarations namingLayout))
  let forward = Names.allocateNames namingDeclarations
      backward = Names.allocateNames (reverse namingDeclarations)
      typeNames = map (Names.typeName forward . declarationName) namingDeclarations
  unless (typeNames == map (Names.typeName backward . declarationName) namingDeclarations &&
      length typeNames == length (unique typeNames) &&
      Names.prettyName (TypeName "AXIS2_PLACEMENT_3D") == "Axis2Placement3D")
    (fail "name allocation collided, depended on traversal order or lost dimension suffix")
  constructorTokens <- lexed "SCHEMA s; TYPE a = ENUMERATION OF (b); END_TYPE; TYPE a_b = REAL; END_TYPE; END_SCHEMA;"
  constructorLayout <- either (fail . show) pure (extractLayout constructorTokens)
  constructorSchema <- either (fail . show) pure (bindSchema (toList (schemaLayoutDeclarations constructorLayout)))
  constructorDeclarations <- traverse (lookupRequired constructorSchema . fst) (toList (schemaLayoutDeclarations constructorLayout))
  let constructorNames = Names.allocateNames constructorDeclarations
  unless (Names.constructorName constructorNames (Names.AlternativeConstructor (TypeName "A") (TypeName "B")) /=
      Names.constructorName constructorNames (Names.ValueConstructor (TypeName "A_B")))
    (fail "enum constructor collided with a defined-type constructor")
  schema <- either (fail . show) pure (bindSchema (toList (schemaLayoutDeclarations layout)))
  child <- lookupRequired schema (TypeName "CHILD")
  slots <- either (fail . show) (pure . toList) (entityParameterSlots child)
  unless (map slotMode slots == [Computed]) (fail "extraction lost derived redeclaration")
  forM_
    [ "SCHEMA s; LOCAL x : REAL; END_LOCAL; END_FUNCTION; END_SCHEMA;"
    , "SCHEMA s; USE FROM other; END_SCHEMA;"
    , "SCHEMA s; REFERENCE FROM other; END_SCHEMA;"
    , "SCHEMA s; ENTITY e; END_SCHEMA;"
    , "SCHEMA s; ENTITY e; DERIVE x : REAL := ; END_ENTITY; END_SCHEMA;"
    , "SCHEMA s; ENTITY e; DERIVE x : REAL := f([1)); END_ENTITY; END_SCHEMA;"
    , "SCHEMA s; FUNCTION outer : REAL; FUNCTION inner : REAL; END_FUNCTION; END_SCHEMA;"
    , "SCHEMA s; FUNCTION outer : REAL; END_PROCEDURE; END_SCHEMA;"
    , "SCHEMA s; END_SCHEMA; trailing"
    , "SCHEMA s;"
    ] $ \source -> do
      malformed <- lexed source
      case extractLayout malformed of
        Left _ -> pure ()
        Right _ -> fail ("invalid schema framing accepted: " ++ show source)
  putStrLn "EXPRESS extraction: nested declarations, derived headers and malformed framing passed"
  where
    unique [] = []
    unique (value:rest) = value : unique (filter (/= value) rest)
