// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq, ValueSet;

(bool, String) swap((String, bool) pair) => (pair.$2, pair.$1);

String third((String, bool, String) triple) => triple.$3;

(ValueSeq<String>, ValueSeq<String>) split(ValueSeq<String> names) =>
    names.isEmpty
    ? (ValueSeq<String>.empty(), ValueSeq<String>.empty())
    : (ValueSeq<String>([names[0]]), names.sublist(1));

String head(ValueSeq<String> names) {
  final (ValueSeq<String> first, _) = split(names);
  if (first.isEmpty) {
    return '';
  }
  return first[0];
}

bool same((String, bool) a, (String, bool) b) => a == b;

String lookup(ValueSeq<(String, String)> pairs, String key) {
  while (true) {
    if (pairs.isEmpty) {
      return '';
    }
    if (pairs[0].$1 == key) {
      return pairs[0].$2;
    }
    pairs = pairs.sublist(1);
  }
}

String classify((bool, bool) pair) => switch (pair) {
  (true, true) => 'both',
  (true, false) => 'first',
  (false, true) => 'second',
  (false, false) => 'neither',
};

ValueSet<String> firsts(ValueSet<(String, String)> pairs) =>
    ValueSet<String>([for (final pair in pairs) pair.$1]);
