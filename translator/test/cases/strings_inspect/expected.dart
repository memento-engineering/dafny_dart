// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
// Strings: code points
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueString;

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

BigInt length(ValueString text) => BigInt.from(text.length);

bool isBlank(ValueString text) => text.isEmpty;

bool sameLength(ValueString a, ValueString b) => a.length == b.length;

Count counted(ValueString text) =>
    text.length <= 1000 ? Count._(text.length) : Count._(1000);

ValueString rest(ValueString text) => text.isEmpty ? text : text.sublist(1);

ValueString front(ValueString text, BigInt n) =>
    BigInt.zero <= n && n <= BigInt.from(text.length)
    ? text.sublist(0, n.toInt())
    : text;

ValueString between(ValueString text, BigInt a, BigInt b) =>
    BigInt.zero <= a && a <= b && b <= BigInt.from(text.length)
    ? text.sublist(a.toInt(), b.toInt())
    : .empty();

bool startsWith(ValueString text, ValueString start) => start.isPrefixOf(text);

bool startsLonger(ValueString text, ValueString start) =>
    start.isProperPrefixOf(text);
