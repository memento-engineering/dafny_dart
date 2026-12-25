// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

final class const Edge(final String source, final String target) {
  @override
  bool operator ==(Object other) =>
      other is Edge && other.source == source && other.target == target;

  @override
  int get hashCode => Object.hash(Edge, source, target);

  @override
  String toString() => 'Edge($source, $target)';
}

/// The source of each of [edges], in order.
ValueSeq<String> sources(ValueSeq<Edge> edges) {
  ValueSeq<String> acc = .empty();
  for (final item in edges) {
    acc += ValueSeq<String>([item.source]);
  }
  return acc;
}

/// The [edges] that start at [source], in order. One branch only calls.
ValueSeq<Edge> from(ValueSeq<Edge> edges, String source) {
  ValueSeq<Edge> acc = .empty();
  for (final item in edges) {
    if (item.source == source) {
      acc += ValueSeq<Edge>([item]);
      continue;
    }
  }
  return acc;
}

/// The rows of [table] one after the other, and then [last].
ValueSeq<String> flat(ValueSeq<ValueSeq<String>> table, ValueSeq<String> last) {
  ValueSeq<String> acc = .empty();
  for (final item in table) {
    acc += item;
  }
  return acc + last;
}

/// [names] from the last to the first.
ValueSeq<String> reversed(ValueSeq<String> names) {
  ValueSeq<String> acc = .empty();
  for (final item in names) {
    acc = ValueSeq<String>([item]) + acc;
  }
  return acc;
}

/// [first], and then the rows of [table] from the last to the first.
ValueSeq<String> stacked(
  ValueSeq<ValueSeq<String>> table,
  ValueSeq<String> first,
) {
  ValueSeq<String> acc = .empty();
  for (final item in table) {
    acc = item + acc;
  }
  return first + acc;
}

/// [names] as a path, each followed by a slash, and then a dot.
String path(ValueSeq<String> names) {
  String acc = '';
  for (final item in names) {
    acc += item + '/';
  }
  return acc + '.';
}

/// [names] joined from the last to the first.
String backwards(ValueSeq<String> names) {
  String acc = '';
  for (final item in names) {
    acc = item + acc;
  }
  return acc;
}
