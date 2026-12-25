// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq, ValueSet;

/// Every one of [names], once.
ValueSet<String> distinct(ValueSeq<String> names) {
  ValueSet<String> acc = .empty();
  for (final item in names) {
    acc = acc.union(ValueSet<String>([item]));
  }
  return acc;
}

/// Every one of [names], and then [others].
ValueSet<String> distinctAnd(ValueSeq<String> names, ValueSet<String> others) {
  ValueSet<String> acc = .empty();
  for (final item in names) {
    acc = acc.union(ValueSet<String>([item]));
  }
  return acc.union(others);
}

/// Every one of [names] but [unwanted], once. One branch only calls.
ValueSet<String> except(ValueSeq<String> names, String unwanted) {
  ValueSet<String> acc = .empty();
  for (final item in names) {
    if (item == unwanted) {
      continue;
    }
    acc = acc.union(ValueSet<String>([item]));
  }
  return acc;
}

/// What is left of [start] without [names].
ValueSet<String> without(ValueSeq<String> names, ValueSet<String> start) {
  ValueSet<String> acc = .empty();
  for (final item in names) {
    acc = acc.union(ValueSet<String>([item]));
  }
  return start.difference(acc);
}

/// The empty set without [names]. Under a difference the empty base is written out.
ValueSet<String> nothing(ValueSeq<String> names) {
  ValueSet<String> acc = .empty();
  for (final item in names) {
    acc = acc.union(ValueSet<String>([item]));
  }
  return ValueSet<String>.empty().difference(acc);
}

/// Every one of [names], the last one first. The call is on the left.
///
/// Recursive: a large input can overflow the stack.
ValueSet<String> backwards(ValueSeq<String> names) => names.isEmpty
    ? .empty()
    : backwards(names.sublist(1)).union(ValueSet<String>([names[0]]));

/// Every one of [names], with [last] in front of what follows it. The call is on either side.
///
/// Recursive: a large input can overflow the stack.
ValueSet<String> eitherSide(ValueSeq<String> names, String last) {
  if (names.isEmpty) {
    return .empty();
  }
  if (names[0] == last) {
    return ValueSet<String>([names[0]])
        .union(eitherSide(names.sublist(1), last));
  }
  return eitherSide(names.sublist(1), last).union(ValueSet<String>([names[0]]));
}
