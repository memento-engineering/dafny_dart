// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueMap, ValueSeq;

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

sealed class const Stack<T>();

final class const Empty<T>() extends Stack<T> {
  @override
  bool operator ==(Object other) => other is Empty<Object?>;

  @override
  int get hashCode => (Empty).hashCode;

  @override
  String toString() => 'Empty()';
}

final class const Push<T>(final T top, final Stack<T> rest) extends Stack<T> {
  @override
  bool operator ==(Object other) =>
      other is Push<Object?> && other.top == top && other.rest == rest;

  @override
  int get hashCode => Object.hash(Push, top, rest);

  @override
  String toString() => 'Push($top, $rest)';
}

sealed class const Option<T>();

final class const None<T>() extends Option<T> {
  @override
  bool operator ==(Object other) => other is None<Object?>;

  @override
  int get hashCode => (None).hashCode;

  @override
  String toString() => 'None()';
}

final class const Some<T>(final T value) extends Option<T> {
  @override
  bool operator ==(Object other) =>
      other is Some<Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(Some, value);

  @override
  String toString() => 'Some($value)';
}

/// Whether [wanted] is one of [names]. Only [names] changes.
bool has(ValueSeq<String> names, String wanted) {
  for (final item in names) {
    if (item == wanted) {
      return true;
    }
  }
  return false;
}

/// The greatest common divisor. Each new value reads the other parameter.
Small gcd(Small a, Small b) {
  while (true) {
    if (b == 0) {
      return a;
    }
    (a, b) = (b, Small._(a % b));
  }
}

/// How often [n] can be halved before it is 1 or less, added to [count].
BigInt halvings(BigInt n, BigInt count) {
  while (true) {
    if (n <= BigInt.one) {
      return count;
    }
    (n, count) = (n.euclideanDiv(BigInt.two), count + BigInt.one);
  }
}

/// The bottom of [stack], or [fallback] for an empty one.
T bottom<T>(Stack<T> stack, T fallback) {
  while (true) {
    switch (stack) {
      case Empty():
        return fallback;
      case Push(:final top, :final rest):
        (stack, fallback) = (rest, top);
        continue;
    }
  }
}

/// Gives each of [names] a number from [next] on, and nothing when a name repeats.
Option<ValueMap<String, Small>> number(
  ValueSeq<String> names,
  Small next,
  ValueMap<String, Small> numbers,
) {
  for (final item in names) {
    final String name = item;
    if (numbers.containsKey(name) || next == 1_000_000) {
      return const None<ValueMap<String, Small>>();
    }
    (next, numbers) = (Small._(next + 1), numbers.withEntry(name, next));
  }
  return Some<ValueMap<String, Small>>(numbers);
}

/// The first of [names] after the last "--", or [found].
String afterDashes(ValueSeq<String> names, String found) {
  for (final item in names) {
    if (item == '--') {
      found = '';
      continue;
    }
    if (found == '') {
      found = item;
      continue;
    }
  }
  return found;
}

/// Counts [left] down to zero. The ghost parameter is no part of the loop.
Small drain(Small left) {
  while (true) {
    if (left == 0) {
      return left;
    }
    left = Small._(left - 1);
  }
}

/// Counts [left] down to zero. A call in a ghost variable does not count, so this is a loop.
Small empties(Small left) {
  while (true) {
    if (left == 0) {
      return left;
    }
    left = Small._(left - 1);
  }
}

/// Dafny proves that the recursive call is never reached. It changes no parameter.
Small settled(Small level) {
  while (true) {
    if (level < 0) {
      continue;
    }
    return level;
  }
}
