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

  group('a character', () {
    test('after an emoji is found by its index', () {
      final around = text('a${emoji}b');
      expect(inspect.at(around, BigInt.zero), 0x61);
      expect(inspect.at(around, BigInt.one), 0x1F600);
      expect(inspect.at(around, BigInt.two), 0x62);
      expect(inspect.at(around, BigInt.from(3)), 0x3F);
    });

    test('is found in a string', () {
      expect(inspect.hasSlash(text('$emoji/')), isTrue);
      expect(inspect.hasSlash(text(emoji)), isFalse);
      expect(inspect.lacksSlash(text('$emoji/')), isFalse);
      expect(inspect.lacksSlash(text('')), isTrue);
      expect(inspect.hasEmoji(text('a${emoji}b')), isTrue);
      expect(inspect.hasEmoji(text(sibling)), isFalse);
    });

    test('compares by its scalar value', () {
      expect(inspect.isDigit(text('0')), isTrue);
      expect(inspect.isDigit(text('9')), isTrue);
      expect(inspect.isDigit(text(':')), isFalse);
      expect(inspect.isInside(text('b')), isTrue);
      expect(inspect.isInside(text('a')), isFalse);
      expect(inspect.isInside(text('z')), isFalse);
      expect(inspect.isSpace(text(' ')), isTrue);
      expect(inspect.notSpace(text(' ')), isFalse);
      expect(inspect.notSpace(text(emoji)), isTrue);
    });
  });

  group('a display of characters', () {
    test('equals the literal of the same text', () {
      expect(inspect.shown(), inspect.written());
      expect(inspect.shown(), text(emoji));
      expect(inspect.shown().length, 1);
      expect(inspect.marks(), text(" \t\n'\\/*~\u{7F}\u{E9}$emoji"));
    });

    test('is joined to a string', () {
      expect(inspect.bracketed(text(emoji)), text('[$emoji]'));
    });

    test('is a string for a synonym that is only provided', () {
      final ValueString line = inspect.line(text('$emoji!'));
      expect(line, text('$emoji$emoji'));
      expect(inspect.line(text('')), text('--'));
    });
  });

  group('a collection of characters', () {
    test('is a set of ints, with a quantifier and a comprehension over it', () {
      expect(
        inspect.lettersOf(text('a${emoji}a')),
        ValueSet<int>([0x61, 0x1F600]),
      );
      expect(inspect.onlyVowels(text('aeiou')), isTrue);
      expect(inspect.onlyVowels(text('a$emoji')), isFalse);
      expect(inspect.anyVowel(text('${emoji}u')), isTrue);
      expect(inspect.anyVowel(text(emoji)), isFalse);
      expect(
        inspect.consonants(text('tree$emoji')),
        ValueSet<int>([0x74, 0x72]),
      );
    });

    test('is the keys of a map', () {
      expect(inspect.nameOf(text('{')), text('open'));
      expect(inspect.nameOf(text('}x')), text('close'));
      expect(inspect.nameOf(text(emoji)), text(''));
    });
  });

  test('generic code without a sequence takes a character', () {
    expect(inspect.firstOf(text(emoji)), const inspect.Some<int>(0x1F600));
    expect(inspect.firstOf(text('')), const inspect.None<int>());
    expect(inspect.firstOrDash(text('$emoji!')), 0x1F600);
    expect(inspect.firstOrDash(text('')), 0x2D);
    expect(inspect.laterOf(text('a$emoji')), 0x1F600);
    expect(inspect.laterOf(text('a')), 0x20);
  });
}
