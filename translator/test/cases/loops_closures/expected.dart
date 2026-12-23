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
  while (true) {
    if (groups.isEmpty) {
      return .empty();
    }
    if (wanted.every((name) => groups[0].contains(name))) {
      return groups[0];
    }
    groups = groups.sublist(1);
  }
}

/// Whether each of [groups] shares a name with the one before it, [previous] at first.
bool chained(
  ValueSeq<ValueSet<String>> groups,
  ValueSet<String> previous,
  bool holds,
) {
  while (true) {
    if (groups.isEmpty) {
      return holds;
    }
    (groups, previous, holds) = (
      groups.sublist(1),
      groups[0],
      holds && groups[0].any((name) => previous.contains(name)),
    );
  }
}

/// [names] less every name in one of [bans].
ValueSet<String> unbanned(
  ValueSet<String> names,
  ValueSeq<ValueSet<String>> bans,
) {
  while (true) {
    if (bans.isEmpty) {
      return names;
    }
    (names, bans) = (
      ValueSet<String>([
        for (final name in names)
          if (!bans[0].contains(name)) name,
      ]),
      bans.sublist(1),
    );
  }
}

/// How many of [groups] hold every one of [wanted].
BigInt covering(ValueSeq<ValueSet<String>> groups, ValueSeq<String> wanted) {
  BigInt acc = BigInt.zero;
  while (true) {
    if (groups.isEmpty) {
      return acc;
    }
    acc += wanted.every((name) => groups[0].contains(name))
        ? BigInt.one
        : BigInt.zero;
    groups = groups.sublist(1);
  }
}
