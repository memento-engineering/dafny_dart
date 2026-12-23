// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq, ValueSet;

ValueSeq<String> reveals(ValueSeq<String> names) =>
    names.length > 1 ? .empty() : names;

ValueSeq<String> assertsBy(ValueSeq<String> names) => names;

String calls(ValueSeq<String> names) =>
    names.isEmpty || names.length > 2 ? '' : names[0];

bool picks(ValueSet<String> names) => names.isEmpty ? false : true;

ValueSeq<String> drops(ValueSeq<String> names) => names;

ValueSeq<String> _repeated(String name, BigInt times) {
  ValueSeq<String> acc = .empty();
  while (true) {
    if (times == BigInt.zero) {
      return acc;
    }
    acc += ValueSeq<String>([name]);
    times = times - BigInt.one;
  }
}

ValueSeq<String> joined(String name) => _repeated(name, BigInt.from(3));
