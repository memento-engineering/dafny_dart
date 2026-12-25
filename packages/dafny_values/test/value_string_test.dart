import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

/// The emoji of these tests: one scalar value, two UTF-16 code units.
const emoji = 0x1F600;

void main() {
  final abcd = ValueString('abcd');

  group('conversion from and to a Dart String', () {
    test('gives the same text back', () {
      for (final text in [
        '',
        'abc',
        'a\u{1F600}b',
        '\u{FFFF}\u{10000}\u{10FFFF}',
      ]) {
        expect(ValueString(text).toString(), text);
      }
    });

    test('counts an emoji as one element', () {
      final string = ValueString('\u{1F600}');
      expect(string.length, 1);
      expect(string[0], emoji);
      expect(string.codePoints, ValueSeq<int>([emoji]));
    });

    for (final (units, offset) in [
      ([0xD800], 0),
      ([0xDBFF], 0),
      ([0xDC00], 0),
      ([0xDFFF], 0),
      ([0x61, 0xD800], 1),
      ([0x61, 0xDC00, 0x62], 1),
      ([0xDE00, 0xD83D], 0),
      ([0xD83D, 0xD83D, 0xDE00], 0),
      ([0xD83D, 0xDE00, 0xDE00], 2),
      ([0xD800, 0xDC00, 0xD800], 2),
      ([0xFFFF, 0xD800], 1),
    ]) {
      final name = [for (final unit in units) unit.toRadixString(16)].join(' ');
      test('refuses the lone surrogate at $offset in $name', () {
        final text = String.fromCharCodes(units);
        expect(
          () => ValueString(text),
          throwsA(
            isA<FormatException>()
                .having((e) => e.source, 'source', text)
                .having((e) => e.offset, 'offset', offset),
          ),
        );
      });
    }
  });

  group('fromCodePoints', () {
    test('refuses a number that is not a scalar value', () {
      for (final bad in [0x110000, -1, 0xD800, 0xDBFF, 0xDC00, 0xDFFF]) {
        for (final codePoints in [
          [bad],
          [0x61, bad],
        ]) {
          expect(
            () => ValueString.fromCodePoints(codePoints),
            throwsA(
              isA<ArgumentError>().having(
                (e) => e.invalidValue,
                'invalidValue',
                bad,
              ),
            ),
            reason: '$codePoints',
          );
        }
      }
    });

    test('keeps the scalar values at the ends of the ranges, in order', () {
      final ends = [0, 0xD7FF, 0xE000, 0x10FFFF];
      expect(ValueString.fromCodePoints(ends).codePoints.toList(), ends);
    });

    test('evaluates a lazy iterable exactly once', () {
      var runs = 0;
      final string = ValueString.fromCodePoints(
        [0x61, 0x62].map((codePoint) {
          runs++;
          return codePoint;
        }),
      );
      expect(string.toString(), 'ab');
      expect(string.length, 2);
      expect(runs, 2);
    });

    test('copies a growable list', () {
      final source = [0x61, 0x62];
      final string = ValueString.fromCodePoints(source);
      source[0] = 0xD800;
      source.removeLast();
      expect(string.toString(), 'ab');
    });

    test('gives the string of the same text', () {
      expect(ValueString.fromCodePoints([0x61, 0x62]), ValueString('ab'));
    });
  });

  test('an empty string has nothing in it', () {
    for (final empty in [
      ValueString.empty(),
      ValueString(''),
      abcd.sublist(2, 2),
    ]) {
      expect(empty.length, 0);
      expect(empty.isEmpty, isTrue);
      expect(empty.isNotEmpty, isFalse);
      expect(empty.toString(), '');
      expect(empty, ValueString.empty());
      expect(empty.hashCode, ValueString.empty().hashCode);
      expect(() => empty[0], throwsRangeError);
    }
    expect(abcd.length, 4);
    expect(abcd.isEmpty, isFalse);
    expect(abcd.isNotEmpty, isTrue);
  });

  test('indexing reads within the string only, also on a slice', () {
    final slice = abcd.sublist(1, 3);
    expect(slice[0], 0x62);
    expect(slice[1], 0x63);
    for (final index in [-1, 2, 3]) {
      expect(() => slice[index], throwsRangeError, reason: '$index');
    }
  });

  group('sublist', () {
    test('takes the elements from start to end', () {
      expect(abcd.sublist(1).toString(), 'bcd');
      expect(abcd.sublist(1, 3).toString(), 'bc');
      expect(abcd.sublist(0).toString(), 'abcd');
      expect(abcd.sublist(1).sublist(1, 2).toString(), 'c');
      expect(abcd.sublist(0, 0).toString(), '');
      expect(abcd.sublist(4).toString(), '');
      expect(ValueString('a\u{1F600}b').sublist(2).toString(), 'b');
    });

    test('throws outside the string', () {
      for (final (start, end) in [(-1, null), (5, null), (0, 5), (2, 1)]) {
        expect(
          () => abcd.sublist(start, end),
          throwsRangeError,
          reason: '$start to $end',
        );
      }
      expect(() => abcd.sublist(1, 3).sublist(0, 3), throwsRangeError);
    });
  });

  group('+', () {
    test('joins the code points', () {
      final joined = ValueString('a\u{1F600}') + ValueString('b');
      expect(joined.codePoints.toList(), [0x61, emoji, 0x62]);
    });

    test('changes neither operand nor an earlier result', () {
      final ab = ValueString('ab');
      final c = ValueString('c');
      final d = ValueString('d');
      final abc = ab + c;
      final abd = ab + d;
      expect('$ab', 'ab');
      expect('$c', 'c');
      expect('$d', 'd');
      expect('$abc', 'abc');
      expect('$abd', 'abd');
    });

    test('has the empty string as its neutral element', () {
      expect(abcd + ValueString.empty(), abcd);
      expect(ValueString.empty() + abcd, abcd);
    });
  });

  test('contains looks for a scalar value within the string', () {
    final string = ValueString('a\u{1F600}b');
    expect(string.contains(emoji), isTrue);
    expect(string.contains(0x62), isTrue);
    expect(string.contains(0x63), isFalse);
    expect(string.sublist(0, 2).contains(0x62), isFalse);
    expect(string.sublist(1).contains(0x61), isFalse);
    expect(ValueString('\u{1F600}').contains(0xD83D), isFalse);
  });

  group('prefixes', () {
    test('agree with the lists of code points', () {
      final lists = [
        <int>[],
        [0x61],
        [0x61, 0x62],
        [0x62],
        [0x61, 0x62, 0x63],
        [0x61, emoji],
        [emoji],
      ];
      for (final a in lists) {
        for (final b in lists) {
          final prefix =
              a.length <= b.length &&
              [for (var i = 0; i < a.length; i++) a[i] == b[i]].every((e) => e);
          final x = ValueString.fromCodePoints(a);
          final y = ValueString.fromCodePoints(b);
          expect(x.isPrefixOf(y), prefix, reason: '$a, $b');
          expect(
            x.isProperPrefixOf(y),
            prefix && a.length != b.length,
            reason: '$a, $b',
          );
        }
      }
    });

    test('an equal string is a prefix and not a proper one', () {
      expect(abcd.isPrefixOf(ValueString('abcd')), isTrue);
      expect(abcd.isProperPrefixOf(ValueString('abcd')), isFalse);
    });
  });

  group('equality', () {
    test('goes by content, however a string was built', () {
      final bc = ValueString('bc');
      for (final same in [
        abcd.sublist(1, 3),
        ValueString('b') + ValueString('c'),
        ValueString.fromCodePoints([0x62, 0x63]),
      ]) {
        expect(same == bc, isTrue);
        expect(bc == same, isTrue);
        expect(same.hashCode, bc.hashCode);
      }
      for (final other in ['bd', 'cb', 'b', 'bcd', '']) {
        expect(bc == ValueString(other), isFalse, reason: other);
        expect(ValueString(other) == bc, isFalse, reason: other);
      }
    });

    test('hashes do not all collide', () {
      final hashes = {
        for (var a = 0; a < 30; a++)
          for (var b = 0; b < 30; b++)
            ValueString.fromCodePoints([a, b]).hashCode,
      };
      expect(hashes.length, greaterThan(800));
    });

    test('makes a string a set member and a map key', () {
      final set = ValueSet<ValueString>([
        ValueString('bc'),
        abcd.sublist(1, 3),
      ]);
      expect(set.length, 1);
      expect(set.contains(ValueString('b') + ValueString('c')), isTrue);
      final map = ValueMap<ValueString, int>({ValueString('bc'): 1});
      expect(map[abcd.sublist(1, 3)], 1);
    });

    test('never holds with a sequence of numbers or a Dart String', () {
      for (final text in ['ab', '']) {
        final Object string = ValueString(text);
        final Object seq = ValueSeq<int>(text.runes);
        final Object dart = text;
        expect(string == seq, isFalse);
        expect(seq == string, isFalse);
        expect(string == dart, isFalse);
        expect(dart == string, isFalse);
      }
    });
  });
}
