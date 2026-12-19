module RejectedByDesign where
import Slots
import Data.Coerce
import Stepladder.Internal.EventDecoder (Decoder)
-- Typecheck-only counterexamples. Never run.
changeRegion :: Open s -> Open t
changeRegion = coerce
wrongResult :: Open s -> Decoder s Bool
wrongResult = seal
overwriteTag :: Open s -> Decoder s ()
overwriteTag r = writeWord r 0 7
writeAfterSeal :: Open s -> Decoder s Bool
writeAfterSeal r = do
  x <- seal r
  writeWord r 0 7
  pure x
