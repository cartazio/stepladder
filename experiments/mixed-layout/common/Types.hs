{-# LANGUAGE MagicHash, UnboxedTuples #-}
module Types where
import GHC.Exts
type Rep = Any
data Cell = Cell Int#
data TagA = TagA
data TagB = TagB
type Build = Int# -> Any -> Cell -> Word# -> State# RealWorld -> (# State# RealWorld, Rep #)
