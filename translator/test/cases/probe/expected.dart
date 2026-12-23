// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

/// A shape and its area class.
library;

extension type Side._(int _value) implements int {
  /// Creates a [Side] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 9007199254740991`.
  Side(int value)
    : this._(
        RangeError.checkValueInInterval(value, 0, 9007199254740991, 'value'),
      );
}

/// A flat shape.
sealed class Shape {
  const Shape();
}

final class Square extends Shape {
  const Square(this.side);

  final Side side;

  @override
  bool operator ==(Object other) => other is Square && other.side == side;

  @override
  int get hashCode => Object.hash(Square, side);

  @override
  String toString() => 'Square($side)';
}

final class Rect extends Shape {
  const Rect(this.w, this.h);

  final Side w;

  final Side h;

  @override
  bool operator ==(Object other) =>
      other is Rect && other.w == w && other.h == h;

  @override
  int get hashCode => Object.hash(Rect, w, h);

  @override
  String toString() => 'Rect($w, $h)';
}

final class Empty extends Shape {
  const Empty();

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
