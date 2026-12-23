// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq, ValueSet;

final class const Reading(final BigInt num, final bool double) {
  @override
  bool operator ==(Object other) =>
      other is Reading && other.num == num && other.double == double;

  @override
  int get hashCode => Object.hash(Reading, num, double);

  @override
  String toString() => 'Reading($num, $double)';
}

bool hasThree(ValueSeq<BigInt> nums) =>
    nums.any((num_) => num_ == BigInt.from(3));

bool allDoubled(ValueSeq<bool> doubles_, BigInt num) =>
    doubles_.every((double_) => double_ || num == BigInt.zero);

bool shared(ValueSet<String> pragmas, ValueSeq<String> others) =>
    pragmas.every((pragma_) => others.any((num_) => num_ == pragma_));

ValueSet<BigInt> doubles(ValueSet<BigInt> nums) =>
    ValueSet<BigInt>([for (final num in nums) num + num]);

BigInt total(Reading reading) {
  final BigInt num = reading.num;
  if (reading.double) {
    return num + num;
  }
  return num;
}
