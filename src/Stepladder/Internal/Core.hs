{-# LANGUAGE CPP #-}
{-# LANGUAGE BangPatterns #-}
{-# LANGUAGE RankNTypes #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE PatternSynonyms #-}
{-# LANGUAGE ViewPatterns #-}
#include "MachDeps.h"
#if WORD_SIZE_IN_BITS != 64
#error stepladder requires a 64-bit host
#endif
-- | Packed occurrence storage for an exchange document. Identity is carried
-- by entity bindings; equal payloads are not implicitly deduplicated.
-- Constructors and table indices are private. All indices originate in the
-- document builder and refer to their owning Core.
module Stepladder.Internal.Core
  ( Core, CoreBuilder, CoreStats (..), CapacityError (..), LoadFailure(..)
  , beginCore, appendEntities, beginSection, freezeCore
  , share, expand, coreStats, payloadClasses
  , Build, Builder, runBuilderWith, emptyBuild, assembleCore
  , MutableBuild, thawBuild, snapshotBuild, runMutableBuilderWith
  , Symbol, ValueId, RecordId, Binding
  , storeValue, storeScalar, coreScalarCases, storeName, storeAggregate, storeTyped, storeRecordIds, storeEntityIds, storeEntityLabel
  , encodeCore
  , CoreRecord, CoreValue, CoreValues, RecordForm(..), ValueView(..)
  , foldCoreRecords, foldCoreRecordsM, coreRecordName, coreRecordForm, coreRecordValues
  , coreRecordHasName
  , coreValuesLength, coreValueAt, viewCoreValue
  ) where

import Control.Monad.STE (STE, handleSTE, throwSTE)
import Stepladder.Internal.CPSState (StateC(..), runStateC)
import qualified Data.Struct as Struct
import Stepladder.Internal.Diagnostic (LoadFailure(..))
import Control.DeepSeq (NFData (..))
import Control.Monad.ST (runST)
import Data.Foldable (toList)
import Data.Functor.Identity (Identity(..))
import Data.Int (Int64)
import Data.Word (Word8, Word64)
import Data.Bits ((.|.), unsafeShiftL, shiftR, complement)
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
import qualified Stepladder.Internal.Scalar as Scalar
import Stepladder.Internal.Table (CapacityError (..))
import qualified Stepladder.Internal.Table as Table
import Stepladder.Internal.Label (Label(..), fromIntegerLabel)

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

-- Frozen child lists contain flat payloads and tags. Names are unpacked.
data StoredValue
  = SharedInteger !Integer | SharedReal !Text | SharedString !Text
  | SharedBinary !Text
  | SharedReference !Surface.EntityId
  | SharedAggregate !ValueIds
  | SharedTyped {-# UNPACK #-} !Symbol !ValueId

data StoredRecord = StoredRecord {-# UNPACK #-} !Symbol !ValueIds
-- Negative payload slots encode a direct record handle by bitwise complement.
-- Nonnegative slots index complex component lists. Table handles are always
-- nonnegative, so the two cases are disjoint without narrowing their domain.
data Binding
  = SmallBinding {-# UNPACK #-} !Int64 {-# UNPACK #-} !Int64
  | LargeBinding !Integer {-# UNPACK #-} !Int64

pattern Binding :: Surface.EntityId -> Int64 -> Binding
pattern Binding identifier payload <- (bindingView -> (identifier, payload))
{-# COMPLETE Binding #-}

bindingView :: Binding -> (Surface.EntityId, Int64)
bindingView (SmallBinding identifier payload) = (Surface.EntityId (toInteger identifier), payload)
bindingView (LargeBinding identifier payload) = (Surface.EntityId identifier, payload)
{-# INLINE bindingView #-}
data Section = Section !(Maybe ValueIds) !(SmallArray Binding)
data Core = Core
  !(SmallArray Text) !(SmallArray StoredValue) !(SmallArray StoredRecord)
  !(SmallArray (NonEmpty RecordId)) !(PrimArray Int64) !(NonEmpty Section)

-- | Simple records include inherited explicit attributes. Complex components
-- contain the attributes supplied for that component. These are different
-- parameter layouts even when their entity type names agree.
data RecordForm = SimpleRecord | ComplexComponent deriving (Eq, Show)

-- | Read-only views keep their owning document alive. No public table index can
-- be combined with another Core. Holding a view therefore retains its Core.
data CoreRecord = CoreRecord !Core !RecordForm !StoredRecord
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
coreRecordName (CoreRecord core _ (StoredRecord name _)) = coreName core name

-- | Exact stored-name equality without allocating Text for inline symbols.
-- Partially applying the predicate prepares the short query's packed bytes.
-- This deliberately performs no schema-level case folding.
coreRecordHasName :: Text -> CoreRecord -> Bool
coreRecordHasName expected = case packShortText expected of
  Just (tag, payload) ->
    \(CoreRecord _ _ (StoredRecord actual _)) -> actual == Symbol tag payload
  Nothing ->
    \(CoreRecord (Core names _ _ _ _ _) _ (StoredRecord (Symbol tag payload) _)) ->
      tag == 9 && indexSmallArray names (fromIntegral payload) == expected
{-# INLINE coreRecordHasName #-}

coreRecordForm :: CoreRecord -> RecordForm
coreRecordForm (CoreRecord _ form _) = form

coreRecordValues :: CoreRecord -> CoreValues
coreRecordValues (CoreRecord core _ (StoredRecord _ fields)) = CoreValues core fields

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

-- Force each stored table entry once, without following entity references.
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
  { storedNames :: !Int, storedValues :: !Int, storedRecords :: !Int
  , storedComplexPayloads :: !Int, entityBindings :: !Int
  } deriving (Eq, Show)

data Build = Build !(Table.Table Text) !(Table.Table StoredValue) !(Table.Table StoredRecord) !(Table.Table (NonEmpty RecordId))
-- A run owns four mutable roots; snapshots retain the persistent tables.
-- Updating one table never reconstructs the aggregate Build during the run.
newtype MutableBuild s = MutableBuild (Struct.Object s)
instance Struct.Struct MutableBuild

namesField :: Struct.Field MutableBuild (Table.Table Text)
namesField = Struct.field 0
{-# INLINE namesField #-}
valuesField :: Struct.Field MutableBuild (Table.Table StoredValue)
valuesField = Struct.field 1
{-# INLINE valuesField #-}
recordsField :: Struct.Field MutableBuild (Table.Table StoredRecord)
recordsField = Struct.field 2
{-# INLINE recordsField #-}
payloadsField :: Struct.Field MutableBuild (Table.Table (NonEmpty RecordId))
payloadsField = Struct.field 3
{-# INLINE payloadsField #-}

thawBuild :: Build -> STE LoadFailure s (MutableBuild s)
thawBuild (Build names values records payloads) = do
  live <- Struct.alloc 4
  Struct.setField namesField live names
  Struct.setField valuesField live values
  Struct.setField recordsField live records
  Struct.setField payloadsField live payloads
  pure live

snapshotBuild :: MutableBuild s -> STE LoadFailure s Build
snapshotBuild live = Build <$> Struct.getField namesField live
  <*> Struct.getField valuesField live <*> Struct.getField recordsField live
  <*> Struct.getField payloadsField live

type Builder s = StateC (MutableBuild s) (STE LoadFailure s)

runMutableBuilderWith :: Builder s a -> MutableBuild s -> (a -> STE LoadFailure s r) -> STE LoadFailure s r
runMutableBuilderWith action live success =
  runStateC action live $ \ !value _ -> success value
{-# INLINE runMutableBuilderWith #-}

runBuilderWith :: Builder s a -> Build -> (a -> Build -> STE LoadFailure s r) -> STE LoadFailure s r
runBuilderWith action initial success = do
  live <- thawBuild initial
  runMutableBuilderWith action live $ \value -> do
    final <- snapshotBuild live
    success value final
{-# INLINE runBuilderWith #-}

runBuilder :: (forall s. Builder s a) -> Build -> Either LoadFailure (a, Build)
runBuilder action initial = handleSTE id (runBuilderWith action initial (\value final -> pure (value, final)))

emptyBuild :: Build
emptyBuild = Build Table.empty Table.empty Table.empty Table.empty

-- A builder denotes one exchange document. Persistent maps and reversed
-- binding lists let successive batches reuse prior work without mutation.
data CoreBuilder = CoreBuilder !Build !(PrimArray Int64) [Section]
  !(Maybe ValueIds) [Binding]

beginCore :: [Surface.Record] -> Maybe [Surface.Value] -> Either LoadFailure CoreBuilder
beginCore headers parameters = do
  ((headerIds, parameterIds), tables) <- runBuilder
    ((,) <$> traverse storeRecord headers <*> traverse (fmap valueIds . traverse storeValue) parameters)
    emptyBuild
  pure (CoreBuilder tables (primArrayFromList [identifier | RecordId identifier <- headerIds]) [] parameterIds [])

appendEntities :: Foldable batch => batch Surface.Entity -> CoreBuilder -> Either LoadFailure CoreBuilder
appendEntities batch (CoreBuilder tables headers sections parameters reversedBindings) = do
  (updatedBindings, updatedTables) <- runBuilder
    (foldM (\bindings entity -> (:bindings) <$> storeEntity entity) reversedBindings batch) tables
  pure (CoreBuilder updatedTables headers sections parameters updatedBindings)
{-# INLINE appendEntities #-}

beginSection :: Maybe [Surface.Value] -> CoreBuilder -> Either LoadFailure CoreBuilder
beginSection parameters (CoreBuilder tables headers reversedSections previousParameters reversedBindings) = do
  (parameterIds, updatedTables) <- runBuilder (traverse (fmap valueIds . traverse storeValue) parameters) tables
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
  Core (Table.freeze names)
       (Table.freeze values) (Table.freeze records)
       (Table.freeze payloads) headers sections

storeName :: Text -> Builder s Symbol
storeName name = StateC $ \live success ->
  -- Dispatch inside the active continuation: returning a builder action from
  -- the packer lets a deferred Symbol retain the decoded text across that boundary.
  packShortTextWith
    (runStateC (Symbol 9 <$> appendTable namesField name) live success)
    (\ !lengthTag !payload -> success (Symbol lengthTag payload) live) name
{-# INLINE storeName #-}

packShortText :: Text -> Maybe (Word8, Int64)
packShortText = packShortTextWith Nothing (\tag payload -> Just (tag, payload))
{-# INLINE packShortText #-}

packShortTextWith :: r -> (Word8 -> Int64 -> r) -> Text -> r
packShortTextWith long short (TextInternal.Text bytes offset byteCount)
  | byteCount <= 8 = short (fromIntegral byteCount) (fromIntegral (pack 0 0))
  | otherwise = long
  where
    -- text-2.1 stores UTF-8 already. Read only this slice's bytes, without
    -- allocating an encoded ByteString merely to test or pack its length.
    -- Valid Text guarantees offset + index is in bounds for index < byteCount.
    -- Here 0 <= index < byteCount <= 8, so the shift is in [0,56].
    pack :: Int -> Word64 -> Word64
    pack !index !payload
      | index == byteCount = payload
      | otherwise = pack (index + 1)
          (payload .|. unsafeShiftL (fromIntegral (TextArray.unsafeIndex bytes (offset + index))) (8 * index))
{-# INLINE packShortTextWith #-}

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

storeTextValue :: Word8 -> (Text -> StoredValue) -> Text -> Builder s ValueId
storeTextValue baseTag makeKey text = packShortTextWith
  (storeLargeValue (makeKey text))
  (\lengthTag payload -> pure (ValueId (baseTag + lengthTag) payload)) text
{-# INLINE storeTextValue #-}

storeValue :: Surface.Value -> Builder s ValueId
storeValue value = case value of
  Surface.IntegerValue number -> storeScalar (Scalar.IntegerValue number)
  Surface.Reference identifier -> storeScalar (Scalar.Reference identifier)
  Surface.Enumeration name -> storeScalar (Scalar.Enumeration name)
  Surface.Omitted -> storeScalar Scalar.Omitted
  Surface.Derived -> storeScalar Scalar.Derived
  Surface.RealValue spelling -> storeScalar (Scalar.RealValue spelling)
  Surface.StringValue text -> storeScalar (Scalar.StringValue text)
  Surface.BinaryValue bits -> storeScalar (Scalar.BinaryValue bits)
  Surface.Aggregate children -> traverse storeValue children >>= storeAggregate
  Surface.Typed name parameter -> do
    symbol <- storeName name
    parameterId <- storeValue parameter
    storeTyped symbol parameterId

-- Nonrecursive: readers already know where aggregates and typed values begin
-- and end. Inline scalar dispatch into their success continuation.
storeScalar :: Scalar.Scalar -> Builder s ValueId
storeScalar = Scalar.eliminateScalar coreScalarCases
{-# INLINE storeScalar #-}

coreScalarCases :: Scalar.ScalarCases (Builder s ValueId)
coreScalarCases = Scalar.ScalarCases
  { Scalar.integerCase = \number -> if fitsInt64 number
      then pure (ValueId 1 (fromInteger number))
      else storeLargeValue (SharedInteger number)
  , Scalar.integer64Case = \number -> pure (ValueId 1 number)
  , Scalar.realCase = storeTextValue 16 SharedReal
  , Scalar.stringCase = storeTextValue 32 SharedString
  , Scalar.binaryCase = storeTextValue 48 SharedBinary
  , Scalar.referenceCase = \number -> pure (ValueId 2 number)
  , Scalar.largeReferenceCase = \number -> if fitsInt64 number
      then pure (ValueId 2 (fromInteger number))
      else storeLargeValue (SharedReference (Surface.EntityId number))
  , Scalar.enumerationCase = \name -> do
      Symbol nameTag payload <- storeName name
      pure (ValueId (if nameTag == 9 then 3 else 64 + nameTag) payload)
  , Scalar.omittedCase = pure (ValueId 4 0)
  , Scalar.derivedCase = pure (ValueId 5 0)
  }
{-# INLINE coreScalarCases #-}

-- These operations consume document-local child handles. The AST adapter above
-- supplies them recursively; a parser can supply them as children finish.
storeAggregate :: [ValueId] -> Builder s ValueId
storeAggregate [] = pure (ValueId 6 0)
storeAggregate children = storeLargeValue (SharedAggregate (valueIds children))
{-# INLINE storeAggregate #-}

storeTyped :: Symbol -> ValueId -> Builder s ValueId
storeTyped symbol parameter = storeLargeValue (SharedTyped symbol parameter)
{-# INLINE storeTyped #-}

fitsInt64 :: Integer -> Bool
fitsInt64 number = number >= toInteger (minBound :: Int64) && number <= toInteger (maxBound :: Int64)

storeLargeValue :: StoredValue -> Builder s ValueId
storeLargeValue key = ValueId 0 <$> appendTable valuesField key
{-# INLINE storeLargeValue #-}

appendTable :: Struct.Field MutableBuild (Table.Table a) -> a -> Builder s Int64
appendTable field value = StateC $ \live success -> do
  previous <- Struct.getField field live
  Table.appendWith value previous (throwSTE (StorageFailure TableCapacityExceeded)) $ \identifier !updated -> do
    Struct.setField field live updated
    success identifier live
{-# INLINE appendTable #-}

storeRecord :: Surface.Record -> Builder s RecordId
storeRecord (Surface.Record name parameters) = do
  symbol <- storeName name
  identifiers <- traverse storeValue parameters
  storeRecordIds symbol identifiers

storeRecordIds :: Symbol -> [ValueId] -> Builder s RecordId
storeRecordIds symbol parameters =
  RecordId <$> appendTable recordsField (StoredRecord symbol (valueIds parameters))
{-# INLINE storeRecordIds #-}

storeEntity :: Surface.Entity -> Builder s Binding
storeEntity (Surface.Entity entityId components) = do
  componentIds <- traverse storeRecord components
  storeEntityIds entityId componentIds

storeEntityIds :: Surface.EntityId -> NonEmpty RecordId -> Builder s Binding
storeEntityIds (Surface.EntityId entityId) = storeEntityLabel (fromIntegerLabel entityId)
{-# INLINE storeEntityIds #-}

storeEntityLabel :: Label -> NonEmpty RecordId -> Builder s Binding
storeEntityLabel label componentIds =
  case componentIds of
    RecordId identifier NonEmpty.:| [] -> pure (binding (complement identifier))
    _ -> binding <$> appendTable payloadsField componentIds
  where
    binding payload = case label of
      SmallLabel identifier -> SmallBinding identifier payload
      LargeLabel identifier -> LargeBinding identifier payload
{-# INLINE storeEntityLabel #-}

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

-- | Store an exchange document. Repeated payload occurrences are appended;
-- explicit references retain their source identities. Names also retain occurrences.
share :: Surface.StepFile -> Either LoadFailure Core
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
      StoredRecord nameId parameters -> Surface.Record (nameAt nameId) (map expandValue (valueIdList parameters))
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
    -- Prepare encoded bytes per stored name, not executable builder closures.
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
      StoredRecord label children -> name label <> parameters children
    binding entry = case entry of
      SmallBinding identifier payload -> bindingBody (Encoding.int64Dec identifier) payload
      LargeBinding identifier payload -> bindingBody (Encoding.integerDec identifier) payload
    bindingBody identifier payload = ascii '#' <> identifier <> ascii '=' <> body <> terminator
      where
        body | payload < 0 = record (complement payload)
             | otherwise = ascii '(' <> components (indexSmallArray payloads (fromIntegral payload)) <> ascii ')'
        components (RecordId first NonEmpty.:| rest) = record first <>
          foldMap (\(RecordId component) -> ascii ' ' <> record component) rest
    section (Section arguments bindings) = Encoding.byteString "DATA" <> maybe mempty parameters arguments
      <> terminator <> indexed (sizeofSmallArray bindings) (binding . indexSmallArray bindings) <> Encoding.byteString "ENDSEC;\n"

-- | Classes sharing a stored payload slot. Content equality does not merge
-- occurrences; detecting equal geometry is a separate analysis pass.
payloadClasses :: Core -> [[Surface.EntityId]]
payloadClasses (Core _ _ _ _ _ sections) = IntMap.elems $ IntMap.fromListWith (++)
  [(fromIntegral payloadId, [entityId]) | Section _ bindings <- toList sections, Binding entityId payloadId <- toList bindings]
