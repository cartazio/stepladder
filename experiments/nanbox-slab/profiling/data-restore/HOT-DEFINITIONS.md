# Source definitions at the hot parser sites

Author: Carter Schonwald

Frozen source, not rewritten pseudocode. See VARIANTS.md for exact source commits.

## original

```haskell
tokenEnd :: B.ByteString -> BuildState s -> STE String s Int
tokenEnd src st
  | start == size = throwSTE (problem start "unexpected end of input")
  | c == 39 || c == 34 = case quoted src size c start (start+1) of
      (# err | #) -> throwSTE (show err)
      (# | j #) -> pure (I# j)
  | stop == start = throwSTE (problem start "expected token")
  | otherwise = pure stop
  where
    start = cursor st
    size = B.length src
    c = B.index src start
    stop = plain start start
    plain !i !end
      | i == size = end
      | physical b = plain (i+1) end
      | b == 32 || b == 47 || b == 92 || b == 40 || b == 41 || b == 44 ||
        b == 59 || b == 61 = end
      | otherwise = plain (i+1) (i+1)
      where b = B.index src i

logical :: B.ByteString -> Int -> Int -> B.ByteString
logical src start end =
  let raw = B.take (end-start) (B.drop start src)
  in if B.any physical raw then B.filter (not . physical) raw else raw
```

```haskell
ensure :: Int -> BuildState s -> STE String s (BuildState s)
ensure !needed st = do
  capacityBytes <- getSizeofMutableByteArray (buffer st)
  let !capacity = capacityBytes `quot` 8
  when (needed < 0 || needed > maxBound `quot` 8) (throwSTE "arena size overflow")
  if needed <= capacity then pure st else do
    let grow !n
          | n >= needed = pure n
          | n > maxBound `quot` 16 = throwSTE "arena doubling overflow"
          | otherwise = grow (n*2)
    size <- grow capacity
    new <- newByteArray (8*size)
    copyMutableByteArray new 0 (buffer st) 0 (8 * wordFrontier st)
    let !depth = stackDepth st
    copyMutableByteArray new (8*(size-depth)) (buffer st) (8*(capacity-depth)) (8*depth)
    pure $! st { buffer = new }
```

## strict-table

```haskell
tokenEnd :: B.ByteString -> BuildState s -> STE String s Int
tokenEnd src st
  | start == size = throwSTE (problem start "unexpected end of input")
  | c == 39 || c == 34 = case quoted src size c start (start+1) of
      (# err | #) -> throwSTE (show err)
      (# | j #) -> pure (I# j)
  | stop == start = throwSTE (problem start "expected token")
  | otherwise = pure stop
  where
    start = cursor st
    size = B.length src
    c = B.index src start
    stop = plain start start
    plain !i !end
      | i == size = end
      | isLineBreak b = plain (i+1) end
      | isTokenDelimiter b = end
      | otherwise = plain (i+1) (i+1)
      where b = B.index src i

-- A raw view of the original span: no rescan, filtering, or copying.
rawTokenSlice :: B.ByteString -> Int -> Int -> B.ByteString
rawTokenSlice src start end =
  B.take (end - start) (B.drop start src)
```

```haskell
ensure :: Int -> BuildState s -> STE String s (BuildState s)
ensure !needed st = do
  capacityBytes <- getSizeofMutableByteArray (buffer st)
  let !capacity = capacityBytes `quot` 8
  when (needed < 0 || needed > maxBound `quot` 8) (throwSTE "arena size overflow")
  if needed <= capacity then pure st else do
    let grow !n
          | n >= needed = pure n
          | n > maxBound `quot` 16 = throwSTE "arena doubling overflow"
          | otherwise = grow (n*2)
    size <- grow capacity
    new <- newByteArray (8*size)
    copyMutableByteArray new 0 (buffer st) 0 (8 * wordFrontier st)
    pure $! st { buffer = new }
```

## strict-arithmetic

```haskell
tokenEnd :: B.ByteString -> BuildState s -> STE String s Int
tokenEnd src st
  | start == size = throwSTE (problem start "unexpected end of input")
  | c == 39 || c == 34 = case quoted src size c start (start+1) of
      (# err | #) -> throwSTE (show err)
      (# | j #) -> pure (I# j)
  | stop == start = throwSTE (problem start "expected token")
  | otherwise = pure stop
  where
    start = cursor st
    size = B.length src
    c = B.index src start
    stop = plain start start
    plain !i !end
      | i == size = end
      | isLineBreak b = plain (i+1) end
      | isTokenDelimiter b = end
      | otherwise = plain (i+1) (i+1)
      where b = B.index src i

-- A raw view of the original span: no rescan, filtering, or copying.
rawTokenSlice :: B.ByteString -> Int -> Int -> B.ByteString
rawTokenSlice src start end =
  B.take (end - start) (B.drop start src)
```

