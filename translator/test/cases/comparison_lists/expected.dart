// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueMap, ValueSeq;

bool both(bool left, bool right) => left && right;

bool call(BigInt a, BigInt b, BigInt c) => both((a < b), c > (a + b) * c);

bool plain(BigInt a, BigInt b, BigInt c) => both(a < b, c > a);

bool reversed(BigInt a, BigInt b, BigInt c) => both(c > (a + b) * c, a < b);

bool deeper(BigInt a, BigInt b, BigInt c, bool flag) =>
    both((flag && a < b), flag || c > (a + b) * c);

ValueSeq<bool> elements(BigInt a, BigInt b, BigInt c) =>
    ValueSeq<bool>([(a < b), a == b, c > (a + b) * c]);

(bool, bool) pair(BigInt a, BigInt b, BigInt c, bool flag) =>
    ((a < b), c > (flag ? a : b));

ValueMap<bool, bool> entries(BigInt a, BigInt b, BigInt c) =>
    ValueMap<bool, bool>({true: (a < b), c > (a + b) * c: false});

extension type const Bound._(int _value) implements int {
  /// Creates a [Bound] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 2`.
  factory(int value) {
    if (value >= 0 && value <= 2) {
      return Bound._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 2, 'value');
  }
}

ValueSeq<String> slice(ValueSeq<String> names, BigInt a, BigInt b, BigInt c) {
  final Bound none = Bound._(0);
  final Bound one = Bound._(1);
  if (names.length < 2) {
    return names;
  }
  return names.sublist(
    (a < b ? none : one),
    c > (a + b) * c ? one : Bound._(2),
  );
}
