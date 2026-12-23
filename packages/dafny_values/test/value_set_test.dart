import 'dart:collection';

import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

void main() {
  group('construction', () {
    test('copies a set', () {
      final source = {1, 2};
      final set = ValueSet<int>(source);
      final hash = set.hashCode;
      source
        ..add(3)
        ..remove(1);
      expect(set.toList(), [1, 2]);
      expect(set.contains(3), isFalse);
      expect(set.hashCode, hash);
      expect(ValueSet<int>([2, 1]).hashCode, hash);
    });

    test('drops the equality of a set with its own', () {
      final identity = Set<ValueSeq<int>>.identity()
        ..add(ValueSeq<int>([1]))
        ..add(ValueSeq<int>([1]));
      expect(identity.length, 2);
      expect(ValueSet<ValueSeq<int>>(identity).length, 1);

      final caseless = SplayTreeSet<String>(
        (a, b) => a.toLowerCase().compareTo(b.toLowerCase()),
      )..add('A');
      expect(caseless.contains('a'), isTrue);
      expect(ValueSet<String>(caseless).contains('a'), isFalse);
    });

    test('keeps the first of several equal elements', () {
      final first = ValueSeq<int>([1]);
      final second = ValueSeq<int>([1]);
      final set = ValueSet<ValueSeq<int>>([first, second]);
      expect(set.single, same(first));
    });

    test('returns a set of the same type as it is', () {
      final set = ValueSet<int>([1]);
      expect(ValueSet<int>(set), same(set));
    });

    test('an empty set has nothing in it', () {
      for (final empty in [
        ValueSet<int>.empty(),
        ValueSet<int>([]),
        ValueSet<int>([1]).difference(ValueSet<int>([1])),
        ValueSet<int>([1]).intersection(ValueSet<int>([2])),
      ]) {
        expect(empty.length, 0);
        expect(empty.isEmpty, isTrue);
        expect(empty.isNotEmpty, isFalse);
        expect(empty.contains(1), isFalse);
        expect(empty, ValueSet<int>.empty());
        expect(empty.hashCode, ValueSet<int>.empty().hashCode);
        expect(() => empty.first, throwsStateError);
      }
    });
  });

  group('type arguments', () {
    test('the constructor gives exactly the type it names', () {
      final nums = ValueSet<num>(ValueSet<int>([1]));
      expect(nums.union(ValueSet<num>([1.5])).toList(), [1, 1.5]);
    });

    test('union with an empty set keeps its type', () {
      final nums = ValueSet<num>.empty().union(ValueSet<int>([1]));
      expect(nums.union(ValueSet<num>([1.5])).toList(), [1, 1.5]);
    });

    test('intersection and difference accept any element type', () {
      final set = ValueSet<int>([1, 2]);
      expect(set.intersection(ValueSet<Object>(['x', 2])).toList(), [2]);
      expect(set.difference(ValueSet<Object>(['x', 2])).toList(), [1]);
      expect(set.isSubsetOf(ValueSet<Object>(['x', 2, 1])), isTrue);
    });
  });

  group('iteration order', () {
    test('is insertion order, whatever the hash codes', () {
      final items = ['zeta', 'alpha', '10', '9', 'mid', '', '__proto__'];
      expect(ValueSet<String>(items).toList(), items);
      expect(ValueSet<String>(items.reversed).toList(), items.reversed);
      expect(ValueSet<int>([10, 9, -1, 2, 1]).toList(), [10, 9, -1, 2, 1]);
    });

    test('of each operation follows the receiver', () {
      final a = ValueSet<int>([5, 1, 4, 2]);
      final b = ValueSet<int>([2, 9, 5, 0]);
      expect(a.union(b).toList(), [5, 1, 4, 2, 9, 0]);
      expect(b.union(a).toList(), [2, 9, 5, 0, 1, 4]);
      expect(a.intersection(b).toList(), [5, 2]);
      expect(b.intersection(a).toList(), [2, 5]);
      expect(a.difference(b).toList(), [1, 4]);
      expect(a.toString(), '{5, 1, 4, 2}');
    });
  });

  group('immutability', () {
    test('toSet and toList give fresh collections', () {
      final set = ValueSet<int>([1, 2]);
      set.toSet().clear();
      set.toList().clear();
      expect(set.toList(), [1, 2]);
    });

    test('operations leave their operands alone', () {
      final a = ValueSet<int>([1, 2]);
      final b = ValueSet<int>([2, 3]);
      a.union(b);
      a.intersection(b);
      a.difference(b);
      expect(a.toList(), [1, 2]);
      expect(b.toList(), [2, 3]);
    });
  });

  group('equality', () {
    test('ignores type arguments', () {
      final ints = ValueSet<int>([1, 2]);
      final objects = ValueSet<Object?>([2, 1]);
      expect(ints == objects, isTrue);
      expect(objects == ints, isTrue);
      expect(ints.hashCode, objects.hashCode);
    });

    test('holds through nesting in any order', () {
      ValueSet<ValueSet<int>> nest(List<List<int>> parts) =>
          ValueSet<ValueSet<int>>([for (final p in parts) ValueSet<int>(p)]);
      final a = nest([
        [1, 2],
        [3],
      ]);
      final b = nest([
        [3],
        [2, 1],
      ]);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(ValueSet<Object>([a, b]).length, 1);
      expect(
        a,
        isNot(
          nest([
            [1],
            [2, 3],
          ]),
        ),
      );
    });

    test('is not equal to a Dart set', () {
      final Object dartSet = {1};
      expect(ValueSet<int>([1]) == dartSet, isFalse);
      expect(ValueSet<int>([1]) == (ValueSeq<int>([1]) as Object), isFalse);
    });

    test('holds null as an element', () {
      final set = ValueSet<int?>([null, 1]);
      expect(set.contains(null), isTrue);
      expect(set, ValueSet<int?>([1, null]));
      expect(set, isNot(ValueSet<int?>([1, 2])));
      expect(set.hashCode, ValueSet<int?>([1, null]).hashCode);
    });
  });

  test('prints in iteration order', () {
    expect(ValueSet<int>([2, 1]).toString(), '{2, 1}');
    expect(ValueSet<int>.empty().toString(), '{}');
  });
}
