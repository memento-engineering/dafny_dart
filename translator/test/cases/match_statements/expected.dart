// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart'
    show ValueMap, ValueSeq, ValueSet;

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

sealed class const Result<T>();

final class const Ok<T>(final T value) extends Result<T> {
  @override
  bool operator ==(Object other) =>
      other is Ok<Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(Ok, value);

  @override
  String toString() => 'Ok($value)';
}

final class const Err<T>(final String error) extends Result<T> {
  @override
  bool operator ==(Object other) =>
      other is Err<Object?> && other.error == error;

  @override
  int get hashCode => Object.hash(Err, error);

  @override
  String toString() => 'Err($error)';
}

enum Mode { strict, lenient }

final class const Item(
  final String name,
  final Option<String> alias,
  final Mode mode,
) {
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
        .strict => Err<String>('strict'),
        .lenient => Ok<String>(name),
      };
  }
}

ValueMap<String, String> aliases(
  ValueSeq<Item> items,
  ValueMap<String, String> known,
) {
  while (true) {
    if (items.isEmpty) {
      return known;
    }
    final Item item = items[0];
    switch (item.alias) {
      case None():
        items = items.sublist(1);
        continue;
      case Some(value: final alias):
        if (known.containsKey(alias)) {
          return known;
        }
        (items, known) = (items.sublist(1), known.withEntry(alias, item.name));
        continue;
    }
  }
}

String explain(Mode mode, bool loud, String text) {
  switch (mode) {
    case .strict:
      final String prefix = 'strict ' + text;
      return prefix + prefix;
    case .lenient:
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
