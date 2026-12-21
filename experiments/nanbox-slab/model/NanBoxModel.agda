{-# OPTIONS --safe --without-K #-}
-- Author: Carter Schonwald
module NanBoxModel where

open import Agda.Builtin.Nat using (Nat; zero; suc; _+_; _*_)
open import Agda.Builtin.Bool using (Bool; false; true)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma using (Σ; _,_; fst; snd)
open import Agda.Builtin.Maybe using (Maybe; nothing; just)
open import Bits

Word64 = Bits 64
Offset = Bits 48

-- All bit vectors are least-significant-bit first.
record Header : Set where
  constructor header
  field
    kind      : Bits 8
    slotCount : Bits 56
open Header

packHeader : Header → Word64
packHeader (header k n) = k ++ n
unpackHeader : Word64 → Header
unpackHeader w with split 8 56 w
... | k , n = header k n

header-roundtrip : (h : Header) → unpackHeader (packHeader h) ≡ h
header-roundtrip (header k n) rewrite split-append k n = refl
header-word-roundtrip : (w : Word64) → packHeader (unpackHeader w) ≡ w
header-word-roundtrip w with split 8 56 w | join-split 8 56 w
... | k , n | p = p

infixr 6 _&&_ _||_
_&&_ : Bool → Bool → Bool
false && y = false
true && y = y
_||_ : Bool → Bool → Bool
false || y = y
true || y = true
any : {n : Nat} → Bits n → Bool
any [] = false
any (b ∷ bs) = b || any bs
all : {n : Nat} → Bits n → Bool
all [] = true
all (b ∷ bs) = b && all bs
repeat : (n : Nat) → Bool → Bits n
repeat zero b = []
repeat (suc n) b = b ∷ repeat n b

eqBits : {n : Nat} → Bits n → Bits n → Bool
eqBits [] [] = true
eqBits (false ∷ xs) (false ∷ ys) = eqBits xs ys
eqBits (true ∷ xs) (true ∷ ys) = eqBits xs ys
eqBits (false ∷ xs) (true ∷ ys) = false
eqBits (true ∷ xs) (false ∷ ys) = false
eqBits-refl : {n : Nat} → (bs : Bits n) → eqBits bs bs ≡ true
eqBits-refl [] = refl
eqBits-refl (false ∷ bs) = eqBits-refl bs
eqBits-refl (true ∷ bs) = eqBits-refl bs
eqBits-sound : {n : Nat} → (xs ys : Bits n) → eqBits xs ys ≡ true → xs ≡ ys
eqBits-sound [] [] p = refl
eqBits-sound (false ∷ xs) (false ∷ ys) p = cong (false ∷_) (eqBits-sound xs ys p)
eqBits-sound (true ∷ xs) (true ∷ ys) p = cong (true ∷_) (eqBits-sound xs ys p)
eqBits-sound (false ∷ xs) (true ∷ ys) ()
eqBits-sound (true ∷ xs) (false ∷ ys) ()

low : Word64 → Offset
low w = fst (split 48 16 w)
high : Word64 → Bits 16
high w = snd (split 48 16 w)

-- IEEE binary64: exponent bits 52..62 all one and fraction 0..51 nonzero.
nanParts : Offset → Bits 16 → Bool
nanParts p hi with split 4 12 hi
... | fractionHigh , exponentAndSign with split 11 1 exponentAndSign
...   | exponent , sign = all exponent && (any fractionHigh || any p)
isNaN : Word64 → Bool
isNaN w = nanParts (low w) (high w)

record NumericDouble : Set where
  constructor numeric
  field
    bits      : Word64
    not-a-NaN : isNaN bits ≡ false
open NumericDouble

-- Values before encoding. Int64 is a full two's-complement bit pattern.
-- STEP external IDs remain references to a distinct object kind.
data Slot : Set where
  real      : NumericDouble → Slot
  integer   : Word64 → Slot
  reference : Offset → Slot
  missing   : Slot                 -- $
  derived   : Slot                 -- *

-- Decode observations retain all payload bits, but not proof objects.
data Decoded : Set where
  realBits integerBits : Word64 → Decoded
  objectRef : Offset → Decoded
  dollar star invalid : Decoded
meaning : Slot → Decoded
meaning (real d) = realBits (bits d)
meaning (integer i) = integerBits i
meaning (reference p) = objectRef p
meaning missing = dollar
meaning derived = star

data Tag : Set where
  refTag smallIntTag missingTag derivedTag intBoxTag : Tag

-- High 16 bits are respectively 0x7ff9, 0x7ffa, 0x7ffb, 0x7ffc, 0x7ffd.
tagCode : Tag → Bits 3
tagCode refTag      = true  ∷ false ∷ false ∷ []
tagCode smallIntTag = false ∷ true  ∷ false ∷ []
tagCode missingTag  = true  ∷ true  ∷ false ∷ []
tagCode derivedTag  = false ∷ false ∷ true  ∷ []
tagCode intBoxTag   = true  ∷ false ∷ true  ∷ []
prefix : Tag → Bits 16
prefix t = tagCode t ++ (true ∷ (repeat 11 true ++ (false ∷ [])))
tagged : Tag → Offset → Word64
tagged t p = p ++ prefix t

recognize : Bits 16 → Maybe Tag
recognize h with eqBits h (prefix refTag)
... | true = just refTag
... | false with eqBits h (prefix smallIntTag)
...   | true = just smallIntTag
...   | false with eqBits h (prefix missingTag)
...     | true = just missingTag
...     | false with eqBits h (prefix derivedTag)
...       | true = just derivedTag
...       | false with eqBits h (prefix intBoxTag)
...         | true = just intBoxTag
...         | false = nothing
recognize-prefix : (t : Tag) → recognize (prefix t) ≡ just t
recognize-prefix refTag = refl
recognize-prefix smallIntTag = refl
recognize-prefix missingTag = refl
recognize-prefix derivedTag = refl
recognize-prefix intBoxTag = refl

prefix-isNaN : (t : Tag) → (p : Offset) → nanParts p (prefix t) ≡ true
prefix-isNaN refTag p = refl
prefix-isNaN smallIntTag p = refl
prefix-isNaN missingTag p = refl
prefix-isNaN derivedTag p = refl
prefix-isNaN intBoxTag p = refl
tag-isNaN : (t : Tag) → (p : Offset) → isNaN (tagged t p) ≡ true
tag-isNaN t p rewrite split-append p (prefix t) = prefix-isNaN t p

lastBit : {n : Nat} → Bits (suc n) → Bool
lastBit {zero} (b ∷ []) = b
lastBit {suc n} (b ∷ bs) = lastBit bs
signExtend : Offset → Word64
signExtend p = p ++ repeat 16 (lastBit p)
fitsSmall : Word64 → Bool
fitsSmall i = eqBits (signExtend (low i)) i

-- A mathematical word-addressed slab, NOT a proposed runtime map/store.
Heap : Set
Heap = Nat → Word64
eqNat : Nat → Nat → Bool
eqNat zero zero = true
eqNat zero (suc n) = false
eqNat (suc m) zero = false
eqNat (suc m) (suc n) = eqNat m n
eqNat-refl : (n : Nat) → eqNat n n ≡ true
eqNat-refl zero = refl
eqNat-refl (suc n) = eqNat-refl n
eqNat-next : (n : Nat) → eqNat n (suc n) ≡ false
eqNat-next zero = refl
eqNat-next (suc n) = eqNat-next n
write : Heap → Nat → Word64 → Heap
write h a w b with eqNat a b
... | true = w
... | false = h b
read-written : (h : Heap) (a : Nat) (w : Word64) → write h a w a ≡ w
read-written h a w rewrite eqNat-refl a = refl

-- Object kind 5, one raw payload word. Header is exactly 0x0000000000000105.
intKind : Bits 8
intKind = true ∷ false ∷ true ∷ zeros 5
intHeader : Word64
intHeader = packHeader (header intKind (true ∷ zeros 55))
putInt : Heap → Offset → Word64 → Heap
putInt h p i = write (write h (suc (value p)) i) (value p) intHeader
int-header-written : (h : Heap) (p : Offset) (i : Word64)
                   → putInt h p i (value p) ≡ intHeader
int-header-written h p i = read-written (write h (suc (value p)) i) (value p) intHeader
int-payload-written : (h : Heap) (p : Offset) (i : Word64)
                    → putInt h p i (suc (value p)) ≡ i
int-payload-written h p i rewrite eqNat-next (value p)
                                | read-written h (suc (value p)) i = refl

decodeTag : Heap → Tag → Offset → Decoded
decodeTag h refTag p = objectRef p
decodeTag h smallIntTag p = integerBits (signExtend p)
decodeTag h missingTag p with eqBits p (zeros 48)
... | true = dollar
... | false = invalid
decodeTag h derivedTag p with eqBits p (zeros 48)
... | true = star
... | false = invalid
decodeTag h intBoxTag p with eqBits (h (value p)) intHeader
... | true = integerBits (h (suc (value p)))
... | false = invalid
decodeNaN : Heap → Maybe Tag → Offset → Decoded
decodeNaN h nothing p = invalid
decodeNaN h (just t) p = decodeTag h t p
decode : Heap → Word64 → Decoded
decode h w with isNaN w
... | false = realBits w
... | true = decodeNaN h (recognize (high w)) (low w)

decode-tagged : (h : Heap) (t : Tag) (p : Offset)
              → decode h (tagged t p) ≡ decodeTag h t p
decode-tagged h t p rewrite tag-isNaN t p | split-append p (prefix t)
                          | recognize-prefix t = refl
decode-int-box : (h : Heap) (p : Offset) (i : Word64)
  → decode (putInt h p i) (tagged intBoxTag p) ≡ integerBits i
decode-int-box h p i rewrite decode-tagged (putInt h p i) intBoxTag p
                          | int-header-written h p i
                          | eqBits-refl intHeader
                          | int-payload-written h p i = refl

record Encoded : Set where
  constructor encoded
  field
    slotWord   : Word64
    heapAfter  : Heap
    extraWords : Nat
open Encoded
encode : Heap → Offset → Slot → Encoded
encode h fresh (real d) = encoded (bits d) h 0
encode h fresh (reference p) = encoded (tagged refTag p) h 0
encode h fresh missing = encoded (tagged missingTag (zeros 48)) h 0
encode h fresh derived = encoded (tagged derivedTag (zeros 48)) h 0
encode h fresh (integer i) with fitsSmall i
... | true = encoded (tagged smallIntTag (low i)) h 0
... | false = encoded (tagged intBoxTag fresh) (putInt h fresh i) 2

-- Full-width integer bits and non-NaN double bits are preserved exactly.
slot-roundtrip : (h : Heap) (fresh : Offset) (s : Slot)
  → decode (heapAfter (encode h fresh s)) (slotWord (encode h fresh s)) ≡ meaning s
slot-roundtrip h fresh (real d) rewrite not-a-NaN d = refl
slot-roundtrip h fresh (reference p) = decode-tagged h refTag p
slot-roundtrip h fresh missing = decode-tagged h missingTag (zeros 48)
slot-roundtrip h fresh derived = decode-tagged h derivedTag (zeros 48)
slot-roundtrip h fresh (integer i) with fitsSmall i in fits
... | true = trans (decode-tagged h smallIntTag (low i))
                   (cong integerBits (eqBits-sound (signExtend (low i)) i fits))
... | false = decode-int-box h fresh i

-- The scan can count integer escapes with the same small-int predicate.
escapeWords : Slot → Nat
escapeWords (integer i) with fitsSmall i
... | true = 0
... | false = 2
escapeWords (real _) = 0
escapeWords (reference _) = 0
escapeWords missing = 0
escapeWords derived = 0
encoding-occupancy : (h : Heap) (p : Offset) (s : Slot)
                  → extraWords (encode h p s) ≡ escapeWords s
encoding-occupancy h p (integer i) with fitsSmall i
... | true = refl
... | false = refl
encoding-occupancy h p (real _) = refl
encoding-occupancy h p (reference _) = refl
encoding-occupancy h p missing = refl
encoding-occupancy h p derived = refl

-- A physical object is one header word followed by exactly the counted
-- payload words. A raw object's words need not themselves be tagged slots.
record SlabObject : Set where
  constructor slabObject
  field
    objectHeader : Header
    payload : Vec Word64 (value (slotCount objectHeader))
open SlabObject
serializeObject : (o : SlabObject) → Vec Word64 (1 + value (slotCount (objectHeader o)))
serializeObject o = packHeader (objectHeader o) ∷ payload o
intObject : Word64 → SlabObject
intObject i = slabObject (header intKind (true ∷ zeros 55)) (i ∷ [])

-- Mixed syntax trees. Raw objects cover text bytes, external IDs, etc.; their
-- kind determines payload interpretation. Fields are positional, not keyed.
mutual
  data Object : Set where
    node : Bits 8 → Fields → Object
    raw  : Bits 8 → (n : Nat) → Vec Word64 n → Object
  data Fields : Set where
    end   : Fields
    slot  : Slot → Fields → Fields
    child : Object → Fields → Fields
fieldCount : Fields → Nat
fieldCount end = 0
fieldCount (slot _ xs) = suc (fieldCount xs)
fieldCount (child _ xs) = suc (fieldCount xs)
localWords : Fields → Nat
localWords xs = 1 + fieldCount xs
named : Bits 8 → Offset → Fields → Object
named k name args = node k (slot (reference name) args)

-- Header count must equal the actual local payload word count. This is a
-- caller-supplied *proof obligation*, never a truncating Nat-to-word cast.
record CountWitness (n : Nat) : Set where
  field
    countBits : Bits 56
    countMatches : value countBits ≡ n
headerFor : Bits 8 → {n : Nat} → CountWitness n → Header
headerFor k w = header k (CountWitness.countBits w)
header-count-correct : (k : Bits 8) {n : Nat} (w : CountWitness n)
                    → value (slotCount (headerFor k w)) ≡ n
header-count-correct k w = CountWitness.countMatches w
local-header-occupancy : (k : Bits 8) (xs : Fields) (w : CountWitness (fieldCount xs))
  → 1 + value (slotCount (headerFor k w)) ≡ localWords xs
local-header-occupancy k xs w = cong suc (CountWitness.countMatches w)

mutual
  scanWords : Object → Nat
  scanWords (node _ xs) = localWords xs + scanExtras xs
  scanWords (raw _ n _) = 1 + n
  scanExtras : Fields → Nat
  scanExtras end = 0
  scanExtras (slot s xs) = escapeWords s + scanExtras xs
  scanExtras (child obj xs) = scanWords obj + scanExtras xs

-- Reserve the parent FIRST; then boxes/children in field order. There is no
-- return stack or reference store in this mathematical traversal.
mutual
  reserve : Object → Nat → Nat
  reserve (node _ xs) start = reserveExtras xs (start + localWords xs)
  reserve (raw _ n _) start = start + (1 + n)
  reserveExtras : Fields → Nat → Nat
  reserveExtras end start = start
  reserveExtras (slot s xs) start = reserveExtras xs (start + escapeWords s)
  reserveExtras (child obj xs) start = reserveExtras xs (reserve obj start)
mutual
  scan-matches-reservation : (obj : Object) (start : Nat)
                          → reserve obj start ≡ start + scanWords obj
  scan-matches-reservation (node k xs) start =
    trans (extras-match xs (start + localWords xs))
          (+-assoc start (localWords xs) (scanExtras xs))
  scan-matches-reservation (raw k n ws) start = refl
  extras-match : (xs : Fields) (start : Nat)
               → reserveExtras xs start ≡ start + scanExtras xs
  extras-match end start = sym (+-zero start)
  extras-match (slot s xs) start =
    trans (extras-match xs (start + escapeWords s))
          (+-assoc start (escapeWords s) (scanExtras xs))
  extras-match (child obj xs) start rewrite scan-matches-reservation obj start =
    trans (extras-match xs (start + scanWords obj))
          (+-assoc start (scanWords obj) (scanExtras xs))

infix 4 _≤_
data _≤_ : Nat → Nat → Set where
  z≤n : {n : Nat} → zero ≤ n
  s≤s : {m n : Nat} → m ≤ n → suc m ≤ suc n
≤-refl : (n : Nat) → n ≤ n
≤-refl zero = z≤n
≤-refl (suc n) = s≤s (≤-refl n)
≤-plus : (n m : Nat) → n ≤ n + m
≤-plus zero m = z≤n
≤-plus (suc n) m = s≤s (≤-plus n m)

record Occupancy (capacityWords : Nat) : Set where
  constructor occupied
  field
    usedWords : Nat
    inBounds : usedWords ≤ capacityWords
open Occupancy
record Reservation (capacityWords startWords requestedWords : Nat) : Set where
  constructor reserved
  field
    endWords : Nat
    exact : endWords ≡ startWords + requestedWords
    forwardOnly : startWords ≤ endWords
    inBounds : endWords ≤ capacityWords

checkedReservation : {capacity : Nat} → (obj : Object) → (before : Occupancy capacity)
  → usedWords before + scanWords obj ≤ capacity
  → Reservation capacity (usedWords before) (scanWords obj)
checkedReservation obj before fits =
  reserved (usedWords before + scanWords obj) refl (≤-plus (usedWords before) (scanWords obj)) fits

-- Exact frontier of the *separate reservation traversal*, not just an
-- arithmetic reservation record constructed from the requested size.
reservation-frontier : {capacity : Nat} (obj : Object) (before : Occupancy capacity)
  (fits : usedWords before + scanWords obj ≤ capacity)
  → Reservation.endWords (checkedReservation obj before fits) ≡ reserve obj (usedWords before)
reservation-frontier obj before fits = sym (scan-matches-reservation obj (usedWords before))

Aligned8 : Nat → Set
Aligned8 bytes = Σ Nat (λ wordOffset → bytes ≡ 8 * wordOffset)
reservation-aligned : (obj : Object) (start : Nat) → Aligned8 (8 * reserve obj start)
reservation-aligned obj start = reserve obj start , refl
scan-matches-reservation-bytes : (obj : Object) (start : Nat)
  → 8 * reserve obj start ≡ 8 * (start + scanWords obj)
scan-matches-reservation-bytes obj start = cong (8 *_) (scan-matches-reservation obj start)

-- Fresh placement ties the bounded reference payload to the bump frontier.
-- The representation cannot silently truncate an address or overwrite old data.
record FreshBox {capacity : Nat} (before : Occupancy capacity) : Set where
  field
    offset : Offset
    atFrontier : value offset ≡ usedWords before
    room : usedWords before + 2 ≤ capacity

putInt-preserves-other : (h : Heap) (p : Offset) (i : Word64) (a : Nat)
  → eqNat (value p) a ≡ false → eqNat (suc (value p)) a ≡ false
  → putInt h p i a ≡ h a
putInt-preserves-other h p i a notHeader notPayload
  rewrite notHeader | notPayload = refl

data Empty : Set where
false-not-true : false ≡ true → Empty
false-not-true ()
numeric-never-tagged : (d : NumericDouble) (t : Tag) (p : Offset)
  → bits d ≡ tagged t p → Empty
numeric-never-tagged d t p same = false-not-true
  (trans (sym (not-a-NaN d)) (trans (cong isNaN same) (tag-isNaN t p)))

-- Concrete boundary cases exercise the actual encoding/size functions.
zeroDouble : NumericDouble
zeroDouble = numeric (zeros 64) refl
minusZero : NumericDouble
minusZero = numeric (zeros 63 ++ (true ∷ [])) refl
maxSmall : Word64
maxSmall = repeat 47 true ++ zeros 17
minSmall : Word64
minSmall = zeros 47 ++ repeat 17 true
firstPositiveEscape : Word64
firstPositiveEscape = zeros 47 ++ (true ∷ zeros 16)
maxInt64 : Word64
maxInt64 = repeat 63 true ++ (false ∷ [])
minInt64 : Word64
minInt64 = zeros 63 ++ (true ∷ [])
max-small-inline : escapeWords (integer maxSmall) ≡ 0
max-small-inline = refl
min-small-inline : escapeWords (integer minSmall) ≡ 0
min-small-inline = refl
positive-escape : escapeWords (integer firstPositiveEscape) ≡ 2
positive-escape = refl
max-int-escapes : escapeWords (integer maxInt64) ≡ 2
max-int-escapes = refl
min-int-escapes : escapeWords (integer minInt64) ≡ 2
min-int-escapes = refl

mixed : Object
mixed = named (zeros 8) (zeros 48)
  (slot (real zeroDouble)
  (slot (integer maxInt64)
  (slot missing
  (child (node (zeros 8) (slot derived end)) end))))
mixed-size : scanWords mixed ≡ 10
mixed-size = refl
references : Nat → Fields
references zero = end
references (suc n) = slot (reference (zeros 48)) (references n)
long-size : scanWords (node (zeros 8) (references 1000)) ≡ 1001
long-size = refl

firstNegativeEscape : Word64
firstNegativeEscape = repeat 47 true ++ (false ∷ repeat 16 true)
negative-escape : escapeWords (integer firstNegativeEscape) ≡ 2
negative-escape = refl
minus-one-inline : escapeWords (integer (repeat 64 true)) ≡ 0
minus-one-inline = refl
positiveInfinity : NumericDouble
positiveInfinity = numeric (zeros 52 ++ (repeat 11 true ++ (false ∷ []))) refl
-- Infinity belongs to the non-NaN bit domain, not to the STEP literal grammar.
-- Decimal conversion, overflow policy, and lexical roundtrip are out of scope.

max-payload : Offset
max-payload = repeat 48 true
all-tags-at-max-payload : (t : Tag) → isNaN (tagged t max-payload) ≡ true
all-tags-at-max-payload t = tag-isNaN t max-payload

header-example : value intHeader ≡ 261
header-example = refl
mixed-reserved : reserve mixed 7 ≡ 17
mixed-reserved = refl
empty-object-size : scanWords (node (zeros 8) end) ≡ 1
empty-object-size = refl
external-step-id : Word64 → Object
external-step-id id = raw (false ∷ true ∷ true ∷ zeros 5) 1 (id ∷ [])
external-id-size : (id : Word64) → scanWords (external-step-id id) ≡ 2
external-id-size id = refl

-- A second traversal reserves the same parent, then visits arguments in the
-- opposite order. The scanner's total remains valid for the reverse builder.
+-suc-right : (a b : Nat) → a + suc b ≡ suc (a + b)
+-suc-right zero b = refl
+-suc-right (suc a) b = cong suc (+-suc-right a b)
+-comm : (a b : Nat) → a + b ≡ b + a
+-comm zero b = sym (+-zero b)
+-comm (suc a) b = trans (cong suc (+-comm a b)) (sym (+-suc-right b a))

mutual
  reserveReverse : Object → Nat → Nat
  reserveReverse (node _ xs) start = reserveReverseExtras xs (start + localWords xs)
  reserveReverse (raw _ n _) start = start + (1 + n)
  reserveReverseExtras : Fields → Nat → Nat
  reserveReverseExtras end start = start
  reserveReverseExtras (slot s xs) start = reserveReverseExtras xs start + escapeWords s
  reserveReverseExtras (child obj xs) start = reserveReverse obj (reserveReverseExtras xs start)
mutual
  reverse-scan-matches-reservation : (obj : Object) (start : Nat)
    → reserveReverse obj start ≡ start + scanWords obj
  reverse-scan-matches-reservation (node k xs) start =
    trans (reverse-extras-match xs (start + localWords xs))
          (+-assoc start (localWords xs) (scanExtras xs))
  reverse-scan-matches-reservation (raw k n ws) start = refl
  reverse-extras-match : (xs : Fields) (start : Nat)
    → reserveReverseExtras xs start ≡ start + scanExtras xs
  reverse-extras-match end start = sym (+-zero start)
  reverse-extras-match (slot s xs) start =
    trans (cong (_+ escapeWords s) (reverse-extras-match xs start))
      (trans (+-assoc start (scanExtras xs) (escapeWords s))
        (cong (start +_) (+-comm (scanExtras xs) (escapeWords s))))
  reverse-extras-match (child obj xs) start =
    trans (reverse-scan-matches-reservation obj (reserveReverseExtras xs start))
      (trans (cong (_+ scanWords obj) (reverse-extras-match xs start))
        (trans (+-assoc start (scanExtras xs) (scanWords obj))
          (cong (start +_) (+-comm (scanExtras xs) (scanWords obj)))))
reverse-same-occupancy : (obj : Object) (start : Nat)
  → reserveReverse obj start ≡ reserve obj start
reverse-same-occupancy obj start = trans (reverse-scan-matches-reservation obj start)
                                       (sym (scan-matches-reservation obj start))
