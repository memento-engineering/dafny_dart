import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/strings/expected.dart' as strings;

void main() {
  group('a string literal', () {
    test('keeps plain text', () {
      expect(strings.greeting(), 'hello');
      expect(strings.nothing(), isEmpty);
    });

    test('keeps both kinds of quote', () {
      expect(strings.quotes(), "it's \"quoted\"");
      expect(strings.quotes().codeUnits, [
        0x69, 0x74, 0x27, 0x73, 0x20, 0x22, 0x71, 0x75, //
        0x6F, 0x74, 0x65, 0x64, 0x22,
      ]);
    });

    test('keeps a dollar sign as a character, not an interpolation', () {
      expect(strings.dollar(), r'cost: $5 ${total}');
      expect(strings.dollar().length, 17);
    });

    test('keeps control characters and backslashes', () {
      expect(strings.controls().codeUnits, [
        0x74, 0x61, 0x62, 0x09, 0x68, 0x65, 0x72, 0x65, 0x0A, //
        0x6C, 0x69, 0x6E, 0x65, 0x0D, 0x00, 0x65, 0x6E, 0x64,
      ]);
      expect(strings.backslash(), r'C:\temp');
      expect(strings.backslash().length, 7);
    });

    test('keeps characters outside ASCII, escaped or written out', () {
      expect(strings.escaped().runes.toList(), [
        0x63, 0x61, 0x66, 0xE9, 0x20, 0x1F600, //
      ]);
      // U+1F600 is outside the basic plane: two UTF-16 code units in Dart.
      expect(strings.escaped().length, 7);
      expect(strings.written().runes.toList(), [
        0x6E, 0x61, 0xEF, 0x76, 0x65, 0x20, 0x2603, //
      ]);
    });

    test('keeps a verbatim string as written', () {
      expect(strings.verbatim(), r'a "quoted" \n');
    });
  });

  group('a string', () {
    test('compares by content', () {
      expect(strings.isAccepted('accepted'), isTrue);
      expect(strings.isAccepted('acc${'epted'.toUpperCase()}'), isFalse);
      expect(strings.isAccepted(['acc', 'epted'].join()), isTrue);
      expect(strings.differ('a', 'b'), isTrue);
      expect(strings.differ('a', ['a'].join()), isFalse);
    });

    test('concatenates', () {
      expect(strings.join('a', 'b'), 'a/b');
      expect(strings.join('', ''), '/');
      expect(
        strings.join(strings.escaped(), strings.written()).runes.length,
        14,
      );
    });

    test('is matched against literals', () {
      expect(strings.kind('accepted'), 'binding');
      expect(strings.kind("it's"), 'quoted');
      expect(strings.kind('other'), 'unknown');
    });

    test('is found in a sequence', () {
      final known = ValueSeq<String>(['accepted', 'rejected']);
      expect(strings.listed('rejected', known), isTrue);
      expect(strings.listed('proposed', known), isFalse);
    });
  });
}
