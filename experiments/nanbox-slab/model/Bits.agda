{-# OPTIONS --safe --without-K #-}
-- Author: Carter Schonwald
module Bits where

open import Agda.Builtin.Nat using (Nat; zero; suc; _+_; _*_)
open import Agda.Builtin.Bool using (Bool; false; true)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma using (Σ; _,_; fst; snd)

cong : {A B : Set} {x y : A} → (f : A → B) → x ≡ y → f x ≡ f y
cong f refl = refl
sym : {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl
trans : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl p = p

infixr 5 _∷_ _++_
data Vec (A : Set) : Nat → Set where
  [] : Vec A zero
  _∷_ : {n : Nat} → A → Vec A n → Vec A (suc n)
Bits : Nat → Set
Bits = Vec Bool
Word = Bits 64

_++_ : {A : Set} {m n : Nat} → Vec A m → Vec A n → Vec A (m + n)
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)
zeros : (n : Nat) → Bits n
zeros zero = []
zeros (suc n) = false ∷ zeros n
Pair : Set → Set → Set
Pair A B = Σ A (λ _ → B)
split : {A : Set} → (m n : Nat) → Vec A (m + n) → Pair (Vec A m) (Vec A n)
split zero n xs = [] , xs
split (suc m) n (x ∷ xs) with split m n xs
... | left , right = (x ∷ left) , right

split-append : {A : Set} {m n : Nat} → (xs : Vec A m) → (ys : Vec A n)
             → split m n (xs ++ ys) ≡ (xs , ys)
split-append [] ys = refl
split-append (x ∷ xs) ys rewrite split-append xs ys = refl
join-split : {A : Set} → (m n : Nat) → (xs : Vec A (m + n))
           → (fst (split m n xs) ++ snd (split m n xs)) ≡ xs
join-split zero n xs = refl
join-split (suc m) n (x ∷ xs) with split m n xs | join-split m n xs
... | left , right | proof = cong (λ ys → x ∷ ys) proof

+-zero : (a : Nat) → a + 0 ≡ a
+-zero zero = refl
+-zero (suc a) = cong suc (+-zero a)
+-assoc : (a b c : Nat) → (a + b) + c ≡ a + (b + c)
+-assoc zero b c = refl
+-assoc (suc a) b c = cong suc (+-assoc a b c)

value : {n : Nat} → Bits n → Nat
value [] = zero
value (false ∷ xs) = 2 * value xs
value (true ∷ xs) = suc (2 * value xs)
