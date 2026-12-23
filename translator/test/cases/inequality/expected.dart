// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

enum Light { red, green }

final class Point {
  const Point(this.x, this.y);

  final String x;

  final String y;

  @override
  bool operator ==(Object other) =>
      other is Point && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(Point, x, y);

  @override
  String toString() => 'Point($x, $y)';
}

sealed class Shape {
  const Shape();
}

final class Dot extends Shape {
  const Dot();

  @override
  bool operator ==(Object other) => other is Dot;

  @override
  int get hashCode => (Dot).hashCode;

  @override
  String toString() => 'Dot()';
}

final class Line extends Shape {
  const Line(this.from, this.to);

  final Point from;

  final Point to;

  @override
  bool operator ==(Object other) =>
      other is Line && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(Line, from, to);

  @override
  String toString() => 'Line($from, $to)';
}

bool seqs(ValueSeq<String> a, ValueSeq<String> b) => a != b;

bool sets(ValueSet<String> a, ValueSet<String> b) => a != b;

bool maps(ValueMap<String, String> a, ValueMap<String, String> b) => a != b;

bool records(Point a, Point b) => a != b;

bool shapes(Shape a, Shape b) => a != b;

bool tuples((String, Light) a, (String, Light) b) => a != b;

bool integers(BigInt a, BigInt b) => a != b;

bool neither(Light light, ValueSeq<String> a, ValueSeq<String> b) =>
    !(light == Light.red) && !(a == b);
