// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSet;

ValueSet<String> nothing() => .empty();

ValueSet<String> both(String a, String b) => ValueSet<String>([a, b]);

bool has(ValueSet<String> s, String wanted) => s.contains(wanted);

bool lacks(ValueSet<String> s, String wanted) => !s.contains(wanted);

ValueSet<String> either(ValueSet<String> a, ValueSet<String> b) => a.union(b);

ValueSet<String> shared(ValueSet<String> a, ValueSet<String> b) =>
    a.intersection(b);

ValueSet<String> without(ValueSet<String> a, ValueSet<String> b) =>
    a.difference(b);

ValueSet<String> onlyOne(ValueSet<String> a, ValueSet<String> b) =>
    a.union(b).difference(a.intersection(b));

bool within(ValueSet<String> a, ValueSet<String> b) => a.isSubsetOf(b);

bool same(ValueSet<String> a, ValueSet<String> b) => a == b;

bool isPair(ValueSet<String> s) => s.length == 2;

BigInt size(ValueSet<String> s) => BigInt.from(s.length);

ValueSet<ValueSet<String>> groups(ValueSet<String> a, ValueSet<String> b) =>
    ValueSet<ValueSet<String>>([a, b, a.union(b)]);

ValueSet<String> grow(ValueSet<String> seen, ValueSet<String> frontier) =>
    frontier.isSubsetOf(seen) ? seen : seen.union(frontier);
