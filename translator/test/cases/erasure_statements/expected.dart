// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

ValueSeq<String> reveals(ValueSeq<String> names) =>
    names.length > 1 ? ValueSeq<String>.empty() : names;

ValueSeq<String> assertsBy(ValueSeq<String> names) => names;

String calls(ValueSeq<String> names) =>
    names.isEmpty || names.length > 2 ? '' : names[0];

bool picks(ValueSet<String> names) => names.isEmpty ? false : true;

ValueSeq<String> drops(ValueSeq<String> names) => names;

ValueSeq<String> _repeated(String name, BigInt times) => times == BigInt.zero
    ? ValueSeq<String>.empty()
    : ValueSeq<String>([name]) + _repeated(name, times - BigInt.one);

ValueSeq<String> joined(String name) => _repeated(name, BigInt.from(3));
