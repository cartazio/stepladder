# Actual direct-field helper definitions

Author: Carter Schonwald

## box

```haskell
box :: Word8 -> Word64 -> BuildHandoff# s -> BuildHandoff# s
box kind payload handoff@(# _, _, _, _, base, _, _, _, _, _ #) =
  case reserve kind 1 handoff of
    (# token, position, count, arena, frontier, pending, slots, stack, roots, sections #) ->
      let action = do
            writeByteArray (MutableByteArray arena) (I# base + 1) payload
            checked (if kind == 5 then intBoxSlot (WordOffset (I# base)) else refSlot (WordOffset (I# base)))
      in case unSTE action token of
        (# writtenToken, slot #) ->
          let !nextSlots = SlotCons slot slots
          in (# writtenToken, position, count, arena, frontier, pending +# 1#, nextSlots, stack, roots, sections #)
```

[Complete STG](box.stg).

## atom

```haskell
atom :: Ptr Word8 -> Word8 -> Int -> Int -> BuildHandoff# s -> BuildHandoff# s
atom src kind start end (# token, position, count, arena, base, pending, slots, stack, roots, sections #) =
  let !len = end-start
      prepare = do
        when (len < 0 || len > maxBound-7) (throwSTE "atom size overflow")
        checked (packHeader kind len)
      !wordsNeeded = (len+7) `quot` 8
      !dst = 8*(I# base+1)
  in case unSTE prepare token of
    (# headerToken, header #) ->
      case unSTE (advance (I# base) (wordsNeeded+1)) headerToken of
        (# extentToken, endOffset@(I# frontier) #) ->
          case ensure endOffset (# extentToken, position, count, arena, base, pending, slots, stack, roots, sections #) of
            (# capacityToken, nextPosition, nextCount, nextArena, _, nextPending, nextSlots, nextStack, nextRoots, nextSections #) ->
              let action = do
                    writeByteArray (MutableByteArray nextArena) (I# base) header
                    copyPtrToMutableByteArray (MutableByteArray nextArena) dst (plusPtr src start :: Ptr Word8) len
                    setByteArray (MutableByteArray nextArena) (dst+len) (8*wordsNeeded-len) (0 :: Word8)
                    checked (refSlot (WordOffset (I# base)))
              in case unSTE action capacityToken of
                (# writtenToken, slot #) ->
                  let !pushedSlots = SlotCons slot nextSlots
                  in (# writtenToken, nextPosition, nextCount, nextArena, frontier, nextPending +# 1#, pushedSlots, nextStack, nextRoots, nextSections #)
```

[Complete STG](atom.stg).

## close

```haskell
close :: BuildHandoff# s -> BuildHandoff# s
close (# token, position, entities, arena, base, pending, slots, stack, roots, sections #) =
  case stack of
    NoFrames -> case unSTE (throwSTE "empty grammar stack") token of {}
    FrameCons tag (I# oldCount) oldSlots mark parents ->
      case tag of
        Section -> case slots of
          SlotCons parameters NoSlots ->
            let !nextRoots = case asRef parameters of
                  Just coordinate -> RootCons coordinate roots
                  Nothing -> roots
                !nextSections = SectionInfo parameters (I# entities - mark) sections
            in (# token, position, entities, arena, base, oldCount, oldSlots, parents, nextRoots, nextSections #)
          _ -> case unSTE (throwSTE "expected DATA parameters only on section stack") token of {}
        Exchange -> case slots of
          SlotCons header NoSlots ->
            let !nextSlots = SlotCons header oldSlots
            in (# token, position, entities, arena, base, oldCount +# 1#, nextSlots, parents, roots, sections #)
          _ -> case unSTE (throwSTE "expected completed HEADER") token of {}
        _ ->
          let kind = case tag of
                Aggregate -> pure 0
                Typed | I# pending /= 2 -> throwSTE (problem (I# position) "typed value needs one argument")
                      | otherwise -> pure 1
                Named -> pure 1
                Complex -> pure 8
                Header -> pure 0
                Assignment -> pure 11
          in case unSTE kind token of
            (# kindToken, objectKind #) ->
              case reserve objectKind (I# pending) (# kindToken, position, entities, arena, base, pending, slots, stack, roots, sections #) of
                (# reservedToken, nextPosition, nextEntities, nextArena, frontier, _, _, _, _, _ #) ->
                  let fill !i NoSlots
                        | i == I# base = pure ()
                        | otherwise = throwSTE "pending slot count mismatch"
                      fill !i (SlotCons slot rest) = do
                        writeByteArray (MutableByteArray nextArena) i (slotBits slot)
                        fill (i-1) rest
                      finish = do
                        fill (I# base + I# pending) slots
                        checked (refSlot (WordOffset (I# base)))
                  in case unSTE finish reservedToken of
                    (# finishedToken, slot #) ->
                      let !nextRoots = case tag of
                            Header -> RootCons (WordOffset (I# base)) roots
                            _ -> roots
                          !nextSlots = SlotCons slot oldSlots
                      in (# finishedToken, nextPosition, nextEntities, nextArena, frontier, oldCount +# 1#, nextSlots, parents, nextRoots, sections #)
```

[Complete STG](close.stg).

## ensure

```haskell
ensure :: Int -> BuildHandoff# s -> BuildHandoff# s
ensure !needed (# token, position, count, arena, frontier, pending, slots, stack, roots, sections #) =
  case unSTE action token of
    (# nextToken, MutableByteArray nextArena #) ->
      (# nextToken, position, count, nextArena, frontier, pending, slots, stack, roots, sections #)
  where
    action = do
      capacityBytes <- getSizeofMutableByteArray (MutableByteArray arena)
      let !capacity = capacityBytes `quot` 8
      when (needed < 0 || needed > maxBound `quot` 8) (throwSTE "arena size overflow")
      if needed <= capacity then pure (MutableByteArray arena) else do
        let grow !n
              | n >= needed = pure n
              | n > maxBound `quot` 16 = throwSTE "arena doubling overflow"
              | otherwise = grow (n*2)
        size <- grow capacity
        new <- newByteArray (8*size)
        copyMutableByteArray new 0 (MutableByteArray arena) 0 (8 * I# frontier)
        pure new
```

[Complete STG](ensure.stg).

## reserve

```haskell
reserve :: Word8 -> Int -> BuildHandoff# s -> BuildHandoff# s
reserve kind count (# token, position, entities, arena, base, pending, slots, stack, roots, sections #) =
  case unSTE (checked (packHeader kind count)) token of
    (# headerToken, header #) ->
      case unSTE (advance (I# base) (count+1)) headerToken of
        (# extentToken, end@(I# frontier) #) ->
          case ensure end (# extentToken, position, entities, arena, base, pending, slots, stack, roots, sections #) of
            (# capacityToken, nextPosition, nextEntities, nextArena, _, nextPending, nextSlots, nextStack, nextRoots, nextSections #) ->
              case unSTE (writeByteArray (MutableByteArray nextArena) (I# base) header) capacityToken of
                (# writtenToken, () #) ->
                  (# writtenToken, nextPosition, nextEntities, nextArena, frontier, nextPending, nextSlots, nextStack, nextRoots, nextSections #)
```

[Complete STG](reserve.stg).
