// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

sealed class Option<T> {
  const Option();
}

final class None<T> extends Option<T> {
  const None();

  @override
  bool operator ==(Object other) => other is None<Object?>;

  @override
  int get hashCode => (None).hashCode;

  @override
  String toString() => 'None()';
}

final class Some<T> extends Option<T> {
  const Some(this.value);

  final T value;

  @override
  bool operator ==(Object other) =>
      other is Some<Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(Some, value);

  @override
  String toString() => 'Some($value)';
}

final class Row {
  const Row(this.name, this.open);

  final String name;

  final bool open;

  @override
  bool operator ==(Object other) =>
      other is Row && other.name == name && other.open == open;

  @override
  int get hashCode => Object.hash(Row, name, open);

  @override
  String toString() => 'Row($name, $open)';
}

/// The remedy: a new variable has the type of the datatype.
String show(Option<bool> option) {
  if (option is! Some<bool>) {
    return 'none';
  }
  final Option<bool> again = option;
  switch (again) {
    case None():
      return 'none';
    case Some(value: true):
      final String yes = 'yes';
      return yes + yes;
    case Some(value: false):
      return 'no';
  }
}

BigInt built(BigInt number) {
  final Option<BigInt> built_ = Some<BigInt>(number);
  return switch (built_) {
    None() => BigInt.zero,
    Some(:final value) => value + BigInt.one,
  };
}

/// The last case covers all that is left, so Dart sees the end of the switch.
String label(Row row) {
  switch (row) {
    case Row(:final name, open: true):
      final String shown = name + '!';
      return shown + shown;
    case Row(:final name):
      return name;
  }
}

String labelPair(String name, bool open) {
  switch ((name, open)) {
    case (final text, true):
      final String shown = text + '!';
      return shown + shown;
    case (final text, _):
      return text;
  }
}

/// Dart checks a record of bools and sealed classes by itself.
BigInt both(Option<BigInt> option, bool flag) {
  switch ((option, flag)) {
    case (Some(:final value), true):
      final BigInt twice = value + value;
      return twice + BigInt.one;
    case (Some(:final value), false):
      return value;
    case (None(), _):
      return BigInt.zero;
  }
}

/// A test that failed says nothing, and neither does one of two.
BigInt either(Option<BigInt> option, bool flag) {
  if (option is Some<BigInt> && flag) {
    return BigInt.one;
  }
  if (option is None<BigInt> || option is Some<BigInt>) {
    return switch (option) {
      None() => BigInt.two,
      Some(:final value) => value,
    };
  }
  return BigInt.from(3);
}

/// The variable of the comprehension is not used.
ValueSet<bool> any(ValueSeq<Row> rows) =>
    ValueSet<bool>([for (final _ in rows) true]);

bool dropped(Row row) => true;
