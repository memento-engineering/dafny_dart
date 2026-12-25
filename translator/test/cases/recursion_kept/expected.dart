// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq, ValueSet;

extension type const Count._(int _value) implements int {
  /// Creates a [Count] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 1000`.
  factory(int value) {
    if (value >= 0 && value <= 1000) {
      return Count._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 1000, 'value');
  }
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

/// The number of nodes of [tree]. Neither call is a tail call.
///
/// Recursive: a large input can overflow the stack.
BigInt size(Tree tree) => switch (tree) {
  Leaf() => BigInt.zero,
  Node(:final left, :final right) => size(left) + BigInt.one + size(right),
};

/// Whether every one of [names] is [wanted]. The right side of && is no tail call.
///
/// Recursive: a large input can overflow the stack.
bool all(ValueSeq<String> names, String wanted) =>
    names.isEmpty || names[0] == wanted && all(names.sublist(1), wanted);

/// Recursive: a large input can overflow the stack.
BigInt total(ValueSeq<BigInt> values) {
  if (values.isEmpty) {
    return BigInt.zero;
  }
  final BigInt rest = total(values.sublist(1));
  if (rest < BigInt.zero) {
    return values[0];
  }
  return values[0] + rest;
}

/// The number of [flags], or zero for more than a thousand. The sum is a bounded integer.
///
/// Recursive: a large input can overflow the stack.
Count tally(ValueSeq<bool> flags) => flags.isEmpty || flags.length > 1000
    ? Count._(0)
    : Count._(1 + tally(flags.sublist(1)));

/// The [names] as a set. A union with the call on the left is not collected in a loop.
///
/// Recursive: a large input can overflow the stack.
ValueSet<String> distinct(ValueSeq<String> names) => names.isEmpty
    ? .empty()
    : distinct(names.sublist(1)).union(ValueSet<String>([names[0]]));

/// Zero. Each call has another type argument.
///
/// Recursive: a large input can overflow the stack.
Count nest<T>(T item, Count depth) => depth == 0
    ? Count._(0)
    : nest<ValueSeq<T>>(ValueSeq<T>([item]), Count._(depth - 1));

/// [names] without its elements. The attribute keeps the recursion.
///
/// Recursive: a large input can overflow the stack.
ValueSeq<String> drop(ValueSeq<String> names) =>
    names.isEmpty ? names : drop(names.sublist(1));

/// Zero. The call in the `var` is dropped, and Dafny still counts it.
///
/// Recursive: a large input can overflow the stack.
BigInt down(Count count) => count == 0 ? BigInt.zero : down(Count._(count - 1));

/// Whether [count] is even. Two functions that call each other are not marked.
bool isEven(Count count) => count == 0 ? true : isOdd(Count._(count - 1));

bool isOdd(Count count) => count == 0 ? false : isEven(Count._(count - 1));
