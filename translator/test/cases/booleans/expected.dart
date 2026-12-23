// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

bool always() => true;

bool both(bool a, bool b) => a && b;

bool either(bool a, bool b) => a || b;

bool not(bool a) => !a;

bool neither(bool a, bool b) => !(a || b);

bool mixed(bool a, bool b, bool c) => (a || b) && !c;

bool implies(bool a, bool b) => !a || b;

bool followsFrom(bool a, bool b) => !b || a;

bool same(bool a, bool b) => a == b;

bool differ(bool a, bool b) => a != b;

bool chain(bool a, bool b, bool c) => !a || (!b || c);

bool unless(bool a, bool b) => a || b;

bool agree(String x, String y, String z) => (x == y) == (y == z);

bool firstIsNamed(ValueSeq<String> names) => names.isEmpty || names[0] != '';

bool firstIsNamedToo(ValueSeq<String> names) => names.isEmpty || names[0] != '';

bool notEmpty(ValueSeq<String> names) => names.isNotEmpty;
