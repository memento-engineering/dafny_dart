// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

extension type const Rate._(int _value) implements int {
  /// Creates a [Rate] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `-100 <= value <= 100`.
  factory(int value) {
    if (value >= -100 && value <= 100) {
      return Rate._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, -100, 100, 'value');
  }
}

extension type const Count._(int _value) implements int {
  /// Creates a [Count] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 1000`.
  factory(int value) {
    if (value >= 0 && value <= 1000) {
      return Count._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 1000, 'value');
  }
}

Rate negate(Rate rate) => Rate._(0 - rate);

Rate negateZero() => Rate._(0 - 0);

Rate product(Rate a, Rate b) => -10 <= a && a <= 10 && (-10 <= b && b <= 10)
    ? Rate._((a * b).withoutNegativeZero)
    : Rate._(0);

Rate lessNothing(Rate a, Rate b) => -10 <= a && a <= 10 && (-10 <= b && b <= 10)
    ? Rate._((a * b - 0).withoutNegativeZero)
    : Rate._(0);

Rate oneMore(Rate a, Rate b) =>
    -9 <= a && a <= 9 && (-9 <= b && b <= 9) ? Rate._(a * b + 1) : Rate._(0);

Rate doubled(Rate a) => -50 <= a && a <= 50 ? Rate._(2 * a) : Rate._(0);

Count area(Count a, Count b) =>
    a <= 30 && b <= 30 ? Count._(a * b) : Count._(0);

Count converted(Rate a, Rate b) => -10 <= a && a <= 10 && b == 0
    ? Count._((a * b).withoutNegativeZero)
    : Count._(1);

ValueSeq<Rate> listed(Rate a, Rate b) =>
    -10 <= a && a <= 10 && (-10 <= b && b <= 10)
    ? ValueSeq<Rate>([
        Rate._(0 - a),
        Rate._((a * b).withoutNegativeZero),
        Rate._(((0 - a) * b).withoutNegativeZero),
      ])
    : .empty();
