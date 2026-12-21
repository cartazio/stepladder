# Actual helper definitions — after

Author: Carter Schonwald

## box

```haskell
box :: Word8 -> Word64 -> BuildHandoff# s -> BuildHandoff# s
box kind payload handoff = case packBuildHandoff handoff of
  (# token, st #) -> unpackBuildHandoff (unSTE (action st) token)
  where
    action st = do
      let !base = wordFrontier st
      next <- STE $ \token -> packBuildHandoff (reserve kind 1 (unpackBuildHandoff (# token, st #)))
      writeByteArray (buffer next) (base+1) payload
      slot <- checked (if kind == 5 then intBoxSlot (WordOffset base) else refSlot (WordOffset base))
      push slot next
```

[Complete final STG for this helper](box.stg).

## atom

```haskell
atom :: Ptr Word8 -> Word8 -> Int -> Int -> BuildHandoff# s -> BuildHandoff# s
atom src kind start end handoff = case packBuildHandoff handoff of
  (# token, st #) -> unpackBuildHandoff (unSTE (action st) token)
  where
    action st = do
      let !base = wordFrontier st
          !len = end-start
      when (len < 0 || len > maxBound-7) (throwSTE "atom size overflow")
      let !wordsNeeded = (len+7) `quot` 8
          !dst = 8*(base+1)
      header <- checked (packHeader kind len)
      frontier <- advance base (wordsNeeded+1)
      next <- STE $ \token -> packBuildHandoff (ensure frontier (unpackBuildHandoff (# token, st #)))
      writeByteArray (buffer next) base header
      copyPtrToMutableByteArray (buffer next) dst (plusPtr src start :: Ptr Word8) len
      setByteArray (buffer next) (dst+len) (8*wordsNeeded-len) (0 :: Word8)
      slot <- checked (refSlot (WordOffset base))
      push slot next { wordFrontier = frontier }
```

[Complete final STG for this helper](atom.stg).

## close

```haskell
close :: BuildHandoff# s -> BuildHandoff# s
close handoff = case packBuildHandoff handoff of
  (# token, st #) -> unpackBuildHandoff (unSTE (action st) token)
  where
    action st = case frames st of
      NoFrames -> throwSTE "empty grammar stack"
      FrameCons tag oldCount oldSlots mark parents -> do
        let !base = wordFrontier st
            !n = pendingCount st
            restore next = next
              { pendingCount = oldCount, pendingSlots = oldSlots, frames = parents }
        case tag of
          Section -> case pendingSlots st of
            SlotCons parameters NoSlots -> do
              let !roots = case asRef parameters of
                    Just coordinate -> RootCons coordinate (completedRoots st)
                    Nothing -> completedRoots st
              -- Parameters are published after the section's entities; this order
              -- is reflected by the writer, without reversing the root list.
              pure $! (restore st)
                { completedSections = SectionInfo parameters (entities st - mark)
                                                  (completedSections st)
                , completedRoots = roots }
            _ -> throwSTE "expected DATA parameters only on section stack"
          Exchange -> case pendingSlots st of
            SlotCons header NoSlots -> push header (restore st)
            _ -> throwSTE "expected completed HEADER"
          _ -> do
            kind <- case tag of
              Aggregate -> pure 0
              Typed | n /= 2 -> throwSTE (problem (cursor st) "typed value needs one argument")
                    | otherwise -> pure 1
              Named -> pure 1
              Complex -> pure 8
              Header -> pure 0
              Assignment -> pure 11
            next <- STE $ \token -> packBuildHandoff (reserve kind n (unpackBuildHandoff (# token, st #)))
            let fill !i NoSlots
                  | i == base = pure ()
                  | otherwise = throwSTE "pending slot count mismatch"
                fill !i (SlotCons slot rest) = do
                  writeByteArray (buffer next) i (slotBits slot)
                  fill (i-1) rest
            fill (base+n) (pendingSlots st)
            slot <- checked (refSlot (WordOffset base))
            let !restored = restore next
                !rooted = case tag of
                  Header -> restored { completedRoots = RootCons (WordOffset base) (completedRoots st) }
                  _ -> restored
            push slot rooted
```

[Complete final STG for this helper](close.stg).
