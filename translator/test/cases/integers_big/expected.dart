// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

BigInt zero() => BigInt.zero;

BigInt one() => BigInt.one;

BigInt two() => BigInt.two;

BigInt dozen() => BigInt.from(12);

BigInt minusFive() => BigInt.from(-5);

BigInt limit() => BigInt.from(9_007_199_254_740_991);

BigInt pastLimit() => BigInt.parse('9007199254740992');

BigInt huge() => BigInt.parse('18446744073709551616');

BigInt twice(BigInt n) => n * BigInt.two;

BigInt negate(BigInt n) => -n;

BigInt abs(BigInt n) => n < BigInt.zero ? -n : n;

BigInt quotient(BigInt a, BigInt b) =>
    b == BigInt.zero ? BigInt.zero : a.euclideanDiv(b);

BigInt remainder(BigInt a, BigInt b) => b == BigInt.zero ? a : a % b;

bool inRange(BigInt n) => BigInt.zero <= n && n < BigInt.from(100);

bool isEven(BigInt n) => n % BigInt.two == BigInt.zero;

BigInt mixed(BigInt a, BigInt b, BigInt c) => a - b * (c + BigInt.one);

BigInt grouped(BigInt a, BigInt b, BigInt c) => a - (b - c);

BigInt triangle(BigInt n) {
  BigInt acc = BigInt.zero;
  while (true) {
    if (n <= BigInt.zero) {
      return acc;
    }
    acc += n;
    n = n - BigInt.one;
  }
}
