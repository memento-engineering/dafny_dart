// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

sealed class Stack<T> {
  const Stack();
}

final class Empty<T> extends Stack<T> {
  const Empty();

  @override
  bool operator ==(Object other) => other is Empty<Object?>;

  @override
  int get hashCode => (Empty).hashCode;

  @override
  String toString() => 'Empty()';
}

final class Push<T> extends Stack<T> {
  const Push(this.top, this.rest);

  final T top;

  final Stack<T> rest;

  @override
  bool operator ==(Object other) =>
      other is Push<Object?> && other.top == top && other.rest == rest;

  @override
  int get hashCode => Object.hash(Push, top, rest);

  @override
  String toString() => 'Push($top, $rest)';
}

sealed class Tree {
  const Tree();
}

final class Leaf extends Tree {
  const Leaf();

  @override
  bool operator ==(Object other) => other is Leaf;

  @override
  int get hashCode => (Leaf).hashCode;

  @override
  String toString() => 'Leaf()';
}

final class Node extends Tree {
  const Node(this.left, this.name, this.right);

  final Tree left;

  final String name;

  final Tree right;

  @override
  bool operator ==(Object other) =>
      other is Node &&
      other.left == left &&
      other.name == name &&
      other.right == right;

  @override
  int get hashCode => Object.hash(Node, left, name, right);

  @override
  String toString() => 'Node($left, $name, $right)';
}

BigInt depth<T>(Stack<T> stack) => switch (stack) {
  Empty() => BigInt.zero,
  Push(:final rest) => BigInt.one + depth<T>(rest),
};

T second<T>(Stack<T> stack, T fallback) => switch (stack) {
  Push(rest: Push(top: final second_)) => second_,
  _ => fallback,
};

bool holds(Tree tree, String wanted) => switch (tree) {
  Leaf() => false,
  Node(:final left, :final name, :final right) =>
    name == wanted || holds(left, wanted) || holds(right, wanted),
};

ValueSeq<String> labels(Tree tree) => switch (tree) {
  Leaf() => ValueSeq<String>.empty(),
  Node(:final left, :final name, :final right) =>
    labels(left) + ValueSeq<String>([name]) + labels(right),
};

Tree mirror(Tree tree) => switch (tree) {
  Leaf() => const Leaf(),
  Node(:final left, :final name, :final right) => Node(
    mirror(right),
    name,
    mirror(left),
  ),
};
