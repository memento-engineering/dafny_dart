// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

extension type const Side._(int _value) implements int {
  /// Creates a [Side] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `1 <= value <= 1000`.
  factory(int value) {
    if (value >= 1 && value <= 1000) {
      return Side._(value);
    }
    throw RangeError.range(value, 1, 1000, 'value');
  }
}

/// One document of a register.
final class const Entry({
  /// The name it is cited by.
  required final String slug,
  required final String file,
  required final bool pinned,
}) {
  @override
  bool operator ==(Object other) =>
      other is Entry &&
      other.slug == slug &&
      other.file == file &&
      other.pinned == pinned;

  @override
  int get hashCode => Object.hash(Entry, slug, file, pinned);

  @override
  String toString() => 'Entry($slug, $file, $pinned)';
}

final class const Edge(
  final String source,
  final String target, {
  required final bool live,
}) {
  @override
  bool operator ==(Object other) =>
      other is Edge &&
      other.source == source &&
      other.target == target &&
      other.live == live;

  @override
  int get hashCode => Object.hash(Edge, source, target, live);

  @override
  String toString() => 'Edge($source, $target, $live)';
}

sealed class const Shape();

final class const Dot() extends Shape {
  @override
  bool operator ==(Object other) => other is Dot;

  @override
  int get hashCode => (Dot).hashCode;

  @override
  String toString() => 'Dot()';
}

final class const Box({required final Side width, required final Side height})
    extends Shape {
  @override
  bool operator ==(Object other) =>
      other is Box && other.width == width && other.height == height;

  @override
  int get hashCode => Object.hash(Box, width, height);

  @override
  String toString() => 'Box($width, $height)';
}

Entry make(String slug, {required String file}) =>
    Entry(slug: slug, file: file, pinned: false);

Entry pin(Entry entry) =>
    Entry(slug: entry.slug, file: entry.file, pinned: true);

Edge link(String source, String target, {required bool live}) =>
    Edge(source, target, live: live);

Edge loop(String slug) => link(slug, slug, live: true);

Shape square(Side side) => Box(width: side, height: side);

bool isWide(Shape shape) => switch (shape) {
  Dot() => false,
  Box(:final width, :final height) => width > height,
};

T pick<T>({required T first, required T second, required bool wantFirst}) =>
    wantFirst ? first : second;

String slugOr(Entry entry, {required String fallback}) =>
    pick<String>(first: entry.slug, second: fallback, wantFirst: entry.pinned);

/// Whether one of [names] is [wanted]. A named parameter of a loop.
bool has(ValueSeq<String> names, {required String wanted}) {
  while (true) {
    if (names.isEmpty) {
      return false;
    }
    if (names[0] == wanted) {
      return true;
    }
    names = names.sublist(1);
  }
}
