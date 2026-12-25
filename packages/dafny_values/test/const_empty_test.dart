/// The empty collections are Dart constants, and behave like any other empty
/// collection of their type.
library;

import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

/// Expects [a] and [b] to be equal in both directions, with one hash.
void _expectEqual(Object a, Object b) {
  expect(a == b, isTrue, reason: '$a == $b');
  expect(b == a, isTrue, reason: '$b == $a');
  expect(a.hashCode, b.hashCode);
}

void main() {
  group('the const empty sequence', () {
    const empty = ValueSeq<int>.empty();

    test('equals every other empty sequence', () {
      _expectEqual(empty, ValueSeq<int>([]));
      _expectEqual(empty, ValueSeq<int>.empty());
      _expectEqual(empty, ValueSeq<int>([1, 2]).sublist(1, 1));
      _expectEqual(empty, const ValueSeq<String>.empty());
      expect(empty == ValueSeq<int>([1]), isFalse);
      expect(ValueSeq<int>([1]) == empty, isFalse);
    });

    test('is one object for each type', () {
      expect(empty, same(const ValueSeq<int>.empty()));
      expect(empty, isNot(same(const ValueSeq<num>.empty())));
    });

    test('has nothing in it', () {
      expect(empty.length, 0);
      expect(empty.isEmpty, isTrue);
      expect(empty.isNotEmpty, isFalse);
      expect(empty.toList(), isEmpty);
      expect(empty.iterator.moveNext(), isFalse);
      expect(empty.contains(1), isFalse);
      expect('$empty', '[]');
      expect(empty.sublist(0), same(empty));
      expect(empty.sublist(0, 0), same(empty));
    });

    test('throws what an empty sequence throws', () {
      for (final seq in [empty, ValueSeq<int>([])]) {
        expect(() => seq.first, throwsStateError);
        expect(() => seq.last, throwsStateError);
        expect(() => seq[0], throwsRangeError);
        expect(() => seq.elementAt(0), throwsRangeError);
        expect(() => seq.sublist(0, 1), throwsRangeError);
        expect(() => seq.sublist(1), throwsRangeError);
      }
    });

    test('is neutral when it is added', () {
      final one = ValueSeq<int>([1]);
      expect(empty + one, same(one));
      expect(one + empty, same(one));
      expect(empty + empty, same(empty));
      expect((empty + one + ValueSeq<int>([2])).toList(), [1, 2]);
      expect((ValueSeq<int>([2]) + (empty + one)).toList(), [2, 1]);
      expect(one.toList(), [1]);
      expect(empty.length, 0);
    });

    test('gives a sequence that takes what its type allows', () {
      final ints = ValueSeq<int>([1]);
      final nums = const ValueSeq<num>.empty() + ints;
      expect((nums + ValueSeq<num>([1.5])).toList(), [1, 1.5]);
      expect((ValueSeq<num>([0.5]) + nums).toList(), [0.5, 1]);
      expect(ints.toList(), [1]);
    });
  });
}
