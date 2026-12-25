import 'package:test/test.dart';

import '../cases/datatype_nullable/expected.dart';

void main() {
  group('a generic option', () {
    test('is made from a nullable value', () {
      expect(Option<String>.fromNullable(null), const None<String>());
      expect(Option<String>.fromNullable('a'), const Some<String>('a'));
    });

    test('goes back to a nullable value', () {
      expect(const None<String>().orNull, isNull);
      expect(const Some<String>('a').orNull, 'a');
      expect(Option<String>.fromNullable('a').orNull, 'a');
    });

    test('keeps its methods', () {
      expect(Option<String>.fromNullable(null).getOr('b'), 'b');
      expect(Option<String>.fromNullable('a').getOr('b'), 'a');
    });
  });

  test('a datatype without type parameters converts both ways', () {
    expect(Legacy.fromNullable(null), const Unknown());
    expect(Legacy.fromNullable('7'), const Known(id: '7'));
    expect(Legacy.fromNullable('7').orNull, '7');
    expect(const Unknown().orNull, isNull);
  });

  group('an option of an option', () {
    test('keeps a present None apart from None', () {
      const present = Some<Option<String>>(None<String>());
      expect(present.orNull, isNotNull);
      expect(present.orNull, const None<String>());
      expect(const None<Option<String>>().orNull, isNull);
      expect(nested(true).orNull, const None<String>());
      expect(nested(false).orNull, isNull);
    });

    test('is made from a nullable option', () {
      final present = Option<Option<String>>.fromNullable(const None<String>());
      expect(present, const Some<Option<String>>(None<String>()));
      expect(present, isNot(const None<Option<String>>()));
    });
  });

  // The caller chose a nullable type argument, and null then means two things.
  test('a nullable type argument loses a present null', () {
    const present = Some<String?>(null);
    expect(present, isNot(const None<String?>()));
    expect(present.orNull, isNull);
    expect(Option<String?>.fromNullable(present.orNull), const None<String?>());
  });

  test('private functions of the same names stay', () {
    expect(chosen('a').text(), 'a');
    expect(Choice.fromNullable('a'), chosen('a'));
    expect(Choice.fromNullable(null).text(), '');
    expect(const Plain('a').fromNullable(), 'a');
  });
}
