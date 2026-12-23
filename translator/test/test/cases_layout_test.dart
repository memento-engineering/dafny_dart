@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

/// The lines every expected.dart starts with.
const header = '''
// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings
''';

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
          names.difference({'input.dfy', 'expected.dart', 'expected.refusal'}),
          isEmpty,
        );
      });

      if (dart.existsSync()) {
        test('starts with the generated header', () {
          expect(dart.readAsStringSync(), startsWith('$header\n'));
        });
      }

      if (refusal.existsSync()) {
        test('is named refuse_ and expects positions and one message', () {
          expect(name, startsWith('refuse_'));
          final lines = refusal
              .readAsLinesSync()
              .where((line) => line.isNotEmpty)
              .toList();
          expect(
            lines.where((l) => l.startsWith('Dart backend: unsupported ')),
            hasLength(1),
          );
          final positions = lines.where((l) => l.startsWith('input.dfy('));
          expect(positions, isNotEmpty);
          expect(lines, hasLength(positions.length + 1));
        });
      }
    });
  }
}
