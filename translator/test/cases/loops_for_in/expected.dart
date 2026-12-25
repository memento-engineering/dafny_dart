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

/// The last of [names] that is not empty, or [found].
String lastNamed(ValueSeq<String> names, String found) {
  for (final item in names) {
    if (item == '') {
      continue;
    }
    found = item;
  }
  return found;
}

/// The sum of [values].
BigInt total(ValueSeq<BigInt> values) {
  BigInt acc = BigInt.zero;
  for (final item in values) {
    acc += item;
  }
  return acc;
}

/// [left] less each of [values]. The second parameter changes on each step.
BigInt spend(ValueSeq<BigInt> values, BigInt left) {
  for (final item in values) {
    left = left - item;
  }
  return left;
}

/// Whether no one of [values] is below the one before it, [previous] at first.
bool rises(ValueSeq<BigInt> values, BigInt previous, bool rising) {
  for (final item in values) {
    (previous, rising) = (item, rising && previous <= item);
  }
  return rising;
}

/// Each of [values] twice as large, in order.
ValueSeq<BigInt> doubled(ValueSeq<BigInt> values) {
  ValueSeq<BigInt> acc = .empty();
  for (final item in values) {
    acc += ValueSeq<BigInt>([item * BigInt.two]);
  }
  return acc;
}

/// Whether [wanted] is one of [names]. A branch returns without a call.
bool has(ValueSeq<String> names, String wanted) {
  for (final item in names) {
    if (item == wanted) {
      return true;
    }
  }
  return false;
}

/// All of [names] in one string. The empty branch comes last.
String joined(ValueSeq<String> names) {
  String acc = '';
  for (final item in names) {
    acc += item;
  }
  return acc;
}

/// How many [values] there are. No step reads its element.
BigInt howMany<T>(ValueSeq<T> values) {
  BigInt acc = BigInt.zero;
  for (final _ in values) {
    acc += BigInt.one;
  }
  return acc;
}

/// How many of [names] are not empty. Only ghost code reads the rest of [names].
BigInt named(ValueSeq<String> names) {
  BigInt acc = BigInt.zero;
  for (final item in names) {
    acc += item == '' ? BigInt.zero : BigInt.one;
  }
  return acc;
}

/// The texts of [options]. One match on the element.
ValueSeq<String> texts(ValueSeq<Option<String>> options) {
  ValueSeq<String> acc = .empty();
  for (final item in options) {
    switch (item) {
      case None():
        continue;
      case Some(value: final text):
        acc += ValueSeq<String>([text]);
        continue;
    }
  }
  return acc;
}

/// The first text of [options]. A failed test teaches Dart nothing, so the match may follow.
String firstText(ValueSeq<Option<String>> options) {
  for (final item in options) {
    if (item is None<String>) {
      continue;
    }
    return switch (item) {
      None() => '',
      Some(value: final text) => text,
    };
  }
  return '';
}

/// The first text of [options], or nothing if [skip]. The failed test may be one of two.
String textUnless(ValueSeq<Option<String>> options, bool skip) {
  for (final item in options) {
    if (item is None<String> || skip) {
      continue;
    }
    return switch (item) {
      None() => '',
      Some(value: final text) => text,
    };
  }
  return '';
}

/// The test is not an emptiness test.
BigInt pairings(ValueSeq<String> names) {
  BigInt acc = BigInt.zero;
  while (true) {
    if (names.length < 2) {
      return acc;
    }
    acc += BigInt.one;
    names = names.sublist(1);
  }
}

/// The empty branch mentions [names].
ValueSeq<String> emptied(ValueSeq<String> names) {
  while (true) {
    if (names.isEmpty) {
      return names;
    }
    names = names.sublist(1);
  }
}

/// A step reads the length of [names].
BigInt lengths(ValueSeq<String> names) {
  BigInt acc = BigInt.zero;
  while (true) {
    if (names.isEmpty) {
      return acc;
    }
    acc += BigInt.from(names.length);
    names = names.sublist(1);
  }
}

