module StreamLaws (checkStream) where

import Control.Monad (unless)
import Stepladder.Geometry
import Stepladder.Geometry.Affine (Point1(..), Point2(..), Point3(..))
import Stepladder.Geometry.Stream
import Stepladder.Types (EntityId(..))
import System.IO (IOMode(ReadMode), withBinaryFile)

checkStream :: IO ()
checkStream = do
  result <- withBinaryFile "test-geometry/stream-points.step" ReadMode $
    foldCartesianPoints (\points identity coordinates -> pure ((identity,coordinates):points)) []
  let expected = [(EntityId 1,Coordinates1 (Point1 1)),
                  (EntityId 2,Coordinates2 (Point2 2 (-3))),
                  (EntityId 3,Coordinates3 (Point3 4 5 6)),
                  (EntityId 4,Coordinates3 (Point3 4 5 6))]
  unless (fmap reverse result == Right expected) (fail ("direct coordinate stream: " ++ show result))
  invalid <- withBinaryFile "test-geometry/stream-bad-point.step" ReadMode $
    foldCartesianPoints (\() _ _ -> fail "invalid coordinates emitted") ()
  case invalid of
    Left (InvalidCartesianPoint (EntityId 1) _) -> pure ()
    _ -> fail "invalid point dimension accepted"
  real <- withBinaryFile "test/upstream/stepcode/comments.p21" ReadMode $
    foldCartesianPoints (\count _ _ -> pure (count+1 :: Int)) 0
  unless (real == Right 3) (fail "real STEP direct point projection")
  putStrLn "direct point stream: dimensions, integer coordinates, complex instances and distinct equal identities passed"
