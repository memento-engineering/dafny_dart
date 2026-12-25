// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq, ValueSet;

extension type const Small._(int _value) implements int {
  /// Creates a [Small] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 1_000_000`.
  factory(int value) {
    if (value >= 0 && value <= 1_000_000) {
      return Small._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 1_000_000, 'value');
  }
}

enum Sign { plus, minus, stop }

typedef Total = BigInt;

Small find(ValueSeq<String> names, String wanted, [bool strict = false]) {
  while (true) {
    if (names.isEmpty) {
      return Small._(0);
    }
    if (names[0] == wanted) {
      if (strict) {
        if (names.length == 1) {
          return Small._(1);
        }
        (names, strict) = (names.sublist(1), true);
        continue;
      }
      return Small._(2);
    }
    final ValueSeq<String> rest = names.sublist(1);
    if (rest.isEmpty) {
      return Small._(3);
    }
    (names, strict) = (rest, false);
  }
}

String alternate(ValueSeq<String> left, ValueSeq<String> right, String found) {
  while (true) {
    if (left.isEmpty) {
      return found;
    }
    (left, right, found) = (right, left.sublist(1), left[0]);
  }
}

bool repeats<T>(ValueSeq<T> items, ValueSet<T> seen, bool again) {
  for (final item in items) {
    (seen, again) = (
      seen.union(ValueSet<T>([item])),
      again || seen.contains(item),
    );
  }
  return again;
}

Total run(ValueSeq<Sign> signs, BigInt step) {
  Total acc = BigInt.zero;
  for (final item in signs) {
    final Sign sign = item;
    switch (sign) {
      case .plus:
        acc += step;
        step = step + BigInt.one;
        continue;
      case .minus:
        acc += -step;
        step = step + BigInt.one;
        continue;
      case .stop:
        if (step > BigInt.from(5)) {
          return acc;
        }
        return acc + (step - BigInt.one);
    }
  }
  return acc + step * BigInt.from(100);
}

BigInt until(ValueSeq<BigInt> values, BigInt limit) {
  BigInt acc = BigInt.zero;
  for (final item in values) {
    acc += item + BigInt.one;
    if (item < limit) {
      continue;
    }
    return limit + BigInt.one - acc;
  }
  return BigInt.one - acc;
}

BigInt factors(ValueSeq<BigInt> values) {
  BigInt acc = BigInt.one;
  while (true) {
    if (values.isEmpty) {
      return acc * BigInt.two;
    }
    acc *= values[0] + BigInt.one;
    final ValueSeq<BigInt> next = values.sublist(1);
    if (next.isEmpty) {
      return acc * (values[0] - BigInt.one);
    }
    values = next;
  }
}

String reverse(ValueSeq<String> names, String last) {
  String acc = '';
  for (final item in names) {
    acc = item + ',' + acc;
    if (item == last) {
      return '<' + last + acc;
    }
  }
  return acc;
}

/// Recursive: a large input can overflow the stack.
BigInt depth<T>(T item, Small count) => count == 0
    ? BigInt.zero
    : BigInt.one + depth<ValueSeq<T>>(ValueSeq<T>([item]), Small._(count - 1));
