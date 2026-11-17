{-# LANGUAGE GADTs, RankNTypes, OverloadedStrings, DuplicateRecordFields #-}
-- Author: Carter Schonwald
-- Recover schema decoding after generic syntax parsing, without inventing
-- domain values for failed fields. This is not EXPRESS legality validation.
module Stepladder.Model.Recovery
  ( Context(..), Model(..), Section(..), Entry(..), Checks(..), Field(..), extendChecks
  , Diagnostic(..), Reason(..), PathStep(..), recover, encode, encodeWith, encodeForSchema
  ) where

import qualified Data.ByteString as B
import qualified Data.ByteString.Builder as E
import Data.Foldable (toList)
import Data.List.NonEmpty (NonEmpty(..))
import qualified Data.List.NonEmpty as NE
import qualified Data.Map.Strict as Map
import Data.Primitive.SmallArray (smallArrayFromList)
import Data.Text (Text)
import qualified Data.Text.Encoding as Text
import qualified Stepladder.Codec as Raw
import qualified Stepladder.Types as Raw
import qualified Stepladder.Model.Component as C
import qualified Stepladder.Model.Decoder as D
import qualified Stepladder.Model.Schema as S
import qualified Stepladder.Internal.Scanner as L
import Stepladder.Internal.NumericAggregate (AggregateError(..))

-- | Caller-supplied source identity (prefer path + content hash) and exact
-- decoder/schema provenance. FILE_SCHEMA remains in the unmodified header.
data Context = Context { source :: !Text, schema :: !Text }
  deriving (Eq, Show)

-- | Generated from the same parameter layouts as the typed constructor
-- decoders. The result index ties each field layout to its dispatch tag.
data Checks entity component = Checks
  { entityFields :: forall a. entity a -> [Field]
  , componentFields :: forall a. component a -> [Field]
  }

data Field = Field !Text !Text !(D.Decoder ())

-- | Pair with 'S.extend'; preserve the selected schema's field provenance.
extendChecks :: Checks e c -> Checks f d -> Checks (S.Union e f) (S.Union c d)
extendChecks primary extra = Checks
  (\tag -> case tag of
    S.Primary t -> entityFields primary t
    S.Extension t -> entityFields extra t)
  (\tag -> case tag of
    S.Primary t -> componentFields primary t
    S.Extension t -> componentFields extra t)

data Model a = Model
  { context :: !Context
  , header :: ![Raw.Record]
  , headerDiagnostics :: ![Diagnostic]
  , sections :: !(NonEmpty (Section a))
  }

data Section a = Section
  { parameters :: !(Maybe [Raw.Value])
  , entities :: !(Map.Map Raw.EntityId (NonEmpty (Entry a)))
  }

-- | Duplicate source IDs retain all occurrences, in source order. Rejected
-- entries retain the complete existing generic entity, not a partial domain
-- object. Accepted means decodable, not proven schema-conforming.
data Entry a = Accepted !a | Rejected !Raw.Entity !(NonEmpty Diagnostic)

-- | All indices are zero-based. Paths are structural, not schema field names.
data PathStep = Argument !Int | Element !Int | Payload
  deriving (Eq, Show)

data Reason = DecoderFailure !D.ValueError | UnknownRecord | UnorderedComponents
  | ArityMismatch !Int !Int
  deriving (Eq, Show)

-- | Token indices/offsets refer ONLY to canonicalArguments, never the original
-- physical file. Retaining the replay input makes decoder errors reproducible.
-- The enclosing map supplies ID/occurrence; section and Context supply scope.
data Diagnostic = Diagnostic
  { recordIndex :: !Int
  , recordName :: !Text
  , canonicalArguments :: !B.ByteString
  , reason :: !Reason
  , tokenIndex :: !(Maybe Int)
  , byteOffset :: !(Maybe Int)
  , valuePath :: !(Maybe [PathStep])
  , actualValue :: !(Maybe Raw.Value)
  , actualToken :: !(Maybe B.ByteString)
  , attribute :: !(Maybe (Text,Text))
  } deriving (Eq, Show)

-- An accumulating applicative, deliberately without a Monad instance.
data Validation e a = Invalid !e | Valid a

instance Functor (Validation e) where
  fmap _ (Invalid e) = Invalid e
  fmap f (Valid a) = Valid (f a)

instance Semigroup e => Applicative (Validation e) where
  pure = Valid
  Invalid a <*> Invalid b = Invalid (a <> b)
  Invalid a <*> Valid _ = Invalid a
  Valid _ <*> Invalid b = Invalid b
  Valid f <*> Valid a = Valid (f a)

recover :: Context -> S.Schema entity component -> Checks entity component -> Raw.StepFile
        -> Model (S.Entity entity component)
recover provenance codecs checks (Raw.StepFile hs ds) =
  Model provenance hs (concat (zipWith checkHeader [0..] hs)) (fmap section ds)
  where
    section (Raw.DataSection ps es) = Section ps $
      Map.fromListWith (flip (<>)) [(Raw.entityId e, entry e :| []) | e <- es]
    entry e = case records (Raw.entityRecords e) of
      Valid a -> Accepted a
      Invalid errors -> Rejected e errors
    records (r :| []) = S.findEntity codecs (name r)
      (Invalid (diagnostic 0 r UnknownRecord :| [])) $ \tag ->
        S.Simple tag <$> checked 0 r (entityFields checks tag) (S.decodeEntity codecs tag)
    records rs = (\_ cs -> S.External (smallArrayFromList cs))
      <$> ordering (toList rs)
      <*> traverse component (zip [0..] (toList rs))
    component (i,r) = S.findComponent codecs (name r)
      (Invalid (diagnostic i r UnknownRecord :| [])) $ \tag ->
        C.Component tag <$> checked i r (componentFields checks tag) (S.decodeComponent codecs tag)
    ordering rs = case NE.nonEmpty
      [diagnostic i r UnorderedComponents |
        (i,previous,r) <- zip3 [1..] rs (drop 1 rs), name previous >= name r] of
      Nothing -> Valid ()
      Just ds' -> Invalid ds'
    name = Text.encodeUtf8 . Raw.recordName

decode :: Int -> Raw.Record -> D.Decoder a -> Validation (NonEmpty Diagnostic) a
decode i r decoder = case D.decodeBytes decoder (arguments r) of
  Right a -> Valid a
  Left e -> Invalid (diagnostic i r (DecoderFailure e) :| [])

checked :: Int -> Raw.Record -> [Field] -> D.Decoder a -> Validation (NonEmpty Diagnostic) a
checked i r fs decoder = case decode i r decoder of
  Valid a -> Valid a
  Invalid original
    | null fs -> Invalid original
    | otherwise -> case checkFields i r fs of
        Invalid errors ->
          -- Field checks enrich the same failure with attribute provenance, but
          -- must not erase a distinct adapter/record-level decoding failure.
          let additional = filter (\failure -> not (any
                (\fieldFailure -> fieldFailure { attribute = Nothing } == failure) errors))
                (toList original)
          in Invalid (maybe errors (errors <>) (NE.nonEmpty additional))
        Valid () -> Invalid original

-- Each value is already syntactically delimited. Independent field failures
-- therefore accumulate without cursor recovery or fabricated domain values.
-- A field's existing decoder may stop at its first nested failure.
checkFields :: Int -> Raw.Record -> [Field] -> Validation (NonEmpty Diagnostic) ()
checkFields i r fs = (\_ _ -> ()) <$> arity <*> traverse field (zip3 offsets fs vs)
  where
    vs = Raw.recordValues r
    arity | length fs == length vs = Valid ()
          | otherwise = Invalid (diagnostic i r (ArityMismatch (length fs) (length vs)) :| [])
    rendered = map (Text.encodeUtf8 . Raw.writeStepValue) vs
    offsets = scanl (\start input -> start + either (const 0) L.tokenCount (L.scan input) + 1) 1 rendered
    field (start,Field owner label decoder,v) =
      case D.decodeBytes decoder (Text.encodeUtf8 (Raw.writeStepValue v)) of
        Right () -> Valid ()
        Left e -> Invalid ((diagnostic i r (DecoderFailure (shift start e)))
          { attribute = Just (owner,label) } :| [])
    shift n (D.DecodeFailure (D.Expected k message)) = D.DecodeFailure (D.Expected (n+k) message)
    shift n (D.DecodeFailure (D.NumericAggregate e)) = D.DecodeFailure $ D.NumericAggregate $ case e of
      ExpectedOpen k -> ExpectedOpen (n+k)
      ExpectedNumber k -> ExpectedNumber (n+k)
      ExpectedSeparator k -> ExpectedSeparator (n+k)
    shift n (D.TrailingInput k) = D.TrailingInput (n+k)
    shift _ e = e

arguments :: Raw.Record -> B.ByteString
arguments = Text.encodeUtf8 . Raw.writeStepValue . Raw.Aggregate . Raw.recordValues

checkHeader :: Int -> Raw.Record -> [Diagnostic]
checkHeader i r = case fields of
  Nothing -> [] -- Additional header records are preserved, not certified.
  Just fs -> case checkFields i r fs of
    Valid () -> []
    Invalid errors -> toList errors
  where
    field :: Text -> D.Decoder a -> Field
    field label d = Field (Raw.recordName r) label (() <$ d)
    fields = case Raw.recordName r of
      "FILE_DESCRIPTION" -> Just [field "description" (D.array D.text), field "implementation_level" D.text]
      "FILE_NAME" -> Just [field "name" D.text, field "time_stamp" D.text,
        field "author" (D.array D.text), field "organization" (D.array D.text),
        field "preprocessor_version" D.text, field "originating_system" D.text, field "authorization" D.text]
      "FILE_SCHEMA" -> Just [field "schema_identifiers" (D.array D.text)]
      _ -> Nothing

diagnostic :: Int -> Raw.Record -> Reason -> Diagnostic
diagnostic i r why = Diagnostic i (Raw.recordName r) input why index offset
  (fst <$> located) (snd <$> located) token Nothing
  where
    input = arguments r
    index = case why of
      DecoderFailure (D.DecodeFailure (D.Expected n _)) -> Just n
      DecoderFailure (D.DecodeFailure (D.NumericAggregate e)) -> Just $ case e of
        ExpectedOpen n -> n
        ExpectedNumber n -> n
        ExpectedSeparator n -> n
      DecoderFailure (D.TrailingInput n) -> Just n
      _ -> Nothing
    tape = either (const Nothing) Just (L.scan input)
    offset = tape >>= \t -> index >>= L.tokenOffsetAt t
    token = tape >>= \t -> index >>= L.tokenAt t
    located = index >>= \n -> lookup n (snd (values Argument [] 1 (Raw.recordValues r)))
    -- Scalar tokens occupy one tape slot. Aggregate/typed delimiters occupy
    -- slots but do not masquerade as an offending scalar; nested paths locate
    -- their deepest actual value.
    values step path start xs = collect start (zip [0..] xs)
      where
        collect n [] = (n,[])
        collect n ((j,v):rest) =
          let (end,found) = value (path ++ [step j]) n v
              (after,following) = collect (end+1) rest
          in (after,found ++ following)
    value path n v = case v of
      Raw.Aggregate xs ->
        let (end,found) = values Element path (n+1) xs
            close = if null xs then n+1 else end-1
        in (close+1, (n,(path,v)) : found ++ [(close,(path,v))])
      Raw.Typed _ x -> let (end,found) = value (path ++ [Payload]) (n+2) x
                      in (end+1, (n,(path,v)) : (n+1,(path,v)) : found ++ [(end,(path,v))])
      _ -> (n+1, [(n,(path,v))])

-- | Canonical semantic writing, not byte-for-byte source reproduction. No
-- repair or placeholder substitution is performed for rejected entities.
encode :: S.Schema entity component -> Model (S.Entity entity component) -> Either String E.Builder
encode codecs = encodeWith (S.writeEntity codecs) (S.writeComponent codecs)

-- | The same retained model, with effectful writers (for example an edition's
-- Either-valued checked encoder). Rejected records remain intact generic data.
-- Choosing a new edition does not silently rewrite their original encoding.
encodeWith :: Applicative f
           => (forall a. entity a -> a -> f E.Builder)
           -> (forall a. component a -> a -> f E.Builder)
           -> Model (S.Entity entity component) -> f E.Builder
encodeWith entityWriter componentWriter (Model _ hs _ ds) =
  (\body -> "ISO-10303-21;HEADER;" <>
    foldMap (\r -> text (Raw.writeStepRecord r) <> ";") hs <> "ENDSEC;" <>
    body <> "END-ISO-10303-21;") <$> (foldMap id <$> traverse section ds)
  where
    text = E.byteString . Text.encodeUtf8
    section (Section ps es) =
      (\body -> "DATA" <> maybe mempty (text . Raw.writeStepValue . Raw.Aggregate) ps <>
        ";" <> body <> "ENDSEC;") <$>
      (foldMap id <$> Map.traverseWithKey
        (\identity entries -> foldMap id <$> traverse (record identity) entries) es)
    record _ (Rejected raw _) = pure (text (Raw.writeStepEntity raw))
    record (Raw.EntityId identity) (Accepted entity) =
      (\body -> "#" <> E.integerDec identity <> "=" <> body <> ";") <$>
      case entity of
        S.Simple tag value -> entityWriter tag value
        S.External components -> C.encodeWith componentWriter components

-- A target edition may not silently relabel retained generic failures. Without
-- a conversion for those entries, only their declared source schema is writable.
-- Failures identify section, instance ID, occurrence, and retained diagnostics.
encodeForSchema :: Text -> S.Schema entity component -> Model (S.Entity entity component)
                -> Either String E.Builder
encodeForSchema target codecs model@(Model provenance hs hd sections')
  | not (null rejected) && declared /= [target] = Left
      ("cannot encode retained nonconforming entries into target schema " ++ show target ++
       "; source schemas " ++ show declared ++ "; entries " ++ show rejected)
  | otherwise = encode codecs (Model provenance headers hd sections')
  where
    declared = [name | Raw.Record "FILE_SCHEMA" [Raw.Aggregate schemas] <- hs,
                      Raw.StringValue name <- schemas]
    rejected = [(sectionIndex,identity,occurrence,NE.toList diagnostics)
      | (sectionIndex,Section _ entries) <- zip [0::Int ..] (toList sections'),
        (identity,occurrences) <- Map.toAscList entries,
        (occurrence,Rejected _ diagnostics) <- zip [0::Int ..] (toList occurrences)]
    schemaHeader = Raw.Record "FILE_SCHEMA" [Raw.Aggregate [Raw.StringValue target]]
    headers = [record | record@(Raw.Record name _) <- hs, name /= "FILE_SCHEMA"] ++ [schemaHeader]
