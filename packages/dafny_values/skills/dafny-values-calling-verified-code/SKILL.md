---
name: dafny-values-calling-verified-code
description: >-
  Use when writing Dart that calls code generated from Dafny by dafny_dart - any file ending in
  .g.dart whose header says "Translator: dafny_dart", or any API that takes or returns ValueSeq,
  ValueSet, ValueMap, ValueString or Rational. Covers converting collections and text, exact
  fractions and doubles, equality, reading results, and why generated files are never edited.
---

# Calling verified code from Dart

Some packages hold logic that was proven in Dafny and translated to Dart by dafny_dart. You can
tell by the header of the generated file:

```dart
// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: histories.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
```

A package that holds generated code needs Dart 3.13 or later (Flutter 3.47 or later), and so does
every app that depends on it. If `pub get` or the analyzer rejects it, raise the app's SDK; do not
edit the generated file.

The proof covers the generated code. It does not cover the Dart you write around it, so follow
these rules to keep what was proven true.

## Never edit a generated file

A change to a `.g.dart` file is unproven, and the package's CI regenerates the file and fails
on any difference. To change behaviour, change the `.dfy` source the header names and translate
again, or ask whoever owns the package. If the generated code looks wrong, report it; do not
patch it.

## Collections are values

Dafny compares collections by content, and Dart's `List`, `Set` and `Map` compare by identity.
Generated code therefore uses three immutable types from `package:dafny_values`.

| Dafny | Dart | From Dart | Back to Dart |
|---|---|---|---|
| `seq<T>` | `ValueSeq<T>` | `ValueSeq<T>(list)` | `.toList()` |
| `set<T>` | `ValueSet<T>` | `ValueSet<T>(iterable)` | `.toSet()` |
| `map<K, V>` | `ValueMap<K, V>` | `ValueMap<K, V>(map)` | `.toMap()` |

```dart
import 'package:dafny_values/dafny_values.dart';

final names = ValueSeq<String>(['ada', 'grace']);
final result = headOr(names, 'nobody');
```

A verified package also exports the runtime types that its own signatures use, `Rational` among
them, so importing the package is often enough. Depend on `dafny_values` yourself for anything else from it.

- **Convert once, at the boundary.** Build the value types where your data enters the verified
  code and convert back where it leaves. Each conversion copies.
- **Put only values inside them.** Numbers, `Rational`, strings, booleans, enums, records,
  generated classes, `ValueString` and these three types compare by content. A Dart `List`, `Set`,
  `Map` or an ordinary class inside a `ValueSet` or as a `ValueMap` key compares by identity and
  silently breaks the equality the proof relies on. Wrap inner lists too:
  `ValueSeq<ValueSeq<int>>`.
- **Write the type arguments the signature names.** Pass `ValueSeq<Option<int>>` where the
  signature says so, not a `ValueSeq<Some<int>>`. Dart accepts the narrower type statically and
  can then fail at run time.
- **A `ValueSeq` and a `ValueSet` are iterable**, so `for`, `map`, `where` and spreads work. A
  `ValueMap` offers `keys`, `values` and `entries`. All three iterate in insertion order.
- **`m[k]` throws for a missing key.** It does not return null. Use `m.lookup(k)` for a nullable
  result, or `m.containsKey(k)` first.

### Text as ValueString

A signature that shows `ValueString` comes from a library translated with `--code-points`, which
writes every string as Unicode scalar values. Its header says `// Strings: code points`.

- **Convert once, at the boundary.** Use `ValueString(text)` on the way in and `.toString()` on
  the way out.
- **The conversion throws a `FormatException` at a lone surrogate.** Check or repair text from
  outside before you convert it.
- **Indexes and lengths count scalar values.** One emoji is one element here and two code units in
  a Dart `String`, so never use an index of the one as an offset into the other.
- **Compare it with another `ValueString`.** `==` with a `String` is always false.

## Exact fractions

`Rational` is an exact fraction of two `BigInt`s, which is what Dafny's `real` is and a `double` is
not. Generated code uses it wherever the Dafny says `real`. A `newtype` over `real` is still refused.

- **Do not compute in `double` and convert afterwards.** The rounding has then already happened.
  Convert each input once, at the boundary, and compute with `Rational`.
- **`Rational.fromDouble(d)` is exact, so it keeps what the double holds.** `0.1` becomes
  `3602879701896397/36028797018963968`, not one tenth. Write a decimal as a fraction:
  `Rational(BigInt.one, BigInt.from(10))`.
- **Check a double that may not be finite first.** NaN and the infinities throw an
  `ArgumentError`. Negative zero becomes zero.
- **Expect `toDouble()` to lose what a double cannot hold.** It rounds once, to the nearest double,
  with ties to even. A value too large gives an infinity, and one too close to zero gives a zero.
  Use it for the last step, such as display, and never to compare two fractions.

## Generated classes

- Construct values with their `const` constructors. Arguments are positional, in the order of the
  fields, unless the signature says otherwise: a field the Dafny marks `nameonly` is a named
  parameter, and a field or function parameter with a default value is optional. Read the
  signature; do not guess names.
- A Dafny datatype is an immutable class with `==`, `hashCode` and `toString` by content. Two
  values with the same contents are equal.
- A datatype with several constructors is a `sealed` class with one subclass each. Read it with
  a `switch`, which Dart checks for completeness. A datatype whose constructors all have no
  fields is an `enum`.

  ```dart
  final label = switch (status) {
    Accepted() => 'accepted',
    Rejected() => 'rejected',
    Superseded(:final successor) => 'superseded by ${successor.text}',
  };
  ```

- Failures are values, not exceptions. A function that can fail returns a result type; handle
  every case in a `switch`. Do not wrap calls in `try`.
- A bounded integer type, such as `Cents`, is an `int` at run time. Make one with its
  constructor, `Cents(250)`, which throws a `RangeError` outside the range. Never cast an `int`
  to the type with `as`: that skips the check the proof depends on.

## What the functions promise

- Every public function answers for every argument. There is no precondition to satisfy and no
  argument that is "not allowed".
- Names with a leading underscore are helpers that only proven code may call. If you need one,
  the package's Dafny source has to export it.
- The doc comment on a function comes from the Dafny source. The rules that were proven are
  listed in that source as lemmas; read them to learn what you can rely on.

## Cost

- Many recursive Dafny functions become loops in Dart and take input of any length. A function
  that still calls itself can overflow the stack on a large input, and its doc comment says so:
  `Recursive: a large input can overflow the stack.` A function that calls such a function does
  not repeat the note, and functions that call each other have none.
- `+` on sequences, `union` with a few new elements and `withEntry` of a new key are all cheap in a
  loop that adds to its own last result: each step does not copy the rest. Replacing the value under
  a key with `withEntry` is linear in the size of the map.
- A plain Dafny `int` is a Dart `BigInt`. Convert with `BigInt.from(n)` and `.toInt()`.

Keep the adapter between your own types and the generated ones in one place, and test that
adapter. Do not write tests for what the package has already proven.
