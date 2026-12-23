// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

/// An amount in cents.
extension type const Cents._(int _value) implements int {
  /// Creates a [Cents] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `-9_007_199_254_740_991 <= value <= 9_007_199_254_740_991`.
  factory(int value) {
    if (value >= -9_007_199_254_740_991 && value <= 9_007_199_254_740_991) {
      return Cents._(value.withoutNegativeZero);
    }
    throw RangeError.range(
      value,
      -9_007_199_254_740_991,
      9_007_199_254_740_991,
      'value',
    );
  }
}

/// A whole percentage, which may be negative.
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

Cents nothing() => Cents._(0);

Cents debt() => Cents._(-250);

Cents negate(Cents amount) => Cents._(0 - amount);

bool isDebt(Cents amount) => amount < 0;

Cents larger(Cents a, Cents b) => a >= b ? a : b;

Cents toCents(Rate rate) => Cents._(rate);

Cents product(Rate a, Rate b) => Cents._(a * b + 1);

Rate halve(Rate rate) => Rate._(rate.euclideanDiv(2));

Cents quotient(Cents amount, Rate rate) =>
    rate == 0 ? Cents._(0) : Cents._(amount.euclideanDiv(rate));

Cents remainder(Cents amount, Rate rate) =>
    rate == 0 ? amount : Cents._(amount % rate);

BigInt widen(Rate rate) => BigInt.from(rate);

Rate narrow(BigInt n) => BigInt.from(-100) <= n && n <= BigInt.from(100)
    ? Rate._(n.toInt())
    : Rate._(0);
