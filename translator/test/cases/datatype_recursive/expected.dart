// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

sealed class const Stack<T>();

final class const Empty<T>() extends Stack<T> {
  @override
  bool operator ==(Object other) => other is Empty<Object?>;

  @override
  int get hashCode => (Empty).hashCode;

  @override
  String toString() => 'Empty()';
}

final class const Push<T>(final T top, final Stack<T> rest) extends Stack<T> {
  @override
  bool operator ==(Object other) =>
      other is Push<Object?> && other.top == top && other.rest == rest;

  @override
  int get hashCode => Object.hash(Push, top, rest);

  @override
  String toString() => 'Push($top, $rest)';
}

sealed class const Tree();

final class const Leaf() extends Tree {
  @override
  bool operator ==(Object other) => other is Leaf;

  @override
  int get hashCode => (Leaf).hashCode;

  @override
  String toString() => 'Leaf()';
}

final class const Node(final Tree left, final String name, final Tree right)
    extends Tree {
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

BigInt depth<T>(Stack<T> stack) {
  BigInt acc = BigInt.zero;
  while (true) {
    switch (stack) {
      case Empty():
        return acc;
      case Push(:final rest):
        acc += BigInt.one;
        stack = rest;
        continue;
    }
  }
}

T second<T>(Stack<T> stack, T fallback) => switch (stack) {
  Push(rest: Push(top: final second_)) => second_,
  _ => fallback,
};

/// Recursive: a large input can overflow the stack.
bool holds(Tree tree, String wanted) => switch (tree) {
  Leaf() => false,
  Node(:final left, :final name, :final right) =>
    name == wanted || holds(left, wanted) || holds(right, wanted),
};

/// Recursive: a large input can overflow the stack.
ValueSeq<String> labels(Tree tree) => switch (tree) {
  Leaf() => .empty(),
  Node(:final left, :final name, :final right) =>
    labels(left) + ValueSeq<String>([name]) + labels(right),
};

/// Recursive: a large input can overflow the stack.
Tree mirror(Tree tree) => switch (tree) {
  Leaf() => const Leaf(),
  Node(:final left, :final name, :final right) => Node(
    mirror(right),
    name,
    mirror(left),
  ),
};
