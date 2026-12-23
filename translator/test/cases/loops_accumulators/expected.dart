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
  while (true) {
    if (values.isEmpty) {
      return acc;
    }
    acc += values[0];
    values = values.sublist(1);
  }
}

/// [start] and every one of [values]. The term is on the right of the call.
BigInt sumFrom(ValueSeq<BigInt> values, BigInt start) {
  BigInt acc = BigInt.zero;
  while (true) {
    if (values.isEmpty) {
      return acc + start;
    }
    acc += values[0];
    values = values.sublist(1);
  }
}

/// [start] less every one of [values].
BigInt less(ValueSeq<BigInt> values, BigInt start) {
  BigInt acc = BigInt.zero;
  while (true) {
    if (values.isEmpty) {
      return start - acc;
    }
    acc += values[0];
    values = values.sublist(1);
  }
}

/// The product of [values].
BigInt product(ValueSeq<BigInt> values) {
  BigInt acc = BigInt.one;
  while (true) {
    if (values.isEmpty) {
      return acc;
    }
    acc *= values[0];
    values = values.sublist(1);
  }
}

/// How many of [names] are [wanted]. One branch adds, the other only calls.
BigInt count(ValueSeq<String> names, String wanted) {
  BigInt acc = BigInt.zero;
  while (true) {
    if (names.isEmpty) {
      return acc;
    }
    if (names[0] == wanted) {
      acc += BigInt.one;
      names = names.sublist(1);
      continue;
    }
    names = names.sublist(1);
  }
}

/// The sum of the halves of [values], each rounded down.
BigInt halves(ValueSeq<BigInt> values) {
  BigInt acc = BigInt.zero;
  while (true) {
    if (values.isEmpty) {
      return acc;
    }
    acc += values[0].euclideanDiv(BigInt.two);
    values = values.sublist(1);
  }
}

/// The sum of [values] again, with the call on either side.
BigInt balance(ValueSeq<BigInt> values) {
  BigInt acc = BigInt.zero;
  while (true) {
    if (values.isEmpty) {
      return acc;
    }
    if (values[0] < BigInt.zero) {
      acc += values[0];
      values = values.sublist(1);
      continue;
    }
    acc += values[0];
    values = values.sublist(1);
  }
}

/// The sum of every other one of [values]. The calls are in the branches of an if.
BigInt alternate(ValueSeq<BigInt> values, bool take) {
  BigInt acc = BigInt.zero;
  while (true) {
    if (values.isEmpty) {
      return acc;
    }
    acc += take ? values[0] : BigInt.zero;
    if (take) {
      (values, take) = (values.sublist(1), false);
      continue;
    }
    (values, take) = (values.sublist(1), true);
  }
}
