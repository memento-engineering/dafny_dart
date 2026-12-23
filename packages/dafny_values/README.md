# dafny_values

The value types that Dart code translated from [Dafny](https://dafny.org) uses.

Dafny compares every value by content. Dart's `List`, `Set` and `Map` compare by identity. Code
that the Dart backend for Dafny generates therefore works with three immutable collections whose
`==` and `hashCode` follow their contents, at any depth of nesting:

| Type | Dafny | What it is |
|---|---|---|
| `ValueSeq<T>` | `seq<T>` | A sequence. Slicing with `sublist` takes constant time. |
| `ValueSet<T>` | `set<T>` | A finite set, with `union`, `intersection`, `difference` and `isSubsetOf`. |
| `ValueMap<K, V>` | `map<K, V>` | A finite map. `m[key]` never returns null; `withEntry` returns an updated copy. |

Sets and maps iterate in insertion order, so a program gives the same order on every run and
every platform.

The package also has Euclidean division, which is what Dafny's `/` means and what Dart's `~/` is
not: `(-7).euclideanDiv(2)` is `-4`. There is one extension method for `int` and one for `BigInt`. The getter
`withoutNegativeZero` keeps the zero of a product plain on the web, where `0 * -5` is `-0.0`.

It depends on nothing but `dart:core` and runs on the Dart VM and on the web. It needs Dart 3.13
or later (Flutter 3.47 or later), as generated packages do.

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

Put only values inside: numbers, strings, booleans, enums, records, the classes a verified package
declares, and these collections. A Dart `List` inside a `ValueSet` compares by identity, and the
set then no longer behaves as the verified code expects.
