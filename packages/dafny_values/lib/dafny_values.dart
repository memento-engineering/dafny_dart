/// The value types that Dart code translated from Dafny uses.
///
/// Dafny compares every value by content. Dart's [List], [Set] and [Map]
/// compare by identity, so translated code uses [ValueSeq], [ValueSet] and
/// [ValueMap] instead: immutable collections whose `==` and `hashCode` follow
/// their contents, at any depth of nesting.
///
/// [ValueString] holds text as Unicode scalar values, which is what a Dafny
/// string counts. A Dart [String] counts UTF-16 code units.
///
/// Dafny's integer division is Euclidean and Dart's `~/` truncates, so
/// translated code divides with [EuclideanInt.euclideanDiv] and
/// [EuclideanBigInt.euclideanDiv]. A product of native integers that can be zero
/// goes through [NegativeZeroInt.withoutNegativeZero], for JavaScript's sake.
///
/// Dafny's `real` is an exact number and a [double] is not. [Rational] is the
/// exact fraction that can hold one.
///
/// The library uses only `dart:core`. It runs unchanged on the Dart VM and
/// when compiled to JavaScript or WebAssembly.
library;

export 'src/euclidean.dart';
export 'src/rational.dart';
export 'src/value_map.dart';
export 'src/value_seq.dart';
export 'src/value_set.dart';
export 'src/value_string.dart';
