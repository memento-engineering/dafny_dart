// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq, ValueSet;

/// The first of [groups] that holds every one of [wanted], or the empty set.
ValueSet<String> firstCovering(
  ValueSeq<ValueSet<String>> groups,
  ValueSeq<String> wanted,
) {
  for (final item in groups) {
    if (wanted.every((name) => item.contains(name))) {
      return item;
    }
  }
  return .empty();
}

/// Whether each of [groups] shares a name with the one before it, [previous] at first.
bool chained(
  ValueSeq<ValueSet<String>> groups,
  ValueSet<String> previous,
  bool holds,
) {
  for (final item in groups) {
    (previous, holds) = (
      item,
      holds && item.any((name) => previous.contains(name)),
    );
  }
  return holds;
}

/// [names] less every name in one of [bans].
ValueSet<String> unbanned(
  ValueSet<String> names,
  ValueSeq<ValueSet<String>> bans,
) {
  for (final item in bans) {
    names = ValueSet<String>([
      for (final name in names)
        if (!item.contains(name)) name,
    ]);
  }
  return names;
}

/// How many of [groups] hold every one of [wanted].
BigInt covering(ValueSeq<ValueSet<String>> groups, ValueSeq<String> wanted) {
  BigInt acc = BigInt.zero;
  for (final item in groups) {
    acc += wanted.every((name) => item.contains(name))
        ? BigInt.one
        : BigInt.zero;
  }
  return acc;
}
