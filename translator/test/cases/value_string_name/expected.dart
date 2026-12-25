// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

final class const ValueString(final String text, final bool pinned) {
  @override
  bool operator ==(Object other) =>
      other is ValueString && other.text == text && other.pinned == pinned;

  @override
  int get hashCode => Object.hash(ValueString, text, pinned);

  @override
  String toString() => 'ValueString($text, $pinned)';
}

ValueString pin(ValueString item) => ValueString(item.text, true);

String textOf(ValueString item) => switch (item) {
  ValueString(:final text) => text,
};

ValueSeq<ValueString> append(ValueSeq<ValueString> items, ValueString last) =>
    items + ValueSeq<ValueString>([last]);
