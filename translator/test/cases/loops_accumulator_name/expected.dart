// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

BigInt acc(ValueSeq<BigInt> values) => sum(values);

BigInt sum(ValueSeq<BigInt> values) {
  BigInt acc_ = BigInt.zero;
  while (true) {
    if (values.isEmpty) {
      return acc_;
    }
    acc_ += values[0];
    values = values.sublist(1);
  }
}
