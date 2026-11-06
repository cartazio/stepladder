module Force (forceFile) where

import Data.Foldable (toList)
import qualified Data.Text as T
import Stepladder

forceFile :: StepFile -> ()
forceFile (StepFile hs ds) = forceList forceRecord hs `seq` forceList forceSection (toList ds)
  where
    forceSection (DataSection ps es) = maybe () (forceList forceValue) ps `seq` forceList forceEntity es
    forceEntity (Entity (EntityId i) rs) = i `seq` forceList forceRecord (toList rs)

forceRecord :: Record -> ()
forceRecord (Record n vs) = T.length n `seq` forceList forceValue vs

forceValue :: Value -> ()
forceValue (IntegerValue n) = n `seq` ()
forceValue (RealValue t) = T.length t `seq` ()
forceValue (StringValue t) = T.length t `seq` ()
forceValue (Enumeration t) = T.length t `seq` ()
forceValue (BinaryValue t) = T.length t `seq` ()
forceValue (Reference (EntityId i)) = i `seq` ()
forceValue (Aggregate xs) = forceList forceValue xs
forceValue (Typed n v) = T.length n `seq` forceValue v
forceValue Omitted = ()
forceValue Derived = ()

forceList :: (a -> ()) -> [a] -> ()
forceList f = foldr (\x rest -> f x `seq` rest) ()
