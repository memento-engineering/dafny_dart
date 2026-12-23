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

bool allKnown(ValueSeq<String> names, ValueSet<String> known) =>
    names.every((name) => known.contains(name));

bool someLoop(ValueSeq<Edge> edges) =>
    edges.any((edge) => edge.source == edge.target);

bool noneLive(ValueSeq<Edge> edges) => !edges.any((edge) => edge.live);

ValueSet<String> liveFrom(ValueSet<Edge> edges, String start) =>
    ValueSet<String>([
      for (final edge in edges)
        if (edge.live && edge.source == start) edge.target,
    ]);

ValueSet<String> looseTargets(ValueSeq<Edge> edges, String start) =>
    ValueSet<String>([
      for (final edge in edges)
        if (edge.live || edge.source == start) edge.target,
    ]);

ValueSet<String> filled(ValueMap<String, String> index) => ValueSet<String>([
  for (final key in index.keys)
    if (index[key] != '') key,
]);

ValueSet<String> values(ValueMap<String, String> index) =>
    ValueSet<String>([for (final key in index.keys) index[key]]);

ValueSet<String> rest(ValueSeq<String> names) => names.isEmpty
    ? .empty()
    : ValueSet<String>([
        for (final name in names.sublist(1))
          if (name != names[0]) name,
      ]);
