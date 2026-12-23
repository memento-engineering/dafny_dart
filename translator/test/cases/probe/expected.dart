// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

/// A shape and its area class.
library;

import 'package:dafny_values/dafny_values.dart';

extension type const Side._(int _value) implements int {
  /// Creates a [Side] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 9_007_199_254_740_991`.
  factory(int value) {
    if (value >= 0 && value <= 9_007_199_254_740_991) {
      return Side._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 9_007_199_254_740_991, 'value');
  }
}

/// A flat shape.
sealed class const Shape();

final class const Square(final Side side) extends Shape {
  @override
  bool operator ==(Object other) => other is Square && other.side == side;

  @override
  int get hashCode => Object.hash(Square, side);

  @override
  String toString() => 'Square($side)';
}

final class const Rect(final Side w, final Side h) extends Shape {
  @override
  bool operator ==(Object other) =>
      other is Rect && other.w == w && other.h == h;

  @override
  int get hashCode => Object.hash(Rect, w, h);

  @override
  String toString() => 'Rect($w, $h)';
}

final class const Empty() extends Shape {
  @override
  bool operator ==(Object other) => other is Empty;

  @override
  int get hashCode => (Empty).hashCode;

  @override
  String toString() => 'Empty()';
}

/// Whether [s] has no area.
bool isEmpty(Shape s) => switch (s) {
  Square(:final side) => side == 0,
  Rect(:final w, :final h) => w == 0 || h == 0,
  Empty() => true,
};
