# dafny_values

The value types that Dart code translated from [Dafny](https://dafny.org) uses.

Dafny compares every value by content. Dart's `List`, `Set` and `Map` compare by identity. Code
that the Dart backend for Dafny generates therefore works with three immutable collections whose
`==` and `hashCode` follow their contents, at any depth of nesting:

| Type | Dafny | What it is |
|---|---|---|
| `ValueSeq<T>` | `seq<T>` | A sequence. Slicing with `sublist` takes constant time. |
| `ValueSet<T>` | `set<T>` | A finite set, with `union`, `intersection`, `difference` and `isSubsetOf`. |
| `ValueMap<K, V>` | `map<K, V>` | A finite map. `m[key]` never returns null; `withEntry` returns an updated map. |

Sets and maps iterate in insertion order, so a program gives the same order on every run and
every platform.

The package also has Euclidean division, which is what Dafny's `/` means and what Dart's `~/` is
not: `(-7).euclideanDiv(2)` is `-4`. There is one extension method for `int` and one for `BigInt`. The getter
`withoutNegativeZero` keeps the zero of a product plain on the web, where `0 * -5` is `-0.0`.

## Exact fractions

`Rational` is an exact fraction of two `BigInt`s. That is what Dafny's `real` is and what a
`double` is not: one third times three is exactly one. Generated code uses `Rational`
wherever the Dafny says `real`. A `newtype` over `real` is still refused.

```dart
final third = Rational(BigInt.one, BigInt.from(3));
third * Rational.fromInt(3) == Rational.fromInt(1); // true
```

- **`Rational.fromDouble(d)` is exact.** It gives the number the double holds, not the decimal it
  was written as: `0.1` becomes `3602879701896397/36028797018963968`. One tenth is
  `Rational(BigInt.one, BigInt.from(10))`. NaN and the infinities throw an `ArgumentError`, and
  negative zero becomes zero.
- **`toDouble()` rounds, once,** to the nearest double, and to the even one of two that are equally
  near. A value too large for a double gives an infinity, and one too close to zero gives a zero.

## Text

`ValueString` holds text as Unicode scalar values, which is what a Dafny string counts. The string
of one emoji has length 1, where a Dart `String` counts UTF-16 code units and gives 2. It is the
type of every string in a library that is translated with `--code-points`. The header of such a
library says `// Strings: code points`.

- `ValueString(text)` converts a Dart `String`. It throws a `FormatException` at a lone surrogate,
  so replace those first when the text can be ill-formed.
- `ValueString.fromCodePoints` takes numbers, and throws an `ArgumentError` for one that is not a
  Unicode scalar value.
- `toString()` gives the Dart `String` back.
- `codePoints` is the `ValueSeq<int>` to iterate. The string itself is not an `Iterable`.
- Its operations are `length`, `[]`, `sublist`, `+`, `contains`, `isPrefixOf` and `isProperPrefixOf`.

It equals only another `ValueString`, never a `String` or a `ValueSeq<int>`.

## Platforms

The package depends on nothing but `dart:core` and runs on the Dart VM and on the web. It needs
Dart 3.13 or later (Flutter 3.47 or later), as generated packages do.

## Cost

No value ever changes. Sequences share storage, and sets and maps share it too.

| Step of a loop | Cost |
|---|---|
| `acc = acc + ValueSeq([x])`, `acc = ValueSeq([x]) + acc` | constant, amortised |
| `rest = rest.sublist(1)` | constant |
| `acc = acc.union(ValueSet([x]))` | a short path through a trie: it does not copy the rest |
| `acc = acc.withEntry(key, value)`, a new key | a short path through a trie: it does not copy the rest |
| `acc = acc.withEntry(key, value)`, a key that is present | linear in `acc`, because the values are copied |

So a loop that builds a sequence, a set or a map one element at a time is not quadratic. Each step
still allocates. Building a large set or map from a Dart collection in one step costs less:
`ValueSet<T>(elements)`, `ValueMap<K, V>(entries)`.

A `ValueString` slices and appends at the cost of a sequence, and each conversion from or to a
`String` is linear.

These still take time linear in the length:

- **Building twice from the same sequence.** The first result shares, every further one copies.
  The same holds for `s.sublist(0, n) + t` when the slice leaves out elements at the end of `s`.
- **Building twice from the same set or map.** Every result after the first copies the order of the
  elements once. The trie is still shared.
- **A union with a large right operand.** `union` costs one path for each element of its right
  operand, so `ValueSet([x]).union(acc)` is linear in `acc`.
- **`intersection`, `difference` and the first use of `keys`.**
- **Every conversion** from and to a Dart collection.

`==` and the first use of `hashCode` read the whole collection. Elements whose `hashCode` is the
same for all are searched one by one.

The three empty constructors are `const`, so an empty collection can be a default value in Dart:
`[ValueSeq<String> rest = const .empty()]`. A value made by one keeps no computed hash or keys,
because both take constant time on it.

Sharing has a price in memory: a sequence, a set or a map keeps the storage alive that it shares,
with the elements that a slice left out or that later collections added. If you keep a short sequence
from a large computation for long, `ValueSeq<T>(short.toList())` gives it storage of its own;
`ValueSet<T>(small.toSet())` and `ValueMap<K, V>(small.toMap())` do the same.

## Using it from hand-written Dart

A verified package shows these types in its signatures, and exports the ones it shows. Convert at
the boundary:

```dart
import 'package:dafny_values/dafny_values.dart';

final names = ValueSeq<String>(['ada', 'grace']); // copies the list
final known = ValueSet<String>({'ada'});
final ages = ValueMap<String, int>({'ada': 36});

names.toList(); // back to a List
known.contains('ada'); // true
ages['ada']; // 36; throws for a missing key, ages.lookup('bob') is null
```

Put only values inside: numbers, `Rational`, strings, booleans, enums, records, the classes a
verified package declares, `ValueString` and these collections. A Dart `List` inside a `ValueSet`
compares by identity, and the set then no longer behaves as the verified code expects.
