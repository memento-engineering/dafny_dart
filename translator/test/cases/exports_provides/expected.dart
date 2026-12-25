// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq, ValueSet;

enum Kind { obsoletes, updates }

sealed class const Light();

final class const _Red() extends Light {
  @override
  bool operator ==(Object other) => other is _Red;

  @override
  int get hashCode => (_Red).hashCode;

  @override
  String toString() => '_Red()';
}

final class const _Amber() extends Light {
  @override
  bool operator ==(Object other) => other is _Amber;

  @override
  int get hashCode => (_Amber).hashCode;

  @override
  String toString() => '_Amber()';
}

final class const _Green() extends Light {
  @override
  bool operator ==(Object other) => other is _Green;

  @override
  int get hashCode => (_Green).hashCode;

  @override
  String toString() => '_Green()';
}

final class const Stamp(final Light light, final Kind kind) {
  @override
  bool operator ==(Object other) =>
      other is Stamp && other.light == light && other.kind == kind;

  @override
  int get hashCode => Object.hash(Stamp, light, kind);

  @override
  String toString() => 'Stamp($light, $kind)';
}

/// A graph that only this library can build.
final class const Graph._(
  /// The names of its nodes.
  final ValueSeq<String> _nodes, {
  required final Kind _kind,
  required final bool _final_,
  final ValueSet<String> _tags = const .empty(),
}) {
  @override
  bool operator ==(Object other) =>
      other is Graph &&
      other._nodes == _nodes &&
      other._kind == _kind &&
      other._final_ == _final_ &&
      other._tags == _tags;

  @override
  int get hashCode => Object.hash(Graph, _nodes, _kind, _final_, _tags);

  @override
  String toString() => 'Graph($_nodes, $_kind, $_final_, $_tags)';
}

sealed class const Shape() {
  String get _name;
}

final class const _Circle(
  @override final String _name, [
  final bool _filled = true,
]) extends Shape {
  @override
  bool operator ==(Object other) =>
      other is _Circle && other._name == _name && other._filled == _filled;

  @override
  int get hashCode => Object.hash(_Circle, _name, _filled);

  @override
  String toString() => '_Circle($_name, $_filled)';
}

final class const _Square(
  @override final String _name, {
  required final String _final_,
}) extends Shape {
  @override
  bool operator ==(Object other) =>
      other is _Square && other._name == _name && other._final_ == _final_;

  @override
  int get hashCode => Object.hash(_Square, _name, _final_);

  @override
  String toString() => '_Square($_name, $_final_)';
}

sealed class const Token();

final class const _Token() extends Token {
  @override
  bool operator ==(Object other) => other is _Token;

  @override
  int get hashCode => (_Token).hashCode;

  @override
  String toString() => '_Token()';
}

final class const Box<T>._(final T _value) {
  @override
  bool operator ==(Object other) =>
      other is Box<Object?> && other._value == _value;

  @override
  int get hashCode => Object.hash(Box, _value);

  @override
  String toString() => 'Box($_value)';
}

Graph build(ValueSeq<String> names, Kind kind) =>
    Graph._(names, kind: kind, final_: false, tags: .empty());

Graph tag(Graph graph, String mark) => Graph._(
  graph._nodes,
  kind: graph._kind,
  final_: graph._final_,
  tags: graph._tags.union(ValueSet<String>([mark])),
);

Graph settle(Graph graph) =>
    Graph._(graph._nodes, kind: graph._kind, final_: true, tags: graph._tags);

ValueSeq<String> nodesOf(Graph graph) => graph._nodes;

Kind kindOf(Graph graph) => switch (graph) {
  Graph(_kind: final kind) => kind,
};

bool isFinal(Graph graph) => graph._final_;

bool hasTag(Graph graph, String mark) => graph._tags.contains(mark);

Shape round(String name, bool filled) => _Circle(name, filled);

Shape boxed(String name, String mark) => _Square(name, final_: mark);

String nameOf(Shape shape) => shape._name;

bool isRound(Shape shape) => shape is _Circle;

String describe(Shape shape) => switch (shape) {
  _Circle(_name: final name, _filled: final filled) =>
    filled ? name : 'ring ' + name,
  _Square(_name: final name, _final_: final final_) => name + final_,
};

Light start() => const _Red();

Light next(Light light) => switch (light) {
  _Red() => const _Green(),
  _Amber() => const _Red(),
  _Green() => const _Amber(),
};

bool isGo(Light light) => light is _Green;

bool isStop(Light light) => light == const _Red();

Stamp stamped(Light light, Kind kind) => Stamp(light, kind);

Light lightOf(Stamp stamp) => stamp.light;

Token issue() => const _Token();

String punch(Token token) => switch (token) {
  _Token() => 'punched',
};

Box<T> wrap<T>(T item) => Box<T>._(item);

T unwrap<T>(Box<T> box) => box._value;
