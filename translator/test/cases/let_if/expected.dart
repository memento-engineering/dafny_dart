// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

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

String pick(String first, String second, bool wantFirst) =>
    wantFirst ? first : second;

String grade(bool passed, bool tardy) {
  if (!passed) {
    return 'fail';
  }
  if (tardy) {
    return 'late pass';
  }
  return 'pass';
}

String describe(ValueSeq<String> names) {
  if (names.isEmpty) {
    return 'nobody';
  }
  final String first = names[0];
  final ValueSeq<String> rest = names.sublist(1);
  if (rest.isEmpty) {
    return first;
  }
  return first + ' and others';
}

ValueSeq<String> framed(String text) {
  final String edge = '+--+';
  final String side = '|';
  return ValueSeq<String>([edge, side + text + side, edge]);
}

ValueSeq<String> doubled(ValueSeq<String> names, String extra) {
  final ValueSeq<String> namesPrime = names + ValueSeq<String>([extra]);
  return namesPrime + namesPrime;
}

String summary(Option<ValueSeq<String>> option) {
  switch (option) {
    case None():
      return 'none';
    case Some(value: final names):
      final String head = names.isEmpty ? '' : names[0];
      return head + '!';
  }
}

ValueSeq<String> wrap(Option<String> option, Option<String> fallback) =>
    ValueSeq<String>([
      option is Some<String> ? 'some' : 'none',
      switch (fallback) {
        None() => '',
        Some(value: final text) => text,
      },
    ]);
