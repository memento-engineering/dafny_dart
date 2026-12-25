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

/// How many of [names] are not empty. The test is a negation, so its first branch is the step.
BigInt filled(ValueSeq<String> names) {
  BigInt acc = BigInt.zero;
  for (final item in names) {
    acc += item == '' ? BigInt.zero : BigInt.one;
  }
  return acc;
}

/// How many [names] there are. Only ghost code reads the element or has the name item.
BigInt tally(ValueSeq<String> names) {
  BigInt acc = BigInt.zero;
  for (final _ in names) {
    acc += BigInt.one;
  }
  return acc;
}

/// The last of [names], or [last]. A variable that only the proof reads has the name item.
String latest(ValueSeq<String> names, String last) {
  for (final item in names) {
    final String next = item;
    last = next;
  }
  return last;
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

/// A variable inside a nested pattern has that name.
String inner(ValueSeq<Option<Option<String>>> options) {
  String acc = '';
  while (true) {
    if (options.isEmpty) {
      return acc;
    }
    switch (options[0]) {
      case Some(value: Some(value: final item)):
        acc += item;
        options = options.sublist(1);
        continue;
      case _:
        options = options.sublist(1);
        continue;
    }
  }
}

/// The empty branch goes on with another sequence, once if [again].
String restarted(ValueSeq<String> names, bool again, String found) {
  while (true) {
    if (names.isEmpty) {
      if (again) {
        (names, again) = (ValueSeq<String>(['x', 'y']), false);
        continue;
      }
      return found;
    }
    (names, found) = (names.sublist(1), found + names[0]);
  }
}

/// What is left of [names] is the new value of a second parameter too.
ValueSeq<String> lastRest(ValueSeq<String> names, ValueSeq<String> rest) {
  while (true) {
    if (names.isEmpty) {
      return rest;
    }
    (names, rest) = (names.sublist(1), names.sublist(1));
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

/// On the right of && Dart would know what the left side found.
bool hasText(ValueSeq<Option<String>> options, String wanted) {
  while (true) {
    if (options.isEmpty) {
      return false;
    }
    if (options[0] is Some<String> &&
        switch (options[0]) {
          None() => false,
          Some(value: final text) => text == wanted,
        }) {
      return true;
    }
    options = options.sublist(1);
  }
}

/// On the right of || it would know that the left side does not hold.
bool allBlank(ValueSeq<Option<String>> options) {
  while (true) {
    if (options.isEmpty) {
      return true;
    }
    if (options[0] is! Some<String> ||
        switch (options[0]) {
          None() => false,
          Some(value: final text) => text == '',
        }) {
      options = options.sublist(1);
      continue;
    }
    return false;
  }
}

/// On the right of ==> it would know that the two sides of the equality have different constructors.
bool allMissing(ValueSeq<Option<String>> options) {
  while (true) {
    if (options.isEmpty) {
      return true;
    }
    if (options[0] is! Some<String> || options[0] == const None<String>()) {
      options = options.sublist(1);
      continue;
    }
    return false;
  }
}

/// It would know that a second test for the same constructor always holds.
bool hasSome(ValueSeq<Option<String>> options, bool flag) {
  while (true) {
    if (options.isEmpty) {
      return false;
    }
    if (options[0] is Some<String> && (flag || options[0] is Some<String>)) {
      return true;
    }
    options = options.sublist(1);
  }
}

/// In a comprehension it would know a condition in the ones after it.
ValueSet<String> filtered(
  ValueSeq<Option<String>> options,
  ValueSet<String> names,
  bool flag,
) {
  while (true) {
    if (options.isEmpty) {
      return names;
    }
    (options, names) = (
      options.sublist(1),
      ValueSet<String>([
        for (final name in names)
          if (options[0] is Some<String> &&
              (flag || options[0] is Some<String>))
            name,
      ]),
    );
  }
}

/// It would know it in the term as well.
ValueSet<String> swapped(
  ValueSeq<Option<String>> options,
  ValueSet<String> names,
) {
  while (true) {
    if (options.isEmpty) {
      return names;
    }
    (options, names) = (
      options.sublist(1),
      ValueSet<String>([
        for (final name in names)
          if (options[0] is Some<String>)
            switch (options[0]) {
              None() => name,
              Some(value: final text) => text,
            },
      ]),
    );
  }
}

/// Inside a case of a match on the element it would know the constructor.
String secondLook(ValueSeq<Option<String>> options) {
  while (true) {
    if (options.isEmpty) {
      return '';
    }
    switch (options[0]) {
      case None():
        options = options.sublist(1);
        continue;
      case Some():
        return switch (options[0]) {
          None() => '',
          Some(value: final text) => text,
        };
    }
  }
}

sealed class const Lamp();

final class const Off() extends Lamp {
  @override
  bool operator ==(Object other) => other is Off;

  @override
  int get hashCode => (Off).hashCode;

  @override
  String toString() => 'Off()';
}

final class const On(final String level) extends Lamp {
  @override
  bool operator ==(Object other) => other is On && other.level == level;

  @override
  int get hashCode => Object.hash(On, level);

  @override
  String toString() => 'On($level)';
}

/// Dart callers can look into a desk.
final class const Desk(final Lamp lamp) {
  @override
  bool operator ==(Object other) => other is Desk && other.lamp == lamp;

  @override
  int get hashCode => Object.hash(Desk, lamp);

  @override
  String toString() => 'Desk($lamp)';
}

/// Dart callers cannot look into a panel.
final class const Panel._(final Lamp _lamp) {
  @override
  bool operator ==(Object other) => other is Panel && other._lamp == _lamp;

  @override
  int get hashCode => Object.hash(Panel, _lamp);

  @override
  String toString() => 'Panel($_lamp)';
}

Panel build(Lamp lamp) => Panel._(lamp);

/// A test on a public field teaches Dart nothing, so this is a for-in loop.
String levelOnDesks(ValueSeq<Desk> desks) {
  for (final item in desks) {
    if (item.lamp is On) {
      return switch (item.lamp) {
        Off() => '',
        On(:final level) => level,
      };
    }
  }
  return '';
}

/// One match on the hidden field, so this is a for-in loop too.
ValueSeq<String> levelsOf(ValueSeq<Panel> panels) {
  ValueSeq<String> acc = .empty();
  for (final item in panels) {
    switch (item._lamp) {
      case Off():
        continue;
      case On(:final level):
        acc += ValueSeq<String>([level]);
        continue;
    }
  }
  return acc;
}

/// After the test Dart would know the constructor of the hidden field. The while form stays.
String levelAfterTest(ValueSeq<Panel> panels) {
  while (true) {
    if (panels.isEmpty) {
      return '';
    }
    if (panels[0]._lamp is On) {
      return switch (panels[0]._lamp) {
        Off() => '',
        On(:final level) => level,
      };
    }
    panels = panels.sublist(1);
  }
}

/// It would know it in a match on the element as well.
String levelInside(ValueSeq<Panel> panels) {
  while (true) {
    if (panels.isEmpty) {
      return '';
    }
    if (panels[0]._lamp is On) {
      return switch (panels[0]) {
        Panel(_lamp: Off()) => '',
        Panel(_lamp: On(:final level)) => level,
      };
    }
    panels = panels.sublist(1);
  }
}

/// And after a pattern that looks into the element.
String levelInCase(ValueSeq<Panel> panels) {
  while (true) {
    if (panels.isEmpty) {
      return '';
    }
    switch (panels[0]) {
      case Panel(_lamp: On()):
        return switch (panels[0]._lamp) {
          Off() => '',
          On(:final level) => level,
        };
      case Panel():
        panels = panels.sublist(1);
        continue;
    }
  }
}

/// Whether two neighbours in [names] are the same.
bool hasDouble(ValueSeq<String> names) =>
    _doubleIn(names, BigInt.from(names.length));

/// A step reads the second element.
bool _doubleIn(ValueSeq<String> names, BigInt count) {
  while (true) {
    if (names.isEmpty) {
      return false;
    }
    if (count > BigInt.one && names[0] == names[1]) {
      return true;
    }
    (names, count) = (names.sublist(1), count - BigInt.one);
  }
}

/// The first [count] of [names] in one string, or nothing when there are not so many.
String start(ValueSeq<String> names, BigInt count) =>
    BigInt.zero < count && count <= BigInt.from(names.length)
    ? _startOf(names, count)
    : '';

/// A call passes on only a part of what is left.
String _startOf(ValueSeq<String> names, BigInt count) {
  String acc = '';
  while (true) {
    if (names.isEmpty) {
      return acc;
    }
    acc += names[0];
    (names, count) = (names.sublist(1, count.toInt()), count - BigInt.one);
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
