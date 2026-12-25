// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
// Strings: code points
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart'
    show ValueMap, ValueSeq, ValueSet, ValueString;

extension type const Rate._(int _value) implements int {
  /// Creates a [Rate] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `-100 <= value <= 100`.
  factory(int value) {
    if (value >= -100 && value <= 100) {
      return Rate._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, -100, 100, 'value');
  }
}

enum Kind { obsoletes, updates }

final class const Box<T>(final ValueSeq<T> items) {
  @override
  bool operator ==(Object other) =>
      other is Box<Object?> && other.items == items;

  @override
  int get hashCode => Object.hash(Box, items);

  @override
  String toString() => 'Box($items)';
}

final class const Mode(final bool strict, final Kind kind) {
  @override
  bool operator ==(Object other) =>
      other is Mode && other.strict == strict && other.kind == kind;

  @override
  int get hashCode => Object.hash(Mode, strict, kind);

  @override
  String toString() => 'Mode($strict, $kind)';
}

final class const Sheet(
  final ValueString name, [
  final ValueSeq<ValueString> rows = const .empty(),
  final ValueMap<ValueString, Rate> notes = const .empty(),
]) {
  @override
  bool operator ==(Object other) =>
      other is Sheet &&
      other.name == name &&
      other.rows == rows &&
      other.notes == notes;

  @override
  int get hashCode => Object.hash(Sheet, name, rows, notes);

  @override
  String toString() => 'Sheet($name, $rows, $notes)';
}

bool admits(Kind kind, [bool strict = false, Kind wanted = .updates]) =>
    !strict || kind == wanted;

Rate limit(Rate rate, [Rate high = const Rate._(50)]) =>
    rate > high ? high : rate;

bool allows(Kind kind, {Mode mode = const Mode(true, .updates)}) =>
    admits(kind, mode.strict, mode.kind);

ValueSeq<ValueString> unpacked([
  Box<ValueString> box = const Box<ValueString>(.empty()),
]) => box.items;

ValueSet<ValueString> tagged(
  ValueString tag, [
  ValueSet<ValueString> others = const .empty(),
]) => others.union(ValueSet<ValueString>([tag]));

Sheet blank(ValueString name) => Sheet(name, .empty(), .empty());
