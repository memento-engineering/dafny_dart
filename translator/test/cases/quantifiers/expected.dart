// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart'
    show ValueMap, ValueSeq, ValueSet;

final class const Edge(
  final String source,
  final String target,
  final bool live,
) {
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

bool allAllowed(ValueSeq<String> names, ValueSet<String> allowed) =>
    names.every((name) => allowed.contains(name));

bool anyBlank(ValueSeq<String> names) => names.any((name) => name == '');

bool disjoint(ValueSet<String> a, ValueSet<String> b) =>
    a.every((name) => !b.contains(name));

bool anyLive(ValueSet<Edge> edges) => edges.any((edge) => edge.live);

bool allFilled(ValueMap<String, String> index) =>
    index.keys.every((key) => index[key] != '');

bool keysKnown(ValueMap<String, String> index, ValueSet<String> known) =>
    index.keys.every((key) => known.contains(key));

bool covers(ValueSeq<String> a, ValueSeq<String> b) =>
    b.every((wanted) => a.any((name) => name == wanted));

ValueSet<String> targets(ValueSeq<Edge> edges) =>
    ValueSet<String>([for (final edge in edges) edge.target]);

ValueSet<String> liveTargets(ValueSeq<Edge> edges) => ValueSet<String>([
  for (final edge in edges)
    if (edge.live) edge.target,
]);

ValueSet<String> kept(ValueSet<String> names, ValueSet<String> banned) =>
    ValueSet<String>([
      for (final name in names)
        if (!banned.contains(name)) name,
    ]);

ValueSet<Edge> reversed(ValueSet<Edge> edges) => ValueSet<Edge>([
  for (final edge in edges) Edge(edge.target, edge.source, edge.live),
]);
