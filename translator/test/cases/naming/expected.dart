// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

enum Mode { default_, final_, other }

String urlOf(String host) => 'https://' + host;

String id(String text) => text;

bool isHTTPS(String url) => url == urlOf('localhost');

Mode x() => .final_;

Mode switch_(Mode mode) => switch (mode) {
  .default_ => .other,
  _ => .default_,
};

String with_(String final_, bool late_) => late_ ? final_ : '';

ValueSeq<String> rows(String row) => ValueSeq<String>([row]);

ValueSeq<String> firstRow(ValueSeq<ValueSeq<String>> rows_) =>
    rows_.isEmpty ? rows('') : rows_[0];

String longer(String text) {
  final String textPrime = text + text;
  final String textPrimePrime = textPrime + textPrime;
  return textPrimePrime;
}
