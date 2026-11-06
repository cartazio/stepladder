{-# LANGUAGE CPP #-}
{-# LANGUAGE OverloadedStrings #-}
#include "MachDeps.h"
#if WORD_SIZE_IN_BITS != 64
#error stepladder requires a 64-bit host
#endif
-- | A shared representation of an exchange document. Identity is carried by
-- entity bindings; equality of immutable payloads only affects storage.
-- Constructors and table indices are private. All indices originate in the
-- interning builder and refer to their owning Core.
module Stepladder.Internal.Core
  ( Core, CoreBuilder, CoreStats (..), CapacityError (..)
  , beginCore, appendEntities, beginSection, freezeCore
  , share, expand, coreStats, payloadClasses
  , Build, Builder, emptyBuild, assembleCore
  , internValue, internName, internAggregate, internTyped, internRecordIds, internEntityIds
  , encodeCore
  , CoreRecord, CoreValue, CoreValues, RecordForm(..), ValueView(..)
  , foldCoreRecords, foldCoreRecordsM, coreRecordName, coreRecordForm, coreRecordValues
  , coreRecordHasName
  , coreValuesLength, coreValueAt, viewCoreValue
  ) where

import Control.Monad.Trans.State.Strict (StateT, get, put, runStateT)
import Control.Monad.Trans.Class (lift)
import Control.DeepSeq (NFData (..))
import Control.Monad.ST (runST)
import Data.Foldable (toList)
import Data.Functor.Identity (Identity(..))
import Data.Int (Int64)
import Data.Word (Word8, Word64)
import Data.Bits ((.|.), shiftL, shiftR, complement)
import qualified Data.ByteString.Builder as Encoding
import qualified Data.ByteString.Builder.Internal as EncodingInternal
import qualified Data.Text as TextValue
import Data.Char (ord, toUpper)
import Numeric (showHex)
import qualified Data.Text.Encoding as Text
import qualified Data.Text.Internal as TextInternal
import qualified Data.Text.Array as TextArray
import qualified Data.IntMap.Strict as IntMap
import Data.List.NonEmpty (NonEmpty)
import qualified Data.List.NonEmpty as NonEmpty
import Control.Monad (foldM, forM_)
import Data.Primitive.PrimArray
import Data.Primitive.SmallArray
import Data.Primitive.ByteArray
import Data.Text (Text)
import qualified Stepladder.Types as Surface
import Stepladder.Internal.Pool (Pool, CapacityError (..), emptyPool, intern, poolEntries)

-- Name tag 0..8 is an inline UTF-8 byte count; 9 is a table index.
data Symbol = Symbol !Word8 !Int64 deriving (Eq, Ord)
-- Tags live outside the payload: inline integers retain all 64 bits.
-- 0 = shared, 1 = integer, 2 = reference, 3 = enumeration,
-- 4 = omitted, 5 = derived, 6 = empty aggregate.
-- Short text tags carry byte length: 16..24 real, 32..40 string,
-- 48..56 binary, 64..72 enumeration.
data ValueId = ValueId !Word8 !Int64 deriving (Eq, Ord)
-- n aligned Int64 payloads followed by n Word8 tags, in one allocation.
-- The byte length is exactly 9*n, so no separate length field is needed.
newtype ValueIds = ValueIds ByteArray
newtype RecordId = RecordId Int64 deriving (Eq, Ord)

-- Builder keys compare children by canonical handle, never by expanded trees.
data ValueKey
  = IntegerKey !Integer | RealKey !Text | StringKey !Text
  | BinaryKey !Text | ReferenceKey !Surface.EntityId
  | AggregateKey [ValueId] | TypedKey !Symbol !ValueId
  deriving (Eq, Ord)

data RecordKey = RecordKey !Symbol [ValueId] deriving (Eq, Ord)

-- Frozen child lists contain flat payloads and tags. Names are unpacked.
data SharedValue
  = SharedInteger !Integer | SharedReal !Text | SharedString !Text
  | SharedBinary !Text
  | SharedReference !Surface.EntityId
  | SharedAggregate !ValueIds
  | SharedTyped {-# UNPACK #-} !Symbol !ValueId

data SharedRecord = SharedRecord {-# UNPACK #-} !Symbol !ValueIds
-- Negative payload slots encode a direct record handle by bitwise complement.
-- Nonnegative slots index complex component lists. Pool handles are always
-- nonnegative, so the two cases are disjoint without narrowing their domain.
data Binding = Binding !Surface.EntityId {-# UNPACK #-} !Int64
data Section = Section !(Maybe ValueIds) !(SmallArray Binding)
data Core = Core
  !(SmallArray Text) !(SmallArray SharedValue) !(SmallArray SharedRecord)
  !(SmallArray (NonEmpty RecordId)) !(PrimArray Int64) !(NonEmpty Section)

-- | Simple records include inherited explicit attributes. Complex components
-- contain the attributes supplied for that component. These are different
-- parameter layouts even when their entity type names agree.
data RecordForm = SimpleRecord | ComplexComponent deriving (Eq, Show)

-- | Read-only views keep their owning document alive. No public table index can
-- be combined with another Core. Holding a view therefore retains its Core.
data CoreRecord = CoreRecord !Core !RecordForm !SharedRecord
data CoreValue = CoreValue !Core !ValueId
data CoreValues = CoreValues !Core !ValueIds

-- | One layer of a value. Aggregate children and typed arguments remain views;
-- inspecting a value never recursively expands its descendants. REAL spelling
-- is preserved here; schema-directed numeric decoding is a separate operation.
data ValueView
  = IntegerView !Integer | RealView !Text | StringView !Text
  | EnumerationView !Text | BinaryView !Text | ReferenceView !Surface.EntityId
  | AggregateView !CoreValues | TypedView !Text !CoreValue
  | OmittedView | DerivedView

-- | Strict left fold over data records in exchange order (headers excluded).
-- Each binding is visited independently, including equal shared payloads.
-- Complex entities invoke the callback once for each component in source order.
foldCoreRecords :: (a -> Surface.EntityId -> CoreRecord -> a) -> a -> Core -> a
foldCoreRecords visit initial core =
  runIdentity (foldCoreRecordsM (\acc identifier record -> Identity (visit acc identifier record)) initial core)
{-# INLINE foldCoreRecords #-}

-- | Monadic strict fold in the same order as 'foldCoreRecords'. Executes each
-- callback before proceeding, suitable for filling mutable packed arrays.
foldCoreRecordsM :: Monad m => (a -> Surface.EntityId -> CoreRecord -> m a) -> a -> Core -> m a
foldCoreRecordsM visit initial core@(Core _ _ records payloads _ sections) =
  foldM section initial sections
  where
    record form entityId acc (RecordId identifier) =
      do next <- visit acc entityId (CoreRecord core form (indexSmallArray records (fromIntegral identifier)))
         next `seq` pure next
    section acc (Section _ bindings) = loop 0 acc
      where
        loop i result
          | i == sizeofSmallArray bindings = pure result
          | otherwise = case indexSmallArray bindings i of
              Binding entityId payload -> do
                next <- if payload < 0
                  then record SimpleRecord entityId result (RecordId (complement payload))
                  else foldM (record ComplexComponent entityId) result
                    (indexSmallArray payloads (fromIntegral payload))
                loop (i+1) next
{-# INLINE foldCoreRecordsM #-}

coreRecordName :: CoreRecord -> Text
coreRecordName (CoreRecord core _ (SharedRecord name _)) = coreName core name

-- | Exact stored-name equality without allocating Text for inline symbols.
-- Partially applying the predicate prepares the short query's packed bytes.
-- This deliberately performs no schema-level case folding.
coreRecordHasName :: Text -> CoreRecord -> Bool
coreRecordHasName expected = case packShortText expected of
  Just (tag, payload) ->
    \(CoreRecord _ _ (SharedRecord actual _)) -> actual == Symbol tag payload
  Nothing ->
    \(CoreRecord (Core names _ _ _ _ _) _ (SharedRecord (Symbol tag payload) _)) ->
      tag == 9 && indexSmallArray names (fromIntegral payload) == expected
{-# INLINE coreRecordHasName #-}

coreRecordForm :: CoreRecord -> RecordForm
coreRecordForm (CoreRecord _ form _) = form

coreRecordValues :: CoreRecord -> CoreValues
coreRecordValues (CoreRecord core _ (SharedRecord _ fields)) = CoreValues core fields

coreValuesLength :: CoreValues -> Int
coreValuesLength (CoreValues _ (ValueIds packed)) = sizeofByteArray packed `quot` 9
{-# INLINE coreValuesLength #-}

-- | Zero-based access. Both negative and past-end indices return Nothing.
coreValueAt :: CoreValues -> Int -> Maybe CoreValue
coreValueAt fields@(CoreValues core (ValueIds packed)) i
  | i < 0 || i >= count = Nothing
  | otherwise = Just (CoreValue core
      (ValueId (indexByteArray packed (8*count+i)) (indexByteArray packed i)))
  where count = coreValuesLength fields
{-# INLINE coreValueAt #-}

coreName :: Core -> Symbol -> Text
coreName (Core names _ _ _ _ _) (Symbol tag payload)
  | tag == 9 = indexSmallArray names (fromIntegral payload)
  | otherwise = unpackShortText tag payload

viewCoreValue :: CoreValue -> ValueView
viewCoreValue (CoreValue core@(Core _ values _ _ _ _) (ValueId tag payload)) = case tag of
  1 -> IntegerView (toInteger payload)
  2 -> ReferenceView (Surface.EntityId (toInteger payload))
  3 -> EnumerationView (coreName core (Symbol 9 payload))
  4 -> OmittedView
  5 -> DerivedView
  6 -> AggregateView (CoreValues core emptyValueIds)
  _ | tag >= 64 -> EnumerationView (unpackShortText (tag-64) payload)
    | tag >= 48 -> BinaryView (unpackShortText (tag-48) payload)
    | tag >= 32 -> StringView (unpackShortText (tag-32) payload)
    | tag >= 16 -> RealView (unpackShortText (tag-16) payload)
    | otherwise -> case indexSmallArray values (fromIntegral payload) of
        SharedInteger number -> IntegerView number
        SharedReal spelling -> RealView spelling
        SharedString text -> StringView text
        SharedBinary bits -> BinaryView bits
        SharedReference entityId -> ReferenceView entityId
        SharedAggregate children -> AggregateView (CoreValues core children)
        SharedTyped name child -> TypedView (coreName core name) (CoreValue core child)
{-# INLINE viewCoreValue #-}

emptyValueIds :: ValueIds
emptyValueIds = ValueIds (runST (newByteArray 0 >>= unsafeFreezeByteArray))

-- Force each canonical table entry once, without expanding shared payloads.
instance NFData Core where
  rnf (Core names values records payloads headers sections) =
    forceEach rnf names `seq`
    forceEach (\value -> value `seq` ()) values `seq`
    forceEach (\record -> record `seq` ()) records `seq`
    forceEach (forceEach (\(RecordId identifier) -> identifier `seq` ())) payloads `seq`
    headers `seq` forceEach forceSection sections
    where
      forceSection (Section parameters bindings) =
        maybe () (\array -> array `seq` ()) parameters `seq`
        forceEach (\binding -> binding `seq` ()) bindings

forceEach :: Foldable collection => (element -> ()) -> collection element -> ()
forceEach forceElement = foldr (\element remaining -> forceElement element `seq` remaining) ()

data CoreStats = CoreStats
  { distinctNames :: !Int, distinctValues :: !Int, distinctRecords :: !Int
  , storedComplexPayloads :: !Int, entityBindings :: !Int
  } deriving (Eq, Show)

data Build = Build !(Pool Text) !(Pool ValueKey) !(Pool RecordKey) !(Pool (NonEmpty RecordId))
type Builder = StateT Build (Either CapacityError)

emptyBuild :: Build
emptyBuild = Build emptyPool emptyPool emptyPool emptyPool

-- A builder denotes one exchange document. Persistent maps and reversed
-- binding lists let successive batches reuse prior work without mutation.
data CoreBuilder = CoreBuilder !Build !(PrimArray Int64) [Section]
  !(Maybe ValueIds) [Binding]

beginCore :: [Surface.Record] -> Maybe [Surface.Value] -> Either CapacityError CoreBuilder
beginCore headers parameters = do
  ((headerIds, parameterIds), tables) <- runStateT
    ((,) <$> traverse internRecord headers <*> traverse (fmap valueIds . traverse internValue) parameters)
    emptyBuild
  pure (CoreBuilder tables (primArrayFromList [identifier | RecordId identifier <- headerIds]) [] parameterIds [])

appendEntities :: Foldable batch => batch Surface.Entity -> CoreBuilder -> Either CapacityError CoreBuilder
appendEntities batch (CoreBuilder tables headers sections parameters reversedBindings) = do
  (updatedBindings, updatedTables) <- runStateT
    (foldM (\bindings entity -> (:bindings) <$> internEntity entity) reversedBindings batch) tables
  pure (CoreBuilder updatedTables headers sections parameters updatedBindings)
{-# INLINE appendEntities #-}

beginSection :: Maybe [Surface.Value] -> CoreBuilder -> Either CapacityError CoreBuilder
beginSection parameters (CoreBuilder tables headers reversedSections previousParameters reversedBindings) = do
  (parameterIds, updatedTables) <- runStateT (traverse (fmap valueIds . traverse internValue) parameters) tables
  let previous = Section previousParameters (smallArrayFromList (reverse reversedBindings))
  pure (CoreBuilder updatedTables headers (previous:reversedSections) parameterIds [])

freezeCore :: CoreBuilder -> Core
freezeCore (CoreBuilder tables headers reversedSections parameters reversedBindings) =
  freezeTables tables headers sections
  where
    current = Section parameters (smallArrayFromList (reverse reversedBindings))
    sections = NonEmpty.reverse (current NonEmpty.:| reversedSections)

-- Parsed sections are already in exchange order. Child handles belong to the
-- supplied tables, which remain private to this construction run.
assembleCore :: Build -> [RecordId] -> NonEmpty (Maybe [ValueId], [Binding]) -> Core
assembleCore tables headers sections =
  freezeTables tables (primArrayFromList [identifier | RecordId identifier <- headers])
    (fmap (\(parameters, bindings) ->
      Section (fmap valueIds parameters) (smallArrayFromList bindings)) sections)

freezeTables :: Build -> PrimArray Int64 -> NonEmpty Section -> Core
freezeTables (Build names values records payloads) headers sections =
  Core (smallArrayFromList (poolEntries names))
       (smallArrayFromList (map freezeValue (poolEntries values)))
       (smallArrayFromList (map freezeRecord (poolEntries records)))
       (smallArrayFromList (poolEntries payloads)) headers sections
  where
    freezeRecord (RecordKey name recordParameters) = SharedRecord name (valueIds recordParameters)
    freezeValue key = case key of
      IntegerKey number -> SharedInteger number
      RealKey spelling -> SharedReal spelling
      StringKey text -> SharedString text
      BinaryKey bits -> SharedBinary bits
      ReferenceKey entityId -> SharedReference entityId
      AggregateKey children -> SharedAggregate (valueIds children)
      TypedKey name parameterId -> SharedTyped name parameterId

internName :: Text -> Builder Symbol
internName name = case packShortText name of
  Just (lengthTag, payload) -> pure (Symbol lengthTag payload)
  Nothing -> do
    Build names values records payloads <- get
    (identifier, updated) <- lift (intern name names)
    put (Build updated values records payloads)
    pure (Symbol 9 identifier)

packShortText :: Text -> Maybe (Word8, Int64)
packShortText (TextInternal.Text bytes offset byteCount)
  | byteCount <= 8 = Just (fromIntegral byteCount, fromIntegral (pack 0))
  | otherwise = Nothing
  where
    -- text-2.1 stores UTF-8 already. Read only this slice's bytes, without
    -- allocating an encoded ByteString merely to test or pack its length.
    -- Valid Text guarantees offset + index is in bounds for index < byteCount.
    pack :: Int -> Word64
    pack index
      | index == byteCount = 0
      | otherwise = fromIntegral (TextArray.unsafeIndex bytes (offset + index))
                 .|. shiftL (pack (index + 1)) 8

unpackShortText :: Word8 -> Int64 -> Text
unpackShortText 0 _ = TextValue.empty
unpackShortText byteCount payload = TextInternal.Text bytes 0 count
  where
    count = fromIntegral byteCount
    -- Private inline payloads originate in packShortText: the prefix is
    -- already valid UTF-8. Rebuild that exact prefix without an intermediate
    -- list, pinned ByteString, or another UTF-8 validation/copy pass.
    bytes = TextArray.run $ do
      target <- TextArray.new count
      let fill offset
            | offset == count = pure target
            | otherwise = do
                TextArray.unsafeWrite target offset
                  (fromIntegral (shiftR (fromIntegral payload :: Word64) (8 * offset)))
                fill (offset + 1)
      fill 0

internTextValue :: Word8 -> (Text -> ValueKey) -> Text -> Builder ValueId
internTextValue baseTag makeKey text = case packShortText text of
  Just (lengthTag, payload) -> pure (ValueId (baseTag + lengthTag) payload)
  Nothing -> internLargeValue (makeKey text)

internValue :: Surface.Value -> Builder ValueId
internValue value = case value of
  Surface.IntegerValue number | fitsInt64 number -> pure (ValueId 1 (fromInteger number))
  Surface.Reference (Surface.EntityId number) | fitsInt64 number -> pure (ValueId 2 (fromInteger number))
  Surface.Enumeration name -> do
    Symbol nameTag payload <- internName name
    pure (ValueId (if nameTag == 9 then 3 else 64 + nameTag) payload)
  Surface.Omitted -> pure (ValueId 4 0)
  Surface.Derived -> pure (ValueId 5 0)
  Surface.Aggregate [] -> internAggregate []
  Surface.IntegerValue number -> internLargeValue (IntegerKey number)
  Surface.Reference entityId -> internLargeValue (ReferenceKey entityId)
  Surface.RealValue spelling -> internTextValue 16 RealKey spelling
  Surface.StringValue text -> internTextValue 32 StringKey text
  Surface.BinaryValue bits -> internTextValue 48 BinaryKey bits
  Surface.Aggregate children -> traverse internValue children >>= internAggregate
  Surface.Typed name parameter -> do
    symbol <- internName name
    parameterId <- internValue parameter
    internTyped symbol parameterId

-- These operations consume canonical child handles. The AST adapter above
-- supplies them recursively; a parser can supply them as children finish.
internAggregate :: [ValueId] -> Builder ValueId
internAggregate [] = pure (ValueId 6 0)
internAggregate children = internLargeValue (AggregateKey children)
{-# INLINE internAggregate #-}

internTyped :: Symbol -> ValueId -> Builder ValueId
internTyped symbol parameter = internLargeValue (TypedKey symbol parameter)
{-# INLINE internTyped #-}

fitsInt64 :: Integer -> Bool
fitsInt64 number = number >= toInteger (minBound :: Int64) && number <= toInteger (maxBound :: Int64)

internLargeValue :: ValueKey -> Builder ValueId
internLargeValue key = do
  Build names values records payloads <- get
  (identifier, updated) <- lift (intern key values)
  put (Build names updated records payloads)
  pure (ValueId 0 identifier)

internRecord :: Surface.Record -> Builder RecordId
internRecord (Surface.Record name parameters) = do
  symbol <- internName name
  identifiers <- traverse internValue parameters
  internRecordIds symbol identifiers

internRecordIds :: Symbol -> [ValueId] -> Builder RecordId
internRecordIds symbol parameters = do
  let key = RecordKey symbol parameters
  Build names values records payloads <- get
  (identifier, updated) <- lift (intern key records)
  put (Build names values updated payloads)
  pure (RecordId identifier)
{-# INLINE internRecordIds #-}

internEntity :: Surface.Entity -> Builder Binding
internEntity (Surface.Entity entityId components) = do
  componentIds <- traverse internRecord components
  internEntityIds entityId componentIds

internEntityIds :: Surface.EntityId -> NonEmpty RecordId -> Builder Binding
internEntityIds entityId componentIds =
  case componentIds of
    RecordId identifier NonEmpty.:| [] -> pure (Binding entityId (complement identifier))
    _ -> do
      Build names values records payloads <- get
      (identifier, updated) <- lift (intern componentIds payloads)
      put (Build names values records updated)
      pure (Binding entityId identifier)
{-# INLINE internEntityIds #-}

valueIds :: [ValueId] -> ValueIds
valueIds values = ValueIds $ runST $ do
  let count = length values
      tagOffset = 8 * count
  packed <- newByteArray (9 * count)
  forM_ (zip [0..] values) $ \(index, ValueId tag payload) -> do
    writeByteArray packed index payload
    writeByteArray packed (tagOffset + index) tag
  unsafeFreezeByteArray packed

valueIdList :: ValueIds -> [ValueId]
valueIdList (ValueIds packed) =
  [ValueId (indexByteArray packed (tagOffset + index)) (indexByteArray packed index)
  | index <- [0 .. count - 1]]
  where
    count = sizeofByteArray packed `quot` 9
    tagOffset = 8 * count

-- | The builder uses structural interning (ordered keys), with exact equality.
-- Replacing its search structure with hashing cannot change the sharing law.
share :: Surface.StepFile -> Either CapacityError Core
share (Surface.StepFile headers sections) = do
  let Surface.DataSection parameters entities = NonEmpty.head sections
  initial <- beginCore headers parameters >>= appendEntities entities
  freezeCore <$> foldM addSection initial (NonEmpty.tail sections)
  where
    addSection builder (Surface.DataSection parameters entities) = beginSection parameters builder >>= appendEntities entities

-- | Expand the storage DAG to the exchange graph, preserving every binding.
expand :: Core -> Surface.StepFile
expand (Core names values records payloads headers sections) =
  Surface.StepFile (map expandRecord (primArrayToList headers)) (fmap expandSection sections)
  where
    nameAt (Symbol tag payload)
      | tag == 9 = indexSmallArray names (fromIntegral payload)
      | otherwise = unpackShortText tag payload
    expandValue (ValueId tag payload) = case tag of
      1 -> Surface.IntegerValue (toInteger payload)
      2 -> Surface.Reference (Surface.EntityId (toInteger payload))
      3 -> Surface.Enumeration (nameAt (Symbol 9 payload))
      4 -> Surface.Omitted
      5 -> Surface.Derived
      6 -> Surface.Aggregate []
      _ | tag >= 64 -> Surface.Enumeration (unpackShortText (tag - 64) payload)
        | tag >= 48 -> Surface.BinaryValue (unpackShortText (tag - 48) payload)
        | tag >= 32 -> Surface.StringValue (unpackShortText (tag - 32) payload)
        | tag >= 16 -> Surface.RealValue (unpackShortText (tag - 16) payload)
        | otherwise -> expandSharedValue payload
    expandSharedValue identifier = case indexSmallArray values (fromIntegral identifier) of
      SharedInteger number -> Surface.IntegerValue number
      SharedReal spelling -> Surface.RealValue spelling
      SharedString text -> Surface.StringValue text
      SharedBinary bits -> Surface.BinaryValue bits
      SharedReference entityId -> Surface.Reference entityId
      SharedAggregate children -> Surface.Aggregate (map expandValue (valueIdList children))
      SharedTyped nameId parameterId -> Surface.Typed (nameAt nameId) (expandValue parameterId)
    expandRecord identifier = case indexSmallArray records (fromIntegral identifier) of
      SharedRecord nameId parameters -> Surface.Record (nameAt nameId) (map expandValue (valueIdList parameters))
    expandBinding (Binding entityId payloadId) = Surface.Entity entityId $
      if payloadId < 0
      then expandRecord (complement payloadId) NonEmpty.:| []
      else fmap (\(RecordId identifier) -> expandRecord identifier) (indexSmallArray payloads (fromIntegral payloadId))
    expandSection (Section parameters bindings) = Surface.DataSection
      (fmap (map expandValue . valueIdList) parameters)
      (map expandBinding (toList bindings))

coreStats :: Core -> CoreStats
coreStats (Core names values records payloads _ sections) = CoreStats
  (sizeofSmallArray names) (sizeofSmallArray values) (sizeofSmallArray records)
  (sizeofSmallArray payloads) (sum [sizeofSmallArray bindings | Section _ bindings <- toList sections])

-- | Encode packed storage directly. Validation is a separate operation:
-- raw names and numeric/binary spellings are emitted as supplied, and strings
-- are escaped. This does not check schemas, references, or representability.
-- Builders are consumed incrementally; no expanded document or token list is
-- constructed, and each explicit entity binding is emitted independently.
encodeCore :: Core -> Encoding.Builder
encodeCore (Core names values records payloads headers sections) =
  Encoding.byteString "ISO-10303-21;\nHEADER;\n"
  <> indexed (sizeofPrimArray headers) (\i -> record (indexPrimArray headers i) <> terminator)
  <> Encoding.byteString "ENDSEC;\n" <> foldMap section sections <> Encoding.byteString "END-ISO-10303-21;\n"
  where
    ascii = Encoding.char8
    terminator = ascii ';' <> ascii '\n'
    -- foldMap element [0 .. count-1], with the loop inside the build step.
    -- Pass the buffer onward instead of allocating a deferred Builder for
    -- each remaining suffix. runBuilderWith preserves refill continuations.
    indexed count element = EncodingInternal.builder $ \done ->
      let go i buffer
            | i == count = done buffer
            | otherwise = EncodingInternal.runBuilderWith (element i) (go (i+1)) buffer
      in go 0
    text = Encoding.byteString . Text.encodeUtf8
    -- Reuse encoded bytes per interned name, not executable builder closures.
    -- This save-local cache scales with the name table, not entity occurrences.
    encodedNames = fmap Text.encodeUtf8 names
    name (Symbol tag payload)
      | tag == 9 = Encoding.byteString (indexSmallArray encodedNames (fromIntegral payload))
      | otherwise = short tag payload
    short count payload = indexed (fromIntegral count) $ \i ->
      Encoding.word8 (fromIntegral (shiftR (fromIntegral payload :: Word64) (8*i)))
    quoted string = ascii '\'' <> TextValue.foldr (\c rest -> escape c <> rest) mempty string <> ascii '\''
    escape '\'' = ascii '\'' <> ascii '\''
    escape '\\' = ascii '\\' <> ascii '\\'
    escape c | ord c >= 32 && ord c <= 126 = Encoding.char8 c
             | otherwise = Encoding.byteString "\\X4\\"
                 <> Encoding.string8 (replicate (8-length digits) '0' ++ digits)
                 <> Encoding.byteString "\\X0\\"
      where digits = map toUpper (showHex (ord c) "")
    reference (Surface.EntityId identifier) = ascii '#' <> Encoding.integerDec identifier
    parameters (ValueIds packed) = ascii '(' <> indexed count element <> ascii ')'
      where
        count = sizeofByteArray packed `quot` 9
        element i = (if i == 0 then mempty else ascii ',') <>
          value (ValueId (indexByteArray packed (8*count+i)) (indexByteArray packed i))
    value (ValueId tag payload) = case tag of
      1 -> Encoding.int64Dec payload
      2 -> ascii '#' <> Encoding.int64Dec payload
      3 -> ascii '.' <> name (Symbol 9 payload) <> ascii '.'
      4 -> ascii '$'
      5 -> ascii '*'
      6 -> ascii '(' <> ascii ')'
      _ | tag >= 64 -> ascii '.' <> short (tag-64) payload <> ascii '.'
        | tag >= 48 -> ascii '"' <> short (tag-48) payload <> ascii '"'
        | tag >= 32 -> quoted (unpackShortText (tag-32) payload)
        | tag >= 16 -> short (tag-16) payload
        | otherwise -> shared (indexSmallArray values (fromIntegral payload))
    shared item = case item of
      SharedInteger number -> Encoding.integerDec number
      SharedReal spelling -> text spelling
      SharedString string -> quoted string
      SharedBinary bits -> ascii '"' <> text bits <> ascii '"'
      SharedReference identifier -> reference identifier
      SharedAggregate children -> parameters children
      SharedTyped label child -> name label <> ascii '(' <> value child <> ascii ')'
    record identifier = case indexSmallArray records (fromIntegral identifier) of
      SharedRecord label children -> name label <> parameters children
    binding (Binding identifier payload) = reference identifier <> ascii '=' <> body <> terminator
      where
        body | payload < 0 = record (complement payload)
             | otherwise = ascii '(' <> components (indexSmallArray payloads (fromIntegral payload)) <> ascii ')'
        components (RecordId first NonEmpty.:| rest) = record first <>
          foldMap (\(RecordId component) -> ascii ' ' <> record component) rest
    section (Section arguments bindings) = Encoding.byteString "DATA" <> maybe mempty parameters arguments
      <> terminator <> indexed (sizeofSmallArray bindings) (binding . indexSmallArray bindings) <> Encoding.byteString "ENDSEC;\n"

-- | Equivalence classes of equal payloads, not merged entity identities.
payloadClasses :: Core -> [[Surface.EntityId]]
payloadClasses (Core _ _ _ _ _ sections) = IntMap.elems $ IntMap.fromListWith (++)
  [(fromIntegral payloadId, [entityId]) | Section _ bindings <- toList sections, Binding entityId payloadId <- toList bindings]
