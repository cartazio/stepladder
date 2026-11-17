-- Author: Carter Schonwald
-- Source identities and target-language spellings are separate. Allocate a
-- complete namespace before rendering any occurrence of one of its names.
module Stepladder.Express.Names
  ( Names, Constructor(..), allocateNames, typeName, constructorName
  , fieldNames, prettyName, lowerFirst, escapeName
  , Binding, BindingNames, allocateBindings, bindingName
  , BindingSupply, newBindingSupply, freshBinding, supplyNames
  ) where

import qualified Data.ByteString.Char8 as B
import Data.Char (isDigit, toLower, toUpper)
import Data.Foldable (toList)
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Stepladder.Express.Entity
import Stepladder.Express.Schema
import Stepladder.Express.Type

data Constructor = ValueConstructor !TypeName
                 | AlternativeConstructor !TypeName !TypeName
                 | ReferenceConstructor !TypeName
  deriving (Eq, Ord, Show)

data Names = Names !(Map.Map TypeName String) !(Map.Map Constructor String)

allocateNames :: [Declaration] -> Names
allocateNames declarations = Names types constructors
  where
    types = allocate [(declarationName declaration, prettyName (declarationName declaration))
                     | declaration <- declarations] (("Type_" ++) . escapeName)
    named name = types Map.! name
    constructors = allocate (concatMap choices declarations) escapedConstructor
    choices declaration = let owner = declarationName declaration in case declarationBody declaration of
      DefinedType (EnumerationType values) ->
        [(AlternativeConstructor owner value, named owner ++ prettyName value) | value <- toList values]
      DefinedType (SelectType alternatives) ->
        (ReferenceConstructor owner, named owner ++ "Reference") :
        [(AlternativeConstructor owner (declarationName value), named owner ++ named (declarationName value))
        | value <- toList alternatives]
      _ -> [(ValueConstructor owner, named owner)]
    escapedConstructor key = "Constructor_" ++ case key of
      ValueConstructor owner -> "Value__" ++ escapeName owner
      AlternativeConstructor owner alternative -> "Alternative__" ++ escapeName owner ++ "__" ++ escapeName alternative
      ReferenceConstructor owner -> "Reference__" ++ escapeName owner

typeName :: Names -> TypeName -> String
typeName (Names types _) name = types Map.! name

constructorName :: Names -> Constructor -> String
constructorName (Names _ constructors) key = constructors Map.! key

-- | Identity uses the original defining slot, even after a qualified rename.
-- Common field names remain short. Only an actual collision within this record
-- requires qualification; other records have independent field namespaces.
fieldNames :: Names -> [AttributeSlot] -> Map.Map (TypeName, TypeName) String
fieldNames names slots = allocate
  [(identity slot, preferred slot) | slot <- slots] fallback
  where
    identity slot = (declarationName (slotOrigin slot), slotOriginalName slot)
    label slot = case attributeName (slotAttribute slot) of
      DeclaredAttribute name -> name
      RedeclaredAttribute _ name renamed -> maybe name id renamed
    counts = Map.fromListWith (+) [(label slot, 1 :: Int) | slot <- slots]
    preferred slot = reserved $ lowerFirst $
      (if counts Map.! label slot > 1 then typeName names (declarationName (slotOrigin slot)) else "")
      ++ prettyName (label slot)
    fallback (owner, field) = "field_" ++ escapeName owner ++ "__" ++ escapeName field
    reserved name
      | name `elem` words "case class data default deriving do else family forall foreign hiding if import in infix infixl infixr instance let mdo module newtype of pattern qualified role then type where" = name ++ "_"
      | otherwise = name

-- Every member of a colliding group gets an identity-derived spelling. No
-- traversal-order suffixes, counters, hashes or accidental first-winner names.
allocate :: Ord key => [(key, String)] -> (key -> String) -> Map.Map key String
allocate candidates fallback = Map.fromList
  [(key, if counts Map.! preferred == 1 then preferred else fallback key)
  | (key, preferred) <- candidates]
  where counts = Map.fromListWith (+) [(preferred, 1 :: Int) | (_,preferred) <- candidates]

-- Source names are ASCII case-insensitive. Lowercase 'u' cannot occur in the
-- canonical input, so _u escapes underscore without ambiguous separators.
escapeName :: TypeName -> String
escapeName (TypeName name) = concatMap escape (B.unpack name)
  where
    escape '_' = "_u"
    escape c = [toUpper c]

prettyName :: TypeName -> String
prettyName (TypeName name) = concatMap word (B.split '_' name)
  where
    word bytes = case B.unpack bytes of
      [] -> []
      text@(first:rest) | isDigit first -> map toUpper text
                       | otherwise -> toUpper first : tailWord rest
    -- Dimensional and version suffixes retain their boundary: 3D, A3M, etc.
    tailWord [] = []
    tailWord text@(first:rest)
      | isDigit first = map toUpper text
      | otherwise = toLower first : tailWord rest

lowerFirst :: String -> String
lowerFirst [] = []
lowerFirst (first:rest) = toLower first:rest

-- Backend binding identities are not spellings or semantic entity IDs. Reserve
-- the surrounding namespace before choosing spellings; no text alpha-renaming.
newtype Binding = Binding Int deriving (Eq, Ord, Show)
newtype BindingNames = BindingNames (Map.Map Binding String)

-- Local allocation state; each lexical scope starts with its reserved names.
data BindingSupply = BindingSupply !Int !(Set.Set String) !BindingNames

newBindingSupply :: [String] -> BindingSupply
newBindingSupply reserved = BindingSupply 0 (Set.fromList (keywords ++ reserved)) (BindingNames Map.empty)
  where keywords = words "case class data default deriving do else family forall foreign hiding if import in infix infixl infixr instance let mdo module newtype of pattern qualified role then type where"

freshBinding :: String -> BindingSupply -> (Binding,BindingSupply)
freshBinding preferred (BindingSupply next used (BindingNames names)) =
  let choose suffix = let candidate = preferred ++ suffix in
        if Set.member candidate used then choose (suffix ++ "_") else candidate
      spelling = choose ""
      binder = Binding next
  in (binder,BindingSupply (next + 1) (Set.insert spelling used)
       (BindingNames (Map.insert binder spelling names)))

supplyNames :: BindingSupply -> BindingNames
supplyNames (BindingSupply _ _ names) = names

allocateBindings :: Ord key => [String] -> [(key,String)] -> (Map.Map key Binding,BindingNames)
allocateBindings reserved candidates =
  let step (keys,supply) (key,preferred) =
        let (binder,next) = freshBinding preferred supply
        in (Map.insert key binder keys,next)
      (keys,supply) = foldl' step (Map.empty,newBindingSupply reserved) candidates
  in (keys,supplyNames supply)

bindingName :: BindingNames -> Binding -> String
bindingName (BindingNames names) binder = names Map.! binder
