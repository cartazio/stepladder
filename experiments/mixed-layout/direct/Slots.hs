{-# LANGUAGE MagicHash, GHCForeignImportPrim, UnliftedFFITypes, UnboxedTuples, BangPatterns, TypeApplications #-}
module Slots where
import GHC.Exts
import Data.Primitive.PrimArray (PrimArray(..))
import Data.Primitive.SmallArray (SmallArray(..))
import Control.Monad.STE.Internal (STE(..))
import Stepladder.Internal.EventDecoder (Decoder, effect)

type Slot = Any @(TYPE ('BoxedRep 'Unlifted))
newtype Open s = Open Any
foreign import prim "sl_ticket" ticket# :: Any -> State# s -> (# State# s, Any #)
foreign import prim "sl_seal" seal# :: Any -> State# s -> (# State# s, Any #)
foreign import prim "sl_stamp" stamp# :: Any -> (# Any #)
foreign import prim "sl_store_ref" ref# :: Any -> Int# -> Slot -> State# s -> State# s
foreign import prim "sl_store_word" word# :: Any -> Int# -> Word# -> State# s -> State# s

stamp :: Any -> a
stamp !x = case stamp# x of (# r #) -> unsafeCoerce# r
seal :: Open s -> Decoder s a
seal (Open x) = effect (STE (\s -> case seal# x s of (# s', r #) -> (# s', unsafeCoerce# r #)))
writeRef :: Open s -> Int -> Slot -> Decoder s ()
writeRef (Open p) (I# i) x = effect (STE (\s -> case ref# p i x s of s' -> (# s', () #)))
writeWord :: Open s -> Int -> Word -> Decoder s ()
writeWord (Open p) (I# i) (W# x) = effect (STE (\s -> case word# p i x s of s' -> (# s', () #)))
heap :: a -> Slot
heap !x = unsafeCoerce# x
fromHeap :: Slot -> a
fromHeap x = unsafeCoerce# x
prim :: PrimArray a -> Slot
prim (PrimArray a) = unsafeCoerce# a
fromPrim :: Slot -> PrimArray a
fromPrim a = PrimArray (unsafeCoerce# a)
small :: SmallArray a -> Slot
small (SmallArray a) = unsafeCoerce# a
fromSmall :: Slot -> SmallArray a
fromSmall a = SmallArray (unsafeCoerce# a)
