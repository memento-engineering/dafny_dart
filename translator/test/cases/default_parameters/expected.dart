// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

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
