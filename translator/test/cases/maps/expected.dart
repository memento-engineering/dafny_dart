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

final class const Key(final String scope, final String name) {
  @override
  bool operator ==(Object other) =>
      other is Key && other.scope == scope && other.name == name;

  @override
  int get hashCode => Object.hash(Key, scope, name);

  @override
  String toString() => 'Key($scope, $name)';
}

ValueMap<String, String> nothing() => .empty();

ValueMap<String, String> one(String key, String value) =>
    ValueMap<String, String>({key: value});

ValueMap<String, bool> answers() =>
    ValueMap<String, bool>({'yes': true, 'no': false});

bool has(ValueMap<String, String> m, String key) => m.containsKey(key);

bool lacks(ValueMap<String, String> m, String key) => !m.containsKey(key);

String get(ValueMap<String, String> m, String key) =>
    m.containsKey(key) ? m[key] : '';

ValueMap<String, String> put(
  ValueMap<String, String> m,
  String key,
  String value,
) => m.withEntry(key, value);

ValueSet<String> keysOf(ValueMap<String, String> m) => m.keys;

BigInt size(ValueMap<String, String> m) => BigInt.from(m.length);

bool same(ValueMap<String, String> a, ValueMap<String, String> b) => a == b;

String find(ValueMap<Key, String> index, String scope, String name) =>
    index.containsKey(Key(scope, name)) ? index[Key(scope, name)] : '';

String byPath(
  ValueMap<ValueSeq<String>, String> index,
  ValueSeq<String> path,
) => index.containsKey(path) ? index[path] : '';

ValueMap<String, bool> mark(
  ValueSeq<String> names,
  ValueMap<String, bool> seen,
) {
  while (true) {
    if (names.isEmpty) {
      return seen;
    }
    (names, seen) = (
      names.sublist(1),
      seen.withEntry(names[0], seen.containsKey(names[0])),
    );
  }
}
