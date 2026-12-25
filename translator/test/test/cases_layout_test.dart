@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

/// The lines every expected.dart starts with, for a case with these [options].
String headerFor(List<String> options) {
  final strings = options.contains('--code-points')
      ? '// Strings: code points\n'
      : '';
  return '''
// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
$strings//
// ignore_for_file: prefer_interpolation_to_compose_strings
''';
}

void main() {
  final cases = Directory('cases').listSync().whereType<Directory>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  test('there are cases', () {
    expect(cases, isNotEmpty);
  });

  for (final directory in cases) {
    final name = directory.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    final dart = File('${directory.path}/expected.dart');
    final refusal = File('${directory.path}/expected.refusal');
    final optionsFile = File('${directory.path}/translate.options');
    final optionLines = optionsFile.existsSync()
        ? optionsFile
              .readAsLinesSync()
              .where((line) => line.trim().isNotEmpty)
              .toList()
        : const <String>[];
    final options = [
      for (final line in optionLines) ...line.trim().split(RegExp(r'\s+')),
    ];

    group(name, () {
      test('has an input and exactly one expectation', () {
        expect(File('${directory.path}/input.dfy').existsSync(), isTrue);
        expect(
          dart.existsSync() != refusal.existsSync(),
          isTrue,
          reason: 'expected.dart or expected.refusal, not both',
        );
        final names = directory
            .listSync()
            .map((entity) => entity.uri.pathSegments.last)
            .toSet();
        expect(
          names.difference({
            'input.dfy',
            'expected.dart',
            'expected.refusal',
            'translate.options',
            'analysis_options.yaml',
          }),
          isEmpty,
        );
      });

      if (optionsFile.existsSync()) {
        test('has its options on one line', () {
          expect(optionLines, hasLength(1));
        });
      }

      if (dart.existsSync()) {
        test('starts with the generated header', () {
          expect(
            dart.readAsStringSync(),
            startsWith('${headerFor(options)}\n'),
          );
        });
      }

      if (refusal.existsSync()) {
        test('is named refuse_ and expects positions and messages', () {
          expect(name, startsWith('refuse_'));
          final lines = refusal
              .readAsLinesSync()
              .where((line) => line.isNotEmpty)
              .toList();
          final messages = lines
              .where((l) => l.startsWith('Dart backend: unsupported '))
              .toList();
          expect(messages, isNotEmpty);
          expect(messages.toSet(), hasLength(messages.length));
          final positions = lines.where((l) => l.startsWith('input.dfy('));
          expect(positions, isNotEmpty);
          expect(lines, hasLength(positions.length + messages.length));
        });
      }
    });
  }
}
