{-# LANGUAGE ScopedTypeVariables #-}
-- Author: Carter Schonwald
module StateErrorLaws (checkStateError) where

import Control.Exception (SomeException, evaluate, try)
import Control.Monad (forM_, unless)
import qualified Stepladder.Internal.StateError as S

data Op = Add Int | Read | Reject deriving Show

program :: [Op] -> S.StateError Int String [Int]
program [] = pure []
program (op:rest) = case op of
  Add n -> S.modify' (+n) >> program rest
  Read -> (:) <$> S.get <*> program rest
  Reject -> S.throwError "rejected"

reference :: [Op] -> Int -> Either String ([Int], Int)
reference [] state = Right ([], state)
reference (op:rest) state = case op of
  Add n -> reference rest (state+n)
  Read -> do
    (values, final) <- reference rest state
    pure (state:values, final)
  Reject -> Left "rejected"

checkStateError :: IO ()
checkStateError = do
  let scripts = concat [sequence (replicate size [Add (-1), Add 2, Read, Reject]) | size <- [0..5]]
  forM_ scripts $ \ops -> forM_ [-2,0,3] $ \initial -> do
    let action = program ops
        run :: S.StateError Int String a -> Either String (a, Int)
        run computation = S.runStateError computation initial
        next xs = S.modify' (+ length xs) >> pure (reverse xs)
        lastStep xs = (xs,) <$> S.get
    assert "reference state/error semantics" (run action == reference ops initial)
    assert "right identity" (run (action >>= pure) == run action)
    assert "associativity"
      (run ((action >>= next) >>= lastStep) == run (action >>= (\x -> next x >>= lastStep)))
    assert "functor identity" (run (fmap id action) == run action)
  assert "left identity"
    (S.runStateError (pure 3 >>= (\n -> S.modify' (+n) >> S.get)) 4 == (Right (7,7) :: Either String (Int,Int)))
  assert "error skips continuation"
    (S.runStateError (S.throwError "stop" >>= (\() -> error "continued")) (0 :: Int)
      == (Left "stop" :: Either String ((), Int)))
  assert "ordinary result remains lazy"
    (S.runStateError (pure (error "forced result") >> pure ()) (0 :: Int)
      == (Right ((),0) :: Either String ((), Int)))
  mustThrow "initial state is strict"
    (S.runStateError (pure () :: S.StateError Int String ()) (error "initial"))
  mustThrow "put forces state even before subsequent failure"
    (S.runStateError (S.put (error "put") >> S.throwError "later" :: S.StateError Int String ()) 0)
  mustThrow "modify forces state before continuation"
    (S.runStateError (S.modify' (const (error "modify")) >> pure () :: S.StateError Int String ()) 0)
  putStrLn "CPS state/error: reference programs, monad laws, strict transitions and lazy ordinary results passed"
  where
    assert label condition = unless condition (fail label)
    mustThrow :: String -> a -> IO ()
    mustThrow label value = do
      result <- try (evaluate value)
      case result of
        Left (_ :: SomeException) -> pure ()
        Right _ -> fail label
