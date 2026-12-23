// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

String first(String text) => text + second('');

String second(String text) =>
    text == '' ? '-' : _third(ValueSeq<String>([text]));

String _third(ValueSeq<String> texts) => texts[0];
