import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

void main() {
  final abcd = ValueSeq<String>(['a', 'b', 'c', 'd']);

  group('construction', () {
    test('copies a growable list', () {
      final source = [1, 2, 3];
      final seq = ValueSeq<int>(source);
      final hash = seq.hashCode;
      source[0] = 9;
      source.removeLast();
      expect(seq.toList(), [1, 2, 3]);
      expect(seq.hashCode, hash);
      expect(ValueSeq<int>([1, 2, 3]).hashCode, hash);
    });

    test('evaluates a lazy iterable exactly once', () {
      var runs = 0;
      final seq = ValueSeq<int>(
        [1, 2].map((x) {
          runs++;
          return x * 10;
        }),
      );
      expect(seq.toList(), [10, 20]);
      expect(seq.toList(), [10, 20]);
      expect(seq.length, 2);
      expect(runs, 2);
    });

    test('takes sets and other sequences', () {
      expect(ValueSeq<int>({3, 1}).toList(), [3, 1]);
      expect(ValueSeq<int>(ValueSet<int>([3, 1, 3])).toList(), [3, 1]);
      expect(ValueSeq<String>(abcd), same(abcd));
      expect(ValueSeq<String>(abcd.sublist(1, 3)).toList(), ['b', 'c']);
    });

    test('an empty sequence has nothing in it', () {
      for (final empty in [
        ValueSeq<int>.empty(),
        ValueSeq<int>([]),
        ValueSeq<int>([1]).sublist(1),
        ValueSeq<int>([1]).sublist(0, 0),
      ]) {
        expect(empty.length, 0);
        expect(empty.isEmpty, isTrue);
        expect(empty.isNotEmpty, isFalse);
        expect(empty.toList(), isEmpty);
        expect(empty.contains(1), isFalse);
        expect(() => empty.first, throwsStateError);
        expect(() => empty.last, throwsStateError);
        expect(() => empty.single, throwsStateError);
        expect(() => empty[0], throwsRangeError);
        expect(empty, ValueSeq<int>.empty());
        expect(empty.hashCode, ValueSeq<int>.empty().hashCode);
        expect(empty.sublist(0), empty);
        expect(empty + empty, empty);
      }
    });
  });

  group('type arguments', () {
    test('the constructor gives exactly the type it names', () {
      final ints = ValueSeq<int>([1]);
      final nums = ValueSeq<num>(ints);
      expect((nums + ValueSeq<num>([1.5])).toList(), [1, 1.5]);
    });

    test('concatenation onto an empty sequence keeps its type', () {
      final nums = ValueSeq<num>.empty() + ValueSeq<int>([1]);
      expect((nums + ValueSeq<num>([1.5])).toList(), [1, 1.5]);
    });

    test('concatenation keeps its type whatever the operand', () {
      final nums = ValueSeq<num>([1]) + ValueSeq<int>([2]);
      expect((nums + ValueSeq<num>([1.5])).toList(), [1, 2, 1.5]);
      final same = ValueSeq<num>([1]) + ValueSeq<int>.empty();
      expect((same + ValueSeq<num>([1.5])).toList(), [1, 1.5]);
    });

    test('a list of a narrower type can be widened', () {
      final nums = ValueSeq<num>(<int>[1]).sublist(0);
      expect((nums + ValueSeq<num>([1.5])).toList(), [1, 1.5]);
    });
  });

  group('access', () {
    test('first, last, elementAt and single respect a slice', () {
      final middle = abcd.sublist(1, 3);
      expect(middle.first, 'b');
      expect(middle.last, 'c');
      expect(middle.elementAt(1), 'c');
      expect(abcd.sublist(2, 3).single, 'c');
      expect(() => middle.single, throwsStateError);
      expect(middle.isEmpty, isFalse);
      expect(middle.isNotEmpty, isTrue);
    });

    test('never reads past the ends of a slice', () {
      final middle = abcd.sublist(1, 3);
      for (final index in [-1, 2, 3]) {
        expect(() => middle[index], throwsRangeError);
        expect(() => middle.elementAt(index), throwsRangeError);
      }
      expect(middle.contains('a'), isFalse);
      expect(middle.contains('d'), isFalse);
      expect(middle.contains('b'), isTrue);
      expect(middle.contains('c'), isTrue);
      expect(middle.toList(), ['b', 'c']);
    });

    test('contains compares by content', () {
      final nested = ValueSeq<ValueSeq<String>>([
        ValueSeq<String>(['b', 'c']),
      ]);
      expect(nested.contains(abcd.sublist(1, 3)), isTrue);
      expect(nested.contains(abcd), isFalse);
      expect((nested as Iterable<Object>).contains('b'), isFalse);
      expect((nested as Iterable<Object?>).contains(null), isFalse);
    });

    test('holds null as an element', () {
      final seq = ValueSeq<int?>([null, 1]);
      expect(seq[0], isNull);
      expect(seq.first, isNull);
      expect(seq.toList(), [null, 1]);
      expect(seq.contains(null), isTrue);
      expect(seq, ValueSeq<int?>([null, 1]));
      expect(seq, isNot(ValueSeq<int?>([1, null])));
    });

    test('iterators are independent and stay finished', () {
      final one = abcd.iterator;
      final two = abcd.iterator;
      expect(one.moveNext(), isTrue);
      expect(one.moveNext(), isTrue);
      expect(two.moveNext(), isTrue);
      expect(one.current, 'b');
      expect(two.current, 'a');
      while (one.moveNext()) {}
      expect(one.moveNext(), isFalse);
    });
  });

  group('sublist', () {
    test('rejects every range outside 0 <= start <= end <= length', () {
      final seq = abcd.sublist(1, 3);
      for (final (start, end) in [
        (-1, null),
        (3, null),
        (0, 3),
        (2, 1),
        (0, -1),
        (-1, 1),
      ]) {
        expect(
          () => seq.sublist(start, end),
          throwsRangeError,
          reason: '$start..$end',
        );
      }
    });

    test('of a slice counts from the slice', () {
      final slice = abcd.sublist(1).sublist(1);
      expect(slice.toList(), ['c', 'd']);
      expect(slice.sublist(0, 1).toList(), ['c']);
      expect(slice.sublist(1, 1).toList(), isEmpty);
      expect(slice.sublist(2).toList(), isEmpty);
    });
  });

  group('immutability', () {
    test('toList and toSet give fresh collections', () {
      abcd.toList()
        ..clear()
        ..add('z');
      abcd.toSet().clear();
      expect(abcd.toList(), ['a', 'b', 'c', 'd']);
    });

    test('concatenation leaves both operands and their slices alone', () {
      final left = abcd.sublist(0, 2);
      final right = abcd.sublist(3);
      final once = left + right;
      final twice = left + left;
      expect(left.toList(), ['a', 'b']);
      expect(right.toList(), ['d']);
      expect(once.toList(), ['a', 'b', 'd']);
      expect(twice.toList(), ['a', 'b', 'a', 'b']);
      expect(abcd.toList(), ['a', 'b', 'c', 'd']);
    });
  });

  group('equality', () {
    test('ignores type arguments', () {
      final ints = ValueSeq<int>([1, 2]);
      final objects = ValueSeq<Object?>([1, 2]);
      expect(ints == objects, isTrue);
      expect(objects == ints, isTrue);
      expect(ints.hashCode, objects.hashCode);
    });

    test('separates length, order, repeats and nesting', () {
      final distinct = <ValueSeq<Object>>[
        ValueSeq<Object>.empty(),
        ValueSeq<Object>([1]),
        ValueSeq<Object>([1, 1]),
        ValueSeq<Object>([1, 2]),
        ValueSeq<Object>([2, 1]),
        ValueSeq<Object>([ValueSeq<Object>.empty()]),
        ValueSeq<Object>([
          ValueSeq<Object>([1]),
        ]),
        ValueSeq<Object>([
          ValueSeq<Object>([1, 2]),
        ]),
        ValueSeq<Object>(['1']),
      ];
      for (var i = 0; i < distinct.length; i++) {
        for (var j = 0; j < distinct.length; j++) {
          expect(distinct[i] == distinct[j], i == j, reason: '$i $j');
        }
      }
    });

    test('is not equal to a list, a set or a map', () {
      final seq = ValueSeq<int>([1]);
      final Object list = [1];
      expect(seq == list, isFalse);
      expect(seq == (ValueSet<int>([1]) as Object), isFalse);
      expect(ValueSeq<int>.empty() == (ValueSet<int>.empty() as Object), false);
      expect(
        ValueSeq<int>.empty() == (ValueMap<int, int>.empty() as Object),
        isFalse,
      );
    });

    test('hashes do not all collide', () {
      final hashes = {
        for (var a = 0; a < 30; a++)
          for (var b = 0; b < 30; b++) ValueSeq<int>([a, b]).hashCode,
      };
      expect(hashes.length, greaterThan(800));
    });
  });

  test('prints a slice and nested sequences', () {
    expect(abcd.sublist(1, 3).toString(), '[b, c]');
    expect(
      ValueSeq<ValueSeq<int>>([
        ValueSeq<int>([1]),
        ValueSeq<int>.empty(),
      ]).toString(),
      '[[1], []]',
    );
  });
}