```haskell
ensure :: Int -> BuildState s -> STE String s (BuildState s)
ensure !needed st = do
  capacityBytes <- getSizeofMutableByteArray (buffer st)
  let !capacity = capacityBytes `quot` 8
  when (needed < 0 || needed > maxBound `quot` 8) (throwSTE "arena size overflow")
  if needed <= capacity then pure st else do
    let grow !n
          | n >= needed = pure n
          | n > maxBound `quot` 16 = throwSTE "arena doubling overflow"
          | otherwise = grow (n*2)
    size <- grow capacity
    new <- newByteArray (8*size)
    copyMutableByteArray new 0 (buffer st) 0 (8 * wordFrontier st)
    pure $! st { buffer = new }
```

## strict-unboxed

```haskell
type BuildHandoff# s =
  (# State# s, Int#, Int#, MutableByteArray# s, Int#, Int#
   , Slots, Frames #)

unpackBuildHandoff :: (# State# s, BuildState s #) -> BuildHandoff# s
unpackBuildHandoff (# token, BuildState
  { cursor = I# position, entities = I# count
  , buffer = MutableByteArray arena, wordFrontier = I# frontier
  , pendingCount = I# pending, pendingSlots = slots, frames = stack } #) =
  (# token, position, count, arena, frontier, pending, slots, stack #)

packBuildHandoff :: BuildHandoff# s -> (# State# s, BuildState s #)
packBuildHandoff (# token, position, count, arena, frontier, pending, slots, stack #) =
  (# token, BuildState
    { cursor = I# position, entities = I# count
    , buffer = MutableByteArray arena, wordFrontier = I# frontier
    , pendingCount = I# pending, pendingSlots = slots, frames = stack } #)
```

```haskell
tokenEnd :: B.ByteString -> BuildState s -> STE String s Int
tokenEnd src st
  | start == size = throwSTE (problem start "unexpected end of input")
  | c == 39 || c == 34 = case quoted src size c start (start+1) of
      (# err | #) -> throwSTE (show err)
      (# | j #) -> pure (I# j)
  | stop == start = throwSTE (problem start "expected token")
  | otherwise = pure stop
  where
    start = cursor st
    size = B.length src
    c = B.index src start
    stop = plain start start
    plain !i !end
      | i == size = end
      | isLineBreak b = plain (i+1) end
      | isTokenDelimiter b = end
      | otherwise = plain (i+1) (i+1)
      where b = B.index src i

-- A raw view of the original span: no rescan, filtering, or copying.
rawTokenSlice :: B.ByteString -> Int -> Int -> B.ByteString
rawTokenSlice src start end =
  B.take (end - start) (B.drop start src)
```

```haskell
ensure :: Int -> BuildHandoff# s -> BuildHandoff# s
ensure !needed (# token, position, count, arena, frontier, pending, slots, stack #) =
  case unSTE action token of
    (# nextToken, MutableByteArray nextArena #) ->
      (# nextToken, position, count, nextArena, frontier, pending, slots, stack #)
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

## packed-arithmetic

```haskell
tokenEnd :: B.ByteString -> BuildState s -> STE String s Int
tokenEnd src st
  | start == size = throwSTE (problem start "unexpected end of input")
  | c == 39 || c == 34 = case quoted src size c start (start+1) of
      (# err | #) -> throwSTE (show err)
      (# | j #) -> pure (I# j)
  | stop == start = throwSTE (problem start "expected token")
  | otherwise = pure stop
  where
    start = cursor st
    size = B.length src
    c = B.index src start
    stop = plain start start
    plain !i !end
      | i == size = end
      | isLineBreak b = plain (i+1) end
      | isTokenDelimiter b = end
      | otherwise = plain (i+1) (i+1)
      where b = B.index src i

-- A raw view of the original span: no rescan, filtering, or copying.
rawTokenSlice :: B.ByteString -> Int -> Int -> B.ByteString
rawTokenSlice src start end =
  B.take (end - start) (B.drop start src)
```

```haskell
ensure :: Int -> BuildState s -> STE String s (BuildState s)
ensure !needed st = do
  capacityBytes <- getSizeofMutableByteArray (buffer st)
  let !capacity = capacityBytes `quot` 8
  when (needed < 0 || needed > maxBound `quot` 8) (throwSTE "arena size overflow")
  if needed <= capacity then pure st else do
    let grow !n
          | n >= needed = pure n
          | n > maxBound `quot` 16 = throwSTE "arena doubling overflow"
          | otherwise = grow (n*2)
    size <- grow capacity
    new <- newByteArray (8*size)
    copyMutableByteArray new 0 (buffer st) 0 (8 * wordFrontier st)
    let !depth = stackDepth st
    copyMutableByteArray new (8*(size-depth)) (buffer st) (8*(capacity-depth)) (8*depth)
    pure $! st { buffer = new }
```
