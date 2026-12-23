// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

ValueSeq<String> nothing() => .empty();

ValueSeq<String> two(String a, String b) => ValueSeq<String>([a, b]);

String first(ValueSeq<String> s) => s.isEmpty ? '' : s[0];

ValueSeq<String> rest(ValueSeq<String> s) => s.isEmpty ? s : s.sublist(1);

ValueSeq<String> firstTwo(ValueSeq<String> s) =>
    s.length < 2 ? s : s.sublist(0, 2);

ValueSeq<String> inner(ValueSeq<String> s) =>
    s.length < 2 ? .empty() : s.sublist(1, s.length - 1);

ValueSeq<String> join(ValueSeq<String> a, ValueSeq<String> b) => a + b;

bool has(ValueSeq<String> s, String wanted) => s.contains(wanted);

bool lacks(ValueSeq<String> s, String wanted) => !s.contains(wanted);

bool same(ValueSeq<String> a, ValueSeq<String> b) => a == b;

ValueSeq<String> reversed(ValueSeq<String> s) {
  ValueSeq<String> acc = .empty();
  while (true) {
    if (s.isEmpty) {
      return acc;
    }
    acc = ValueSeq<String>([s[0]]) + acc;
    s = s.sublist(1);
  }
}

ValueSeq<String> flat(ValueSeq<ValueSeq<String>> table) {
  ValueSeq<String> acc = .empty();
  while (true) {
    if (table.isEmpty) {
      return acc;
    }
    acc += table[0];
    table = table.sublist(1);
  }
}

ValueSeq<ValueSeq<String>> grid(ValueSeq<String> a, ValueSeq<String> b) =>
    ValueSeq<ValueSeq<String>>([a, b, a + b]);
