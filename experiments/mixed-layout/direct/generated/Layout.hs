{-# LANGUAGE MagicHash, UnboxedTuples, GHCForeignImportPrim, UnliftedFFITypes, BangPatterns #-}
module Layout where
import GHC.Exts
import GHC.Ptr (Ptr(..))
import Slots (Open(..),Slot,ticket#)
import Control.Monad.STE.Internal (STE(..))
import Stepladder.Internal.EventDecoder (Decoder,effect)
data S0 = S0 Any
fresh0 :: Any -> Decoder s (Open s)
fresh0 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S0 t in (# s1, Open (unsafeCoerce# r) #) }))
data S1 = S1 Any Slot
fresh1 :: Any -> Decoder s (Open s)
fresh1 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S1 t (unsafeCoerce# t) in (# s1, Open (unsafeCoerce# r) #) }))
data S2 = S2 Any Slot Slot
fresh2 :: Any -> Decoder s (Open s)
fresh2 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S2 t (unsafeCoerce# t) (unsafeCoerce# t) in (# s1, Open (unsafeCoerce# r) #) }))
data S3 = S3 Any Slot Slot Slot
fresh3 :: Any -> Decoder s (Open s)
fresh3 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S3 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) in (# s1, Open (unsafeCoerce# r) #) }))
data S4 = S4 Any Slot Slot Slot Slot
fresh4 :: Any -> Decoder s (Open s)
fresh4 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S4 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) in (# s1, Open (unsafeCoerce# r) #) }))
data S5 = S5 Any Slot Slot Slot Slot Slot
fresh5 :: Any -> Decoder s (Open s)
fresh5 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S5 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) in (# s1, Open (unsafeCoerce# r) #) }))
data S6 = S6 Any Slot Slot Slot Slot Slot Slot
fresh6 :: Any -> Decoder s (Open s)
fresh6 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S6 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) in (# s1, Open (unsafeCoerce# r) #) }))
data S7 = S7 Any Slot Slot Slot Slot Slot Slot Slot
fresh7 :: Any -> Decoder s (Open s)
fresh7 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S7 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) in (# s1, Open (unsafeCoerce# r) #) }))
data S8 = S8 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot
fresh8 :: Any -> Decoder s (Open s)
fresh8 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S8 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) in (# s1, Open (unsafeCoerce# r) #) }))
data S9 = S9 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot
fresh9 :: Any -> Decoder s (Open s)
fresh9 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S9 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) in (# s1, Open (unsafeCoerce# r) #) }))
data S10 = S10 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot
fresh10 :: Any -> Decoder s (Open s)
fresh10 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S10 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) in (# s1, Open (unsafeCoerce# r) #) }))
data S11 = S11 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot
fresh11 :: Any -> Decoder s (Open s)
fresh11 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S11 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) in (# s1, Open (unsafeCoerce# r) #) }))
data S12 = S12 Any {-# UNPACK #-} !Word
fresh12 :: Any -> Decoder s (Open s)
fresh12 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S12 t (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S13 = S13 Any Slot {-# UNPACK #-} !Word
fresh13 :: Any -> Decoder s (Open s)
fresh13 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S13 t (unsafeCoerce# t) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S14 = S14 Any Slot Slot {-# UNPACK #-} !Word
fresh14 :: Any -> Decoder s (Open s)
fresh14 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S14 t (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S15 = S15 Any Slot Slot Slot {-# UNPACK #-} !Word
fresh15 :: Any -> Decoder s (Open s)
fresh15 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S15 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S16 = S16 Any Slot Slot Slot Slot {-# UNPACK #-} !Word
fresh16 :: Any -> Decoder s (Open s)
fresh16 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S16 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S17 = S17 Any Slot Slot Slot Slot Slot {-# UNPACK #-} !Word
fresh17 :: Any -> Decoder s (Open s)
fresh17 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S17 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S18 = S18 Any Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word
fresh18 :: Any -> Decoder s (Open s)
fresh18 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S18 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S19 = S19 Any Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word
fresh19 :: Any -> Decoder s (Open s)
fresh19 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S19 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S20 = S20 Any Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word
fresh20 :: Any -> Decoder s (Open s)
fresh20 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S20 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S21 = S21 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word
fresh21 :: Any -> Decoder s (Open s)
fresh21 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S21 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S22 = S22 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word
fresh22 :: Any -> Decoder s (Open s)
fresh22 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S22 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S23 = S23 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word
fresh23 :: Any -> Decoder s (Open s)
fresh23 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S23 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S24 = S24 Any {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh24 :: Any -> Decoder s (Open s)
fresh24 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S24 t (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S25 = S25 Any Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh25 :: Any -> Decoder s (Open s)
fresh25 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S25 t (unsafeCoerce# t) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S26 = S26 Any Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh26 :: Any -> Decoder s (Open s)
fresh26 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S26 t (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S27 = S27 Any Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh27 :: Any -> Decoder s (Open s)
fresh27 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S27 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S28 = S28 Any Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh28 :: Any -> Decoder s (Open s)
fresh28 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S28 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S29 = S29 Any Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh29 :: Any -> Decoder s (Open s)
fresh29 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S29 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S30 = S30 Any Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh30 :: Any -> Decoder s (Open s)
fresh30 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S30 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S31 = S31 Any Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh31 :: Any -> Decoder s (Open s)
fresh31 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S31 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S32 = S32 Any Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh32 :: Any -> Decoder s (Open s)
fresh32 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S32 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S33 = S33 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh33 :: Any -> Decoder s (Open s)
fresh33 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S33 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S34 = S34 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh34 :: Any -> Decoder s (Open s)
fresh34 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S34 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S35 = S35 Any {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh35 :: Any -> Decoder s (Open s)
fresh35 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S35 t (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S36 = S36 Any Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh36 :: Any -> Decoder s (Open s)
fresh36 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S36 t (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S37 = S37 Any Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh37 :: Any -> Decoder s (Open s)
fresh37 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S37 t (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S38 = S38 Any Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh38 :: Any -> Decoder s (Open s)
fresh38 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S38 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S39 = S39 Any Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh39 :: Any -> Decoder s (Open s)
fresh39 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S39 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S40 = S40 Any Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh40 :: Any -> Decoder s (Open s)
fresh40 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S40 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S41 = S41 Any Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh41 :: Any -> Decoder s (Open s)
fresh41 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S41 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S42 = S42 Any Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh42 :: Any -> Decoder s (Open s)
fresh42 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S42 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S43 = S43 Any Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh43 :: Any -> Decoder s (Open s)
fresh43 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S43 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S44 = S44 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh44 :: Any -> Decoder s (Open s)
fresh44 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S44 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S45 = S45 Any {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh45 :: Any -> Decoder s (Open s)
fresh45 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S45 t (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S46 = S46 Any Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh46 :: Any -> Decoder s (Open s)
fresh46 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S46 t (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S47 = S47 Any Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh47 :: Any -> Decoder s (Open s)
fresh47 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S47 t (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S48 = S48 Any Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh48 :: Any -> Decoder s (Open s)
fresh48 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S48 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S49 = S49 Any Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh49 :: Any -> Decoder s (Open s)
fresh49 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S49 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S50 = S50 Any Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh50 :: Any -> Decoder s (Open s)
fresh50 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S50 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S51 = S51 Any Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh51 :: Any -> Decoder s (Open s)
fresh51 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S51 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S52 = S52 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh52 :: Any -> Decoder s (Open s)
fresh52 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S52 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S53 = S53 Any {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh53 :: Any -> Decoder s (Open s)
fresh53 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S53 t (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S54 = S54 Any Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh54 :: Any -> Decoder s (Open s)
fresh54 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S54 t (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S55 = S55 Any Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh55 :: Any -> Decoder s (Open s)
fresh55 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S55 t (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S56 = S56 Any Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh56 :: Any -> Decoder s (Open s)
fresh56 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S56 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S57 = S57 Any Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh57 :: Any -> Decoder s (Open s)
fresh57 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S57 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S58 = S58 Any Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh58 :: Any -> Decoder s (Open s)
fresh58 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S58 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S59 = S59 Any Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh59 :: Any -> Decoder s (Open s)
fresh59 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S59 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S60 = S60 Any Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh60 :: Any -> Decoder s (Open s)
fresh60 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S60 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S61 = S61 Any Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh61 :: Any -> Decoder s (Open s)
fresh61 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S61 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S62 = S62 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh62 :: Any -> Decoder s (Open s)
fresh62 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S62 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S63 = S63 Any Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh63 :: Any -> Decoder s (Open s)
fresh63 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S63 t (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S64 = S64 Any Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh64 :: Any -> Decoder s (Open s)
fresh64 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S64 t (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S65 = S65 Any Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh65 :: Any -> Decoder s (Open s)
fresh65 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S65 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S66 = S66 Any Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh66 :: Any -> Decoder s (Open s)
fresh66 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S66 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S67 = S67 Any Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh67 :: Any -> Decoder s (Open s)
fresh67 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S67 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S68 = S68 Any {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh68 :: Any -> Decoder s (Open s)
fresh68 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S68 t (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S69 = S69 Any Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh69 :: Any -> Decoder s (Open s)
fresh69 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S69 t (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S70 = S70 Any Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh70 :: Any -> Decoder s (Open s)
fresh70 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S70 t (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S71 = S71 Any Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh71 :: Any -> Decoder s (Open s)
fresh71 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S71 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S72 = S72 Any Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh72 :: Any -> Decoder s (Open s)
fresh72 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S72 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S73 = S73 Any Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh73 :: Any -> Decoder s (Open s)
fresh73 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S73 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S74 = S74 Any Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh74 :: Any -> Decoder s (Open s)
fresh74 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S74 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S75 = S75 Any Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh75 :: Any -> Decoder s (Open s)
fresh75 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S75 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S76 = S76 Any Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh76 :: Any -> Decoder s (Open s)
fresh76 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S76 t (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S77 = S77 Any Slot Slot Slot {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh77 :: Any -> Decoder s (Open s)
fresh77 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S77 t (unsafeCoerce# t) (unsafeCoerce# t) (unsafeCoerce# t) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
data S78 = S78 Any {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word {-# UNPACK #-} !Word
fresh78 :: Any -> Decoder s (Open s)
fresh78 !tag = effect (STE (\s0 -> case ticket# tag s0 of { (# s1, t #) -> let !r = S78 t (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) (W# 0##) in (# s1, Open (unsafeCoerce# r) #) }))