/// One call passes [names] on as it is.
BigInt repeated(ValueSeq<String> names, Small times) {
  BigInt acc = BigInt.zero;
  while (true) {
    if (names.isEmpty) {
      return acc;
    }
    if (times == 0) {
      (names, times) = (names.sublist(1), Small._(3));
      continue;
    }
    acc += BigInt.one;
    times = Small._(times - 1);
  }
}

/// A let variable has the name of the loop variable.
bool hasLet(ValueSeq<String> names, String wanted) {
  while (true) {
    if (names.isEmpty) {
      return false;
    }
    final String item = names[0];
    if (item == wanted) {
      return true;
    }
    names = names.sublist(1);
  }
}

/// A quantifier variable has that name, beside a read of the element.
bool hasAny(ValueSeq<String> names, ValueSeq<String> wanted) {
  while (true) {
    if (names.isEmpty) {
      return false;
    }
    if (wanted.any((item) => item == names[0])) {
      return true;
    }
    names = names.sublist(1);
  }
}

/// A comprehension variable has that name.
ValueSet<String> common(
  ValueSeq<ValueSet<String>> groups,
  ValueSet<String> kept,
) {
  while (true) {
    if (groups.isEmpty) {
      return kept;
    }
    (groups, kept) = (
      groups.sublist(1),
      ValueSet<String>([
        for (final item in kept)
          if (groups[0].contains(item)) item,
      ]),
    );
  }
}

/// A parameter has that name, and no step reads its element.
String fallback(ValueSeq<String> names, String item) {
  while (true) {
    if (names.isEmpty) {
      return item;
    }
    names = names.sublist(1);
  }
}

/// A pattern variable has that name, although nothing reads it.
BigInt held(ValueSeq<Option<String>> options) {
  BigInt acc = BigInt.zero;
  while (true) {
    if (options.isEmpty) {
      return acc;
    }
    switch (options[0]) {
      case None():
        options = options.sublist(1);
        continue;
      case Some():
        acc += BigInt.one;
        options = options.sublist(1);
        continue;
    }
  }
}

/// A type parameter has that name.
item lastOr<item>(ValueSeq<item> values, item last) {
  while (true) {
    if (values.isEmpty) {
      return last;
    }
    (values, last) = (values.sublist(1), values[0]);
  }
}

/// After the test Dart would know the constructor of a variable, and not that of an element.
String headText(ValueSeq<Option<String>> options) {
  while (true) {
    if (options.isEmpty) {
      return '';
    }
    if (options[0] is Some<String>) {
      return switch (options[0]) {
        None() => '',
        Some(value: final text) => text,
      };
    }
    options = options.sublist(1);
  }
}

/// Dart would know it after a test inside a conditional as well.
String textIf(ValueSeq<Option<String>> options, bool wanted) {
  while (true) {
    if (options.isEmpty) {
      return '';
    }
    if (options[0] is Some<String> ? wanted : false) {
      return switch (options[0]) {
        None() => '',
        Some(value: final text) => text,
      };
    }
    options = options.sublist(1);
  }
}

/// Dart would know it after a variable that holds the test as well.
String textWhen(ValueSeq<Option<String>> options) {
  while (true) {
    if (options.isEmpty) {
      return '';
    }
    final bool present = options[0] is Some<String>;
    if (present) {
      return switch (options[0]) {
        None() => '',
        Some(value: final text) => text,
      };
    }
    options = options.sublist(1);
  }
}

ValueSeq<String> everyOther(ValueSeq<String> names) =>
    BigInt.from(names.length) % BigInt.two == BigInt.zero
    ? _firsts(names)
    : .empty();

/// A call passes on what is left after two elements.
ValueSeq<String> _firsts(ValueSeq<String> names) {
  ValueSeq<String> acc = .empty();
  while (true) {
    if (names.isEmpty) {
      return acc;
    }
    acc += ValueSeq<String>([names[0]]);
    names = names.sublist(2);
  }
}
