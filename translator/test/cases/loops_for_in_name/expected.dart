// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

String item(String name) => name + '!';

String marked(ValueSeq<String> names) {
  String acc = '';
  while (true) {
    if (names.isEmpty) {
      return acc;
    }
    acc += item(names[0]);
    names = names.sublist(1);
  }
}
