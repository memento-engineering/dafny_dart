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

sealed class Result<T> {
  const Result();
}

final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;

  @override
  bool operator ==(Object other) =>
      other is Ok<Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(Ok, value);

  @override
  String toString() => 'Ok($value)';
}

final class Err<T> extends Result<T> {
  const Err(this.error);

  final String error;

  @override
  bool operator ==(Object other) =>
      other is Err<Object?> && other.error == error;

  @override
  int get hashCode => Object.hash(Err, error);

  @override
  String toString() => 'Err($error)';
}

enum Mode { strict, lenient }

final class Item {
  const Item(this.name, this.alias, this.mode);

  final String name;

  final Option<String> alias;

  final Mode mode;

  @override
  bool operator ==(Object other) =>
      other is Item &&
      other.name == name &&
      other.alias == alias &&
      other.mode == mode;

  @override
  int get hashCode => Object.hash(Item, name, alias, mode);

  @override
  String toString() => 'Item($name, $alias, $mode)';
}

Result<String> parse(String text) =>
    text == '' ? Err<String>('empty') : Ok<String>(text);

Result<String> resolve(String first, String second, Option<String> alias) {
  switch (parse(first)) {
    case Err(:final error):
      return Err<String>(error);
    case Ok(value: final left):
      switch (parse(second)) {
        case Err(:final error):
          return Err<String>('second: ' + error);
        case Ok(value: final right):
          final String joined = left + '/' + right;
          return switch (alias) {
            None() => Ok<String>(joined),
            Some(value: final name) => Ok<String>(joined + '@' + name),
          };
      }
  }
}

Result<String> admit(String text, Mode mode, ValueSet<String> blocked) {
  switch (parse(text)) {
    case Err(:final error):
      return Err<String>(error);
    case Ok(value: final name):
      if (blocked.contains(name)) {
        return Err<String>('blocked');
      }
      return switch (mode) {
        Mode.strict => Err<String>('strict'),
        Mode.lenient => Ok<String>(name),
      };
  }
}

ValueMap<String, String> aliases(
  ValueSeq<Item> items,
  ValueMap<String, String> known,
) {
  if (items.isEmpty) {
    return known;
  }
  final Item item = items[0];
  return switch (item.alias) {
    None() => aliases(items.sublist(1), known),
    Some(value: final alias) =>
      known.containsKey(alias)
          ? known
          : aliases(items.sublist(1), known.withEntry(alias, item.name)),
  };
}

String explain(Mode mode, bool loud, String text) {
  switch (mode) {
    case Mode.strict:
      final String prefix = 'strict ' + text;
      return prefix + prefix;
    case Mode.lenient:
      switch (loud) {
        case true:
          final String shout = text + '!';
          return shout + shout;
        case false:
          switch (text) {
            case '':
              return 'nothing';
            case _:
              final String twice = text + text;
              return twice;
          }
      }
  }
}
