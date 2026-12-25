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

  group('the const empty set', () {
    const empty = ValueSet<int>.empty();

    test('equals every other empty set', () {
      _expectEqual(empty, ValueSet<int>([]));
      _expectEqual(empty, ValueSet<int>.empty());
      _expectEqual(empty, ValueSet<int>([1]).difference(ValueSet<int>([1])));
      _expectEqual(empty, const ValueSet<String>.empty());
      expect(empty == ValueSet<int>([1]), isFalse);
      expect(ValueSet<int>([1]) == empty, isFalse);
    });

    test('is one object for each type', () {
      expect(empty, same(const ValueSet<int>.empty()));
      expect(empty, isNot(same(const ValueSet<num>.empty())));
    });

    test('has nothing in it', () {
      expect(empty.length, 0);
      expect(empty.isEmpty, isTrue);
      expect(empty.isNotEmpty, isFalse);
      expect(empty.toList(), isEmpty);
      expect(empty.contains(1), isFalse);
      expect('$empty', '{}');
      expect(() => empty.first, throwsStateError);
    });

    test('iterates as a set of its type', () {
      expect(empty.iterator, isA<Iterator<int>>());
      expect(empty.iterator.moveNext(), isFalse);
      // The iterator of a sequence of Never would throw here.
      expect(ValueSet<int?>([]).iterator.current, isNull);
      expect(const ValueSet<int?>.empty().iterator.current, isNull);
    });

    test('has the operations of a set', () {
      final some = ValueSet<int>([1, 2]);
      expect(empty.union(some), same(some));
      expect(some.union(empty), same(some));
      expect(empty.union(empty), same(empty));
      expect(empty.intersection(some), empty);
      expect(some.intersection(empty), empty);
      expect(empty.difference(some), empty);
      expect(some.difference(empty), some);
      expect(empty.isSubsetOf(some), isTrue);
      expect(empty.isSubsetOf(empty), isTrue);
      expect(some.isSubsetOf(empty), isFalse);
    });

    test('stays empty when sets are built from it', () {
      final one = empty.union(ValueSet<int>([1]));
      final two = one.union(ValueSet<int>([2]));
      final three = two.union(ValueSet<int>([3, 1]));
      final other = empty.union(ValueSet<int>([4]));
      expect(one.toList(), [1]);
      expect(two.toList(), [1, 2]);
      expect(three.toList(), [1, 2, 3]);
      expect(three.every(three.contains), isTrue);
      expect(other.toList(), [4]);
      expect(empty.toList(), isEmpty);
      expect(empty.contains(1), isFalse);
    });

    test('gives a set that takes what its type allows', () {
      final ints = ValueSet<int>([1]);
      final nums = const ValueSet<num>.empty().union(ints);
      expect(nums.union(ValueSet<num>([1.5])).toList(), [1, 1.5]);
      expect(ints.toList(), [1]);
    });
  });

  group('the const empty map', () {
    const empty = ValueMap<int, int>.empty();

    test('equals every other empty map', () {
      _expectEqual(empty, ValueMap<int, int>({}));
      _expectEqual(empty, ValueMap<int, int>.empty());
      _expectEqual(empty, const ValueMap<String, String>.empty());
      expect(empty == ValueMap<int, int>({1: 1}), isFalse);
      expect(ValueMap<int, int>({1: 1}) == empty, isFalse);
    });

    test('is one object for each type', () {
      expect(empty, same(const ValueMap<int, int>.empty()));
      expect(empty, isNot(same(const ValueMap<int, num>.empty())));
    });

    test('has nothing in it', () {
      expect(empty.length, 0);
      expect(empty.isEmpty, isTrue);
      expect(empty.isNotEmpty, isFalse);
      expect(empty.containsKey(1), isFalse);
      expect(empty.lookup(1), isNull);
      expect(() => empty[1], throwsArgumentError);
      // An iterable of Never would throw here, and isA would accept it.
      expect(empty.values.followedBy([1]).toList(), [1]);
      expect(empty.values.toList(), isEmpty);
      expect(empty.entries.toList(), isEmpty);
      expect(empty.toMap(), <int, int>{});
      expect('$empty', '{}');
    });

    test('has keys of its own type', () {
      // Not isA, which a ValueSet<Never> would satisfy too.
      expect(empty.keys.runtimeType, ValueSet<int>);
      expect(empty.keys, ValueSet<int>([]));
      expect(empty.keys.union(ValueSet<int>([1])).toList(), [1]);
      final keys = const ValueMap<num, int>.empty().keys;
      expect(
        keys.union(ValueSet<int>([1])).union(ValueSet<num>([1.5])).toList(),
        [1, 1.5],
      );
    });

    test('gives a growable copy of its type', () {
      expect(empty.toMap()..[1] = 2, {1: 2});
      expect(empty.isEmpty, isTrue);
    });

    test('stays empty when maps are built from it', () {
      final one = empty.withEntry(1, 10);
      final two = one.withEntry(2, 20);
      final three = two.withEntry(3, 30).withEntry(1, 11);
      final other = empty.withEntry(1, 40);
      expect('$one $two', '{1: 10} {1: 10, 2: 20}');
      expect('$three $other', '{1: 11, 2: 20, 3: 30} {1: 40}');
      expect([three[1], three[2], three[3]], [11, 20, 30]);
      expect(three.keys.toList(), [1, 2, 3]);
      expect(one, ValueMap<int, int>({1: 10}));
      expect(empty.isEmpty, isTrue);
      expect(empty.lookup(1), isNull);
    });

    test('gives a map that takes what its type allows', () {
      final map = const ValueMap<num, num>.empty()
          .withEntry(1, 2)
          .withEntry(1.5, 2.5);
      expect(map.toMap(), {1: 2, 1.5: 2.5});
      expect(map.keys.union(ValueSet<num>([0.5])).toList(), [1, 1.5, 0.5]);
    });
  });
}
