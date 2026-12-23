// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq;

String greeting() => 'hello';

String nothing() => '';

String quotes() => 'it\'s "quoted"';

String dollar() => 'cost: \$5 \${total}';

String controls() => 'tab\there\nline\r\u{0}end';

String backslash() => 'C:\\temp';

String escaped() => 'caf\u{E9} \u{1F600}';

String written() => 'na\u{EF}ve \u{2603}';

String verbatim() => 'a "quoted" \\n';

bool isAccepted(String status) => status == 'accepted';

bool differ(String a, String b) => a != b;

String join(String a, String b) => a + '/' + b;

String kind(String status) => switch (status) {
  'accepted' => 'binding',
  'it\'s' => 'quoted',
  _ => 'unknown',
};

bool listed(String status, ValueSeq<String> known) => known.contains(status);
