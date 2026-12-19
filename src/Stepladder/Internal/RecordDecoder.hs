{-# LANGUAGE UnboxedTuples #-}
{-# LANGUAGE BangPatterns, GADTs, RankNTypes, ScopedTypeVariables, DerivingVia #-}
-- Author: Carter Schonwald
-- Typed construction across external component boundaries. Only the current
-- record decoder and its continuation survive; no token tape is accumulated.
module Stepladder.Internal.RecordDecoder
  ( Records, record, select, branch, collect, Step(..), start, matchRecord, finishRecords, decodeComplexChunks ) where

import Control.Applicative (WrappedMonad(..))
import Control.Monad (foldM)
import Control.Monad.STE
import qualified Data.ByteString as B
import Data.Primitive.SmallArray
import qualified Stepladder.Internal.EventDecoder as E
import qualified Stepladder.Internal.Incremental as I
import qualified Stepladder.Internal.Structure as S

data Step s a where
  NeedRecord :: !B.ByteString -> !(E.Decoder s field)
             -> !(field -> STE E.DecodeError s (Step s a)) -> Step s a
  Complete :: !a -> Step s a
  SelectRecord :: !(Maybe B.ByteString -> STE E.DecodeError s (Step s a)) -> Step s a

newtype Records s a = Records
  (forall r. (a -> STE E.DecodeError s (Step s r)) -> STE E.DecodeError s (Step s r))

deriving via (WrappedMonad (Records s)) instance Functor (Records s)
instance Applicative (Records s) where
  pure !value = Records $ \next -> next value
  Records function <*> Records argument = Records $ \next ->
    function $ \ !f -> argument $ \ !value -> let !result = f value in next result
instance Monad (Records s) where
  Records action >>= following = Records $ \next -> action $ \ !value ->
    case following value of Records rest -> rest next

-- | Match one name, then build its arguments using the existing event decoder.
-- The decoder must include its arity check ('E.arguments').
record :: B.ByteString -> E.Decoder s a -> Records s a
record !name !decoder = Records $ \ !next -> pure (NeedRecord name decoder next)

-- | Choose a continuation from the next component name without consuming it.
-- This may occur after a shared prefix has already constructed typed fields.
-- There is no backtracking: the selected protocol must match that component.
select :: (B.ByteString -> Maybe (Records s a)) -> Records s a
select !choose = branch (maybe Nothing choose)

-- | Choose at a component boundary, including the end of the entity. Nothing
-- is end-of-entity evidence, not a speculative alternative or a parse failure.
branch :: (Maybe B.ByteString -> Maybe (Records s a)) -> Records s a
branch !choose = Records $ \ !next -> pure $ SelectRecord $ \name ->
  case choose name of
    Nothing -> throwSTE (E.Expected ("supported external component, got " ++ show name))
    Just (Records action) -> action next

matchRecord :: B.ByteString -> Step s a
            -> (forall field. E.Decoder s field
                -> (field -> STE E.DecodeError s (Step s a)) -> STE E.DecodeError s r)
            -> STE E.DecodeError s r
matchRecord name step accept = case step of
  NeedRecord expected arguments next
    | name == expected -> accept arguments next
    | otherwise -> throwSTE (E.Expected ("external component " ++ show expected ++ ", got " ++ show name))
  SelectRecord choose -> choose (Just name) >>= \following -> matchRecord name following accept
  Complete _ -> throwSTE (E.Expected "end of external component sequence")

finishRecords :: Step s a -> STE E.DecodeError s a
finishRecords step = case step of
  Complete value -> pure value
  SelectRecord choose -> choose Nothing >>= finishRecords
  NeedRecord name _ _ -> throwSTE (E.Expected ("remaining external component " ++ show name))

start :: Records s a -> STE E.DecodeError s (Step s a)
start (Records action) = action (pure . Complete)

-- | Construct an ordered component array in the same STE region as its fields.
-- Names select typed contributions; no token tape or intermediate value list.
collect :: (B.ByteString -> Maybe (E.Decoder s a)) -> Records s (SmallArray a)
collect choose = Records $ \next -> do
  initial <- newSmallArray 4 (error "uninitialized component slot")
  let more !buffer !count !previous = pure $ SelectRecord $ \boundary -> case boundary of
        Nothing
          | count == 0 -> throwSTE (E.Expected "at least one external component")
          | otherwise -> freezeSmallArray buffer 0 count >>= next
        Just name
          | maybe False (>= name) previous -> throwSTE (E.Expected "strictly ordered unique component names")
          | otherwise -> case choose name of
              Nothing -> throwSTE (E.Expected ("known component " ++ show name))
              Just decoder -> pure $ NeedRecord name decoder $ \ !value -> do
                capacity <- getSizeofSmallMutableArray buffer
                target <- if count < capacity then pure buffer else do
                  grown <- newSmallArray (capacity * 2) (error "uninitialized component slot")
                  copySmallMutableArray grown 0 buffer 0 count
                  pure grown
                writeSmallArray target count value
                more target (count + 1) (Just name)
  more initial 0 Nothing

data Construction s a where
  Opening :: !(Step s a) -> Construction s a
  First :: !(Step s a) -> Construction s a
  Between :: !(Step s a) -> Construction s a
  RecordOpening :: !(E.Decoder s field)
                -> !(field -> STE E.DecodeError s (Step s a)) -> Construction s a
  Reading :: !S.Structure -> !(E.Suspension s (Construction s a)) -> Construction s a
  RecordDone :: STE E.DecodeError s (Step s a) -> Construction s a
  Closed :: !a -> Construction s a

-- | Decode one parenthesized external component sequence for a known type.
-- Names and order are explicit in the protocol. Source IDs, schema selection
-- and the surrounding exchange document belong to the caller.
decodeComplexChunks :: forall a. (forall s. Records s a) -> [B.ByteString] -> Either E.DecodeError a
decodeComplexChunks decoder chunks = handleSTE id $ do
  ready <- start decoder
  (lexer, state) <- foldM chunk (I.initial, Opening ready) chunks
  ended <- I.finishSpansM token state lexer >>= checked
  case ended of
    Closed value -> pure value
    _ -> throwSTE (E.Expected "complete external component sequence")
  where
    checked :: Show e => Either e b -> STE E.DecodeError s b
    checked = either (throwSTE . E.Expected . show) pure
    chunk :: (I.Lexer, Construction s a) -> B.ByteString
          -> STE E.DecodeError s (I.Lexer, Construction s a)
    chunk (lexer, state) bytes = I.feedSpansM token state lexer bytes >>= checked
    token :: Construction s a -> Int -> B.ByteString -> Int -> Int
          -> STE E.DecodeError s (Construction s a)
    token state offset bytes begin count = case state of
      Opening (Complete _) -> bad "at least one external component"
      Opening ready
        | singleton 40 -> pure (First ready)
        | otherwise -> bad "external component sequence opening parenthesis"
      Between ready | singleton 41 -> Closed <$> finishRecords ready
      Between ready -> beginRecord ready
      First ready -> beginRecord ready
      RecordOpening arguments next
        | singleton 40 -> E.run arguments (pure . Reading S.initial)
              (\ !value -> pure (RecordDone (next value)))
        | otherwise -> bad "component argument opening parenthesis"
      Reading structure resume -> S.stepWith (throwSTE . E.Expected . show)
        (\ !following !updated -> case (S.complete following, updated) of
          (True, RecordDone complete) -> Between <$> complete
          (False, Reading _ resumeNext) -> pure (Reading following resumeNext)
          _ -> bad "decoder completion at component closure")
        consume (Reading structure resume) structure offset bytes begin count
      RecordDone _ -> bad "component closure"
      Closed _ -> bad "end of external component input"
      where
        beginRecord ready = matchRecord (B.take count (B.drop begin bytes)) ready $ \arguments next ->
          pure (RecordOpening arguments next)
        singleton byte = count == 1 && B.index bytes begin == byte
        bad = throwSTE . E.Expected
    consume (Reading _ suspended) event = E.resume (# suspended, pure . Reading S.initial, event #)
    consume _ _ = throwSTE (E.Expected "end of decoded component")
