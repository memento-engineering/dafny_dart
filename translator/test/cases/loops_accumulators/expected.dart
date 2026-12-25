// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

/// The sum of [values]. The term is on the left of the call.
BigInt sum(ValueSeq<BigInt> values) {
  BigInt acc = BigInt.zero;
  for (final item in values) {
    acc += item;
  }
  return acc;
}

/// [start] and every one of [values]. The term is on the right of the call.
BigInt sumFrom(ValueSeq<BigInt> values, BigInt start) {
  BigInt acc = BigInt.zero;
  for (final item in values) {
    acc += item;
  }
  return acc + start;
}

/// [start] less every one of [values].
BigInt less(ValueSeq<BigInt> values, BigInt start) {
  BigInt acc = BigInt.zero;
  for (final item in values) {
    acc += item;
  }
  return start - acc;
}

/// The product of [values].
BigInt product(ValueSeq<BigInt> values) {
  BigInt acc = BigInt.one;
  for (final item in values) {
    acc *= item;
  }
  return acc;
}

/// How many of [names] are [wanted]. One branch adds, the other only calls.
BigInt count(ValueSeq<String> names, String wanted) {
  BigInt acc = BigInt.zero;
  for (final item in names) {
    if (item == wanted) {
      acc += BigInt.one;
      continue;
    }
  }
  return acc;
}

/// The sum of the halves of [values], each rounded down.
BigInt halves(ValueSeq<BigInt> values) {
  BigInt acc = BigInt.zero;
  for (final item in values) {
    acc += item.euclideanDiv(BigInt.two);
  }
  return acc;
}

/// The sum of [values] again, with the call on either side.
BigInt balance(ValueSeq<BigInt> values) {
  BigInt acc = BigInt.zero;
  for (final item in values) {
    if (item < BigInt.zero) {
      acc += item;
      continue;
    }
    acc += item;
  }
  return acc;
}

/// The sum of every other one of [values]. The calls are in the branches of an if.
BigInt alternate(ValueSeq<BigInt> values, bool take) {
  BigInt acc = BigInt.zero;
  for (final item in values) {
    acc += take ? item : BigInt.zero;
    if (take) {
      take = false;
      continue;
    }
    take = true;
  }
  return acc;
}
