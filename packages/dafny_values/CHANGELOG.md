## 0.1.1

The first release: the value types that Dart code translated from Dafny uses.

- `ValueSeq`, `ValueSet` and `ValueMap`: immutable collections whose `==` and `hashCode` follow
  their contents, at any depth of nesting. Sets and maps iterate in insertion order.
- A sequence shares its storage, so appending or taking off one element at a time is linear over a
  whole loop.
- `euclideanDiv` for `int` and `BigInt`, which is what Dafny's `/` means, and `withoutNegativeZero`
  for products on the web.
- Requires Dart 3.13. Depends on nothing but `dart:core`, and runs on the Dart VM and on the web.
