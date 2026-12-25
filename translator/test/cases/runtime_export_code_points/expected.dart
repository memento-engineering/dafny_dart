// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
// Strings: code points
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

enum Kind { updates, obsoletes, cites }

ValueString _label(Kind kind) => switch (kind) {
  .updates => ValueString('changes'),
  .obsoletes => ValueString('changes'),
  .cites => ValueString('names'),
};

bool sameLabel(Kind a, Kind b) => _label(a) == _label(b);

bool allLabelled(ValueSeq<Kind> kinds, Kind wanted) =>
    kinds.every((kind) => sameLabel(kind, wanted));
