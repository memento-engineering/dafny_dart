// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart'
    show ValueMap, ValueSeq, ValueSet;

extension type const Count._(int _value) implements int {
  /// Creates a [Count] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 1_000_000`.
  factory(int value) {
    if (value >= 0 && value <= 1_000_000) {
      return Count._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 1_000_000, 'value');
  }
}

bool isEmpty<T>(ValueSeq<T> s) => s.isEmpty;

bool hasMembers<T>(ValueSet<T> s) => s.isNotEmpty;

bool hasEntries(ValueMap<String, String> m) => m.isNotEmpty;

bool sameLength<T>(ValueSeq<T> a, ValueSeq<T> b) => a.length == b.length;

bool atMostThree<T>(ValueSet<T> s) => s.length <= 3;

bool muchShorter<T>(ValueSeq<T> a, ValueSeq<T> b) => a.length + 1 < b.length;

BigInt length<T>(ValueSeq<T> s) => BigInt.from(s.length);

BigInt combined<T>(ValueSeq<T> a, ValueSet<T> b) =>
    BigInt.from(a.length + b.length);

BigInt padded<T>(ValueSeq<T> s, BigInt extra) => BigInt.from(s.length) + extra;

String last(ValueSeq<String> s) => s.isEmpty ? '' : s[s.length - 1];

ValueSeq<String> withoutLast(ValueSeq<String> s) =>
    s.isEmpty ? s : s.sublist(0, s.length - 1);

String nth(ValueSeq<String> s, BigInt i) =>
    BigInt.zero <= i && i < BigInt.from(s.length) ? s[i.toInt()] : '';

ValueSeq<String> after(ValueSeq<String> s, BigInt i) =>
    BigInt.zero <= i && i < BigInt.from(s.length)
    ? s.sublist((i + BigInt.one).toInt())
    : .empty();

String at(ValueSeq<String> s, Count i) => i < s.length ? s[i] : '';

Count counted<T>(ValueSet<T> s) =>
    s.length <= 1_000_000 ? Count._(s.length) : Count._(1_000_000);
