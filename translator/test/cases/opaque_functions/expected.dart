// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

BigInt next(BigInt x) => x + BigInt.one;

BigInt twice(BigInt x) => BigInt.two * x;

BigInt two() => next(BigInt.one);

BigInt count(ValueSeq<String> names) => BigInt.from(names.length);
