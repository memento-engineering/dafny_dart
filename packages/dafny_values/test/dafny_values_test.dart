import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

void main() {
  group('ValueSeq', () {
    test('compares by content and hashes alike', () {
      final a = ValueSeq<int>([1, 2, 3]);
      final b = ValueSeq<int>([0, 1, 2, 3]).sublist(1);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(ValueSeq<int>([3, 2, 1])));
      expect(a, isNot(ValueSeq<int>([1, 2])));
    });

    test('does not follow later changes to its source', () {
      final source = [1, 2];
      final seq = ValueSeq<int>(source);
      source.add(3);
      expect(seq.toList(), [1, 2]);
    });

    test('slices, indexes and concatenates', () {
      final seq = ValueSeq<String>(['a', 'b', 'c', 'd']);
      expect(seq.sublist(1).toList(), ['b', 'c', 'd']);
      expect(seq.sublist(0, 2).toList(), ['a', 'b']);
      expect(seq.sublist(1, 3).sublist(1).toList(), ['c']);
      expect(seq.sublist(4), ValueSeq<String>.empty());
      expect(seq[2], 'c');
      expect(seq.sublist(1)[0], 'b');
      expect((seq.sublist(0, 1) + seq.sublist(3)).toList(), ['a', 'd']);
      expect(seq.sublist(1).contains('a'), isFalse);
      expect(seq.sublist(1).contains('d'), isTrue);
      expect(seq.sublist(1, 3).length, 2);
    });

    test('rejects indexes and ranges outside the sequence', () {
      final seq = ValueSeq<int>([1, 2, 3]).sublist(1);
      expect(() => seq[2], throwsRangeError);
      expect(() => seq[-1], throwsRangeError);
      expect(() => seq.sublist(3), throwsRangeError);
      expect(() => seq.sublist(2, 1), throwsRangeError);
    });

    test('prints like a list', () {
      expect(ValueSeq<int>([1, 2]).toString(), '[1, 2]');
      expect(ValueSeq<int>.empty().toString(), '[]');
    });
  });

  group('ValueSet', () {
    test('compares by content, whatever the order', () {
      final a = ValueSet<int>([1, 2, 3]);
      final b = ValueSet<int>([3, 2, 1, 1]);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.length, 3);
      expect(a, isNot(ValueSet<int>([1, 2])));
    });

    test('iterates in insertion order', () {
      expect(ValueSet<int>([3, 1, 3, 2]).toList(), [3, 1, 2]);
      expect(ValueSet<int>([3, 1]).union(ValueSet<int>([2, 3])).toList(), [
        3,
        1,
        2,
      ]);
    });

    test('unites, intersects, subtracts and tests inclusion', () {
      final a = ValueSet<int>([1, 2, 3]);
      final b = ValueSet<int>([2, 3, 4]);
      expect(a.union(b), ValueSet<int>([1, 2, 3, 4]));
      expect(a.intersection(b), ValueSet<int>([2, 3]));
      expect(a.difference(b), ValueSet<int>([1]));
      expect(ValueSet<int>([2]).isSubsetOf(a), isTrue);
      expect(a.isSubsetOf(a), isTrue);
      expect(a.isSubsetOf(b), isFalse);
      expect(ValueSet<int>.empty().isSubsetOf(a), isTrue);
    });

    test('holds sequences and sets as members', () {
      final nested = ValueSet<ValueSet<int>>([
        ValueSet<int>([1, 2]),
        ValueSet<int>([2, 1]),
      ]);
      expect(nested.length, 1);
      final seqs = ValueSet<ValueSeq<int>>([
        ValueSeq<int>([1, 2]),
      ]);
      expect(seqs.contains(ValueSeq<int>([0, 1, 2]).sublist(1)), isTrue);
      expect(seqs.contains(ValueSeq<int>([2, 1])), isFalse);
    });
  });

  group('ValueMap', () {
    test('compares by content, whatever the order', () {
      final a = ValueMap<String, int>({'x': 1, 'y': 2});
      final b = ValueMap<String, int>({'y': 2}).withEntry('x', 1);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(ValueMap<String, int>({'x': 1, 'y': 3})));
      expect(a, isNot(ValueMap<String, int>({'x': 1})));
    });

    test('looks up, updates and lists its keys', () {
      final map = ValueMap<String, int>({'x': 1});
      final updated = map.withEntry('x', 5).withEntry('y', 2);
      expect(map['x'], 1);
      expect(updated['x'], 5);
      expect(updated.length, 2);
      expect(updated.containsKey('y'), isTrue);
      expect(map.containsKey('y'), isFalse);
      expect(updated.keys, ValueSet<String>(['y', 'x']));
      expect(updated.keys.toList(), ['x', 'y']);
      expect(map.lookup('y'), isNull);
      expect(() => map['y'], throwsArgumentError);
    });

    test('accepts sequences as keys', () {
      final map = ValueMap<ValueSeq<int>, String>({
        ValueSeq<int>([1, 2]): 'a',
      });
      expect(map[ValueSeq<int>([1, 2])], 'a');
    });
  });

  group('euclideanDiv', () {
    test('agrees with the remainder that % returns', () {
      for (final a in [-7, -6, -1, 0, 1, 6, 7]) {
        for (final b in [-3, -2, -1, 1, 2, 3]) {
          final q = a.euclideanDiv(b);
          final r = a % b;
          expect(q * b + r, a, reason: '$a / $b');
          expect(r, inInclusiveRange(0, b.abs() - 1), reason: '$a % $b');
          final big = BigInt.from(a).euclideanDiv(BigInt.from(b));
          expect(big, BigInt.from(q), reason: 'BigInt $a / $b');
        }
      }
    });

    test('rounds toward negative infinity for a positive divisor', () {
      expect((-7).euclideanDiv(2), -4);
      expect((-7).euclideanDiv(-2), 4);
      expect(7.euclideanDiv(-2), -3);
      expect(7.euclideanDiv(2), 3);
    });
  });
}
