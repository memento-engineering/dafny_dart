import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/strings_inspect/expected.dart' as inspect;

/// The string of [text], built at run time so that nothing is one shared object.
ValueString text(String text) => ValueString(String.fromCharCodes(text.runes));

/// U+1F600, one Unicode scalar value and two UTF-16 code units.
const emoji = '\u{1F600}';

/// U+1F601, which has the same high surrogate as [emoji].
const sibling = '\u{1F601}';

void main() {
  group('the length', () {
    test('counts an emoji once', () {
      expect(inspect.length(text(emoji)), BigInt.one);
      expect(inspect.length(text('a${emoji}b')), BigInt.from(3));
      expect(inspect.counted(text('$emoji$emoji')).toInt(), 2);
      expect(inspect.sameLength(text(emoji), text('a')), isTrue);
    });

    test('tells an empty string', () {
      expect(inspect.isBlank(text('')), isTrue);
      expect(inspect.isBlank(text(emoji)), isFalse);
    });
  });

  group('a slice', () {
    final around = text('a${emoji}b');

    test('keeps an emoji whole', () {
      expect(inspect.rest(around), text('${emoji}b'));
      expect(inspect.rest(inspect.rest(around)), text('b'));
      expect(inspect.front(around, BigInt.two), text('a$emoji'));
      expect(inspect.between(around, BigInt.one, BigInt.two), text(emoji));
    });

    test('can be empty or everything', () {
      expect(inspect.front(around, BigInt.zero), text(''));
      expect(inspect.front(around, BigInt.from(3)), around);
      expect(inspect.between(around, BigInt.two, BigInt.two), text(''));
    });
  });

  group('a prefix', () {
    test('is a string itself, and a proper one is not', () {
      expect(inspect.startsWith(text(emoji), text(emoji)), isTrue);
      expect(inspect.startsLonger(text(emoji), text(emoji)), isFalse);
    });

    test('ends between two characters', () {
      final long = text('${emoji}b');
      expect(inspect.startsWith(long, text(emoji)), isTrue);
      expect(inspect.startsLonger(long, text(emoji)), isTrue);
      expect(inspect.startsWith(text(emoji), long), isFalse);
      expect(inspect.startsWith(text('${sibling}b'), text(emoji)), isFalse);
      expect(inspect.startsLonger(text('${sibling}b'), text(emoji)), isFalse);
    });
  });
}
