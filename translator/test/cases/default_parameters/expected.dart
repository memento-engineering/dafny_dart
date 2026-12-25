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

final class const Mode(final bool strict, final Kind kind) {
  @override
  bool operator ==(Object other) =>
      other is Mode && other.strict == strict && other.kind == kind;

  @override
  int get hashCode => Object.hash(Mode, strict, kind);

  @override
  String toString() => 'Mode($strict, $kind)';
}

final class const Edge(
  final String source,
  final String target, [
  final Kind kind = .updates,
  final bool live = true,
]) {
  @override
  bool operator ==(Object other) =>
      other is Edge &&
      other.source == source &&
      other.target == target &&
      other.kind == kind &&
      other.live == live;

  @override
  int get hashCode => Object.hash(Edge, source, target, kind, live);

  @override
  String toString() => 'Edge($source, $target, $kind, $live)';
}

final class const Note(
  final String text, {
  final Kind kind = .obsoletes,
  required final bool pinned,
}) {
  @override
  bool operator ==(Object other) =>
      other is Note &&
      other.text == text &&
      other.kind == kind &&
      other.pinned == pinned;

  @override
  int get hashCode => Object.hash(Note, text, kind, pinned);

  @override
  String toString() => 'Note($text, $kind, $pinned)';
}

String describe(Edge edge, [String separator = ' -> ']) =>
    edge.source + separator + edge.target;

Rate limit(
  Rate rate, [
  Rate low = const Rate._(-50),
  Rate high = const Rate._(50),
]) {
  if (rate < low) {
    return low;
  }
  if (rate > high) {
    return high;
  }
  return rate;
}

bool admits(
  Kind kind, [
  Option<Kind> wanted = const None<Kind>(),
  Mode mode = const Mode(true, .updates),
]) => switch (wanted) {
  None() => !mode.strict || kind == mode.kind,
  Some(value: final only) => only == kind,
};

bool wants(
  Kind kind, {
  Option<Kind> wanted = const Some<Kind>(Kind.updates),
  bool strict = false,
}) => admits(kind, wanted, Mode(strict, kind));

Note remark(String text, {Kind kind = .updates, bool pinned = false}) =>
    Note(text, kind: kind, pinned: pinned);

String plain(Edge edge) => describe(edge, ' -> ');

String dashed(Edge edge) => describe(edge, '--');

Edge link(String source, String target) => Edge(source, target, .updates, true);

Edge dead(String source, String target) =>
    Edge(source, target, .updates, false);

Rate limited(Rate rate) => limit(rate, Rate._(-50), Rate._(50));

bool admitsAny(Kind kind) =>
    admits(kind, const None<Kind>(), Mode(true, .updates));

bool wantsStrictly(Kind kind) =>
    wants(kind, wanted: Some<Kind>(Kind.updates), strict: true);

Note aside(String text) => remark(text, kind: .updates, pinned: false);

Note flagged(String text) => Note(text, kind: .obsoletes, pinned: true);

typedef Words = ValueSeq<String>;

final class const Box<T>(final ValueSeq<T> items) {
  @override
  bool operator ==(Object other) =>
      other is Box<Object?> && other.items == items;

  @override
  int get hashCode => Object.hash(Box, items);

  @override
  String toString() => 'Box($items)';
}

final class const Sheet(
  final String name, [
  final ValueSeq<String> rows = const .empty(),
  final ValueSet<String> tags = const .empty(),
  final ValueMap<String, Rate> notes = const .empty(),
]) {
  @override
  bool operator ==(Object other) =>
      other is Sheet &&
      other.name == name &&
      other.rows == rows &&
      other.tags == tags &&
      other.notes == notes;

  @override
  int get hashCode => Object.hash(Sheet, name, rows, tags, notes);

  @override
  String toString() => 'Sheet($name, $rows, $tags, $notes)';
}

ValueSeq<String> appended(
  String last, [
  ValueSeq<String> rest = const .empty(),
]) => rest + ValueSeq<String>([last]);

ValueSet<String> tagged(
  String tag, [
  ValueSet<String> others = const .empty(),
]) => others.union(ValueSet<String>([tag]));

ValueMap<String, Rate> rated(
  String key,
  Rate rate, [
  ValueMap<String, Rate> known = const .empty(),
]) => known.withEntry(key, rate);

String titled(String text, [String prefix = '']) => prefix + text;

Words worded([Words words = const .empty()]) => words;

ValueSeq<String> unpacked([Box<String> box = const Box<String>(.empty())]) =>
    box.items;

Option<ValueSeq<String>> chosen([
  Option<ValueSeq<String>> choice = const Some<ValueSeq<String>>(
    ValueSeq<String>.empty(),
  ),
]) => choice;

ValueSeq<String> alone(String last) => appended(last, .empty());

Sheet blank(String name) => Sheet(name, .empty(), .empty(), .empty());
