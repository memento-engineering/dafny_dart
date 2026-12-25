import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/defaults_code_points/expected.dart' as defaults;
import '../cases/strings_code_points/expected.dart' as points;
import '../cases/value_string_name/expected.dart' as names;

/// The string of [text], built at run time so that nothing is one shared object.
ValueString text(String text) => ValueString(String.fromCharCodes(text.runes));

/// U+1F600, one Unicode scalar value and two UTF-16 code units.
const emoji = '\u{1F600}';

/// U+1D4B3, a letter outside the basic plane.
const letter = '\u{1D4B3}';

void main() {
  group('a literal', () {
    test('has the code points that the Dafny has', () {
      expect(points.greeting(), text('hello'));
      expect(points.escaped().codePoints.toList(), [
        0x63, 0x61, 0x66, 0xE9, 0x20, 0x1F600, //
      ]);
      expect(points.escaped(), text('caf\u{E9} $emoji'));
      expect(points.written(), text('na\u{EF}ve \u{2603}'));
    });

    test('keeps quotes, dollar signs, control characters and backslashes', () {
      expect(points.quotes(), text("it's \"quoted\""));
      expect(points.dollar(), text(r'cost: $5 ${total}'));
      expect(points.controls(), text('tab\there\nline\r\u{0}end'));
      expect(points.backslash(), text(r'C:\temp'));
      expect(points.verbatim(), text(r'a "quoted" \n'));
    });
  });

  group('the empty string', () {
    test('is one value, however the Dafny writes it', () {
      expect(points.nothing(), text(''));
      expect(points.cleared(), points.nothing());
      expect(
        points.blank(),
        points.Note(text(''), ValueSeq<ValueString>.empty()),
      );
    });

    test('is the only empty one, and adds nothing', () {
      expect(points.isEmpty(text('')), isTrue);
      expect(points.isEmpty(text(emoji)), isFalse);
      expect(points.same(text('$emoji$letter')), text('$emoji$letter'));
    });
  });

  group('a string outside the basic plane', () {
    test('is joined by its scalar values', () {
      final joined = points.join(text(emoji), text(letter));
      expect(joined, text('$emoji/$letter'));
      expect(joined.length, 3);
    });

    test('compares by content', () {
      expect(points.differ(text(emoji), text(letter)), isTrue);
      expect(points.differ(text(emoji), text(emoji)), isFalse);
      expect(points.isAccepted(text('accepted')), isTrue);
      expect(points.isAccepted(text('accepted$emoji')), isFalse);
      expect(points.kind(text('accepted')), text('binding'));
      expect(points.kind(text("it's")), text('quoted'));
      expect(points.kind(text(emoji)), text('unknown'));
    });

    test('is found in a sequence', () {
      final known = ValueSeq<ValueString>([text('a'), text(emoji)]);
      expect(points.listed(text(emoji), known), isTrue);
      expect(points.listed(text(letter), known), isFalse);
    });

    test('is the key of a map', () {
      final titles = ValueMap<ValueString, points.Note>({
        text(emoji): points.titled(text(letter)),
      });
      expect(points.entitled(titles, text(emoji)), text(letter));
      expect(points.entitled(titles, text(letter)), text(''));
    });
  });

  group('a loop over strings', () {
    final three = ValueSeq<ValueString>([text('a'), text(emoji), text('b')]);
    final none = ValueSeq<ValueString>.empty();

    test('keeps the order of the names', () {
      expect(points.path(three), text('a/$emoji/b/.'));
      expect(points.path(none), text('.'));
      expect(points.backwards(three), text('b${emoji}a'));
      expect(points.backwards(none), text(''));
    });

    test('carries the empty string to the next step', () {
      final middle = ValueSeq<ValueString>([text('a'), text(''), text(emoji)]);
      final end = ValueSeq<ValueString>([text(emoji), text('')]);
      expect(points.last(middle, text('found')), text(emoji));
      expect(points.last(end, text('found')), text(''));
      expect(points.last(none, text(letter)), text(letter));
    });
  });

  test('a datatype with strings compares by content', () {
    final byHand = points.Note(
      text(emoji),
      ValueSeq<ValueString>([text(emoji), text('')]),
    );
    expect(points.titled(text(emoji)), byHand);
    expect(points.titled(text(emoji)).hashCode, byHand.hashCode);
    expect(points.slugOf(byHand), text(emoji));
  });

  test('the last entry of a key that a display has twice counts', () {
    expect(
      points.relabelled(),
      ValueMap<ValueString, ValueString>({text('a'): text('last')}),
    );
  });

  test(
    'a default value that is no string is left out as without the option',
    () {
      final name = ValueString('\u{1F600}');
      final sheet = defaults.Sheet(name);
      expect(sheet, defaults.blank(name));
      expect(sheet.rows, ValueSeq<ValueString>([]));
      expect(sheet.notes.length, 0);
      expect(defaults.unpacked(), sheet.rows);
      expect(defaults.tagged(name), ValueSet<ValueString>([name]));
      expect(defaults.limit(defaults.Rate(99)), 50);
      expect(defaults.admits(.obsoletes), isTrue);
      expect(defaults.allows(.obsoletes), isFalse);
    },
  );

  test('a Dafny type named ValueString is another type than the string', () {
    final item = points.ValueString_(text(emoji), false);
    expect(points.pin(item), points.ValueString_(text(emoji), true));
    expect(points.textOf(item), text(emoji));

    const kept = names.ValueString(emoji, false);
    expect(names.pin(kept), const names.ValueString(emoji, true));
    expect(names.textOf(kept), emoji);
  });
}
