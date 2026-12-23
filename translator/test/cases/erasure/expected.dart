// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

/// A name with an origin that only proofs can see.
final class const Tagged(final String name) {
  @override
  bool operator ==(Object other) => other is Tagged && other.name == name;

  @override
  int get hashCode => Object.hash(Tagged, name);

  @override
  String toString() => 'Tagged($name)';
}

Tagged make(String name) => Tagged(name);

String nameOf(Tagged tagged) => tagged.name;

Tagged rename(Tagged tagged, String name) => Tagged(name);

/// The first of [names], which must not be empty.
String _head(ValueSeq<String> names) => names[0];

String headOr(ValueSeq<String> names, String fallback) =>
    names.isEmpty ? fallback : _head(names);

ValueSeq<String> twice(ValueSeq<String> names) {
  final ValueSeq<String> doubled = names + names;
  return doubled;
}
