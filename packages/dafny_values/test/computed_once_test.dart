/// A collection computes its hash and a map its keys at most once.
library;

import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

/// An element that counts the calls of its [hashCode].
final class Counted {
  Counted(this.id);

  final int id;
  int hashes = 0;

  @override
  bool operator ==(Object other) => other is Counted && other.id == id;

  @override
  int get hashCode {
    hashes++;
    return id.hashCode;
  }
}

/// Expects the first read of the hash of [collection] to hash [element], and
/// the second not to.
void _expectHashedOnce(Object collection, Counted element) {
  final before = element.hashes;
  final hash = collection.hashCode;
  final after = element.hashes;
  expect(after, greaterThan(before));
  expect(collection.hashCode, hash);
  expect(element.hashes, after);
}

void main() {
  group('the hash is computed on first use and kept, by', () {
    test('a sequence', () {
      final element = Counted(1);
      _expectHashedOnce(ValueSeq<Counted>([element, Counted(2)]), element);
    });

    test('a set', () {
      final element = Counted(1);
      _expectHashedOnce(ValueSet<Counted>([element, Counted(2)]), element);
    });

    test('a map, for its keys and its values', () {
      final key = Counted(1);
      _expectHashedOnce(ValueMap<Counted, int>({key: 1}), key);
      final value = Counted(1);
      _expectHashedOnce(ValueMap<int, Counted>({1: value}), value);
    });
  });

  group('a value does not take over the hash of the one it came from:', () {
    test('a slice and a sum', () {
      final seq = ValueSeq<int>([1, 2, 3]);
      final hash = seq.hashCode;
      final slice = seq.sublist(1);
      final sum = seq + ValueSeq<int>([4]);
      final front = ValueSeq<int>([0]) + seq;
      expect(slice.hashCode, ValueSeq<int>([2, 3]).hashCode);
      expect(sum.hashCode, ValueSeq<int>([1, 2, 3, 4]).hashCode);
      expect(front.hashCode, ValueSeq<int>([0, 1, 2, 3]).hashCode);
      expect({hash, slice.hashCode, sum.hashCode, front.hashCode}.length, 4);
      expect(seq.hashCode, hash);
    });

    test('a union', () {
      final set = ValueSet<int>([1, 2]);
      final hash = set.hashCode;
      final more = set.union(ValueSet<int>([3]));
      expect(more.hashCode, ValueSet<int>([3, 2, 1]).hashCode);
      expect(more.hashCode, isNot(hash));
      expect(set.hashCode, hash);
    });

    test('an updated map', () {
      final map = ValueMap<int, int>({1: 1});
      final hash = map.hashCode;
      final longer = map.withEntry(2, 2);
      final replaced = map.withEntry(1, 5);
      expect(longer.hashCode, ValueMap<int, int>({2: 2, 1: 1}).hashCode);
      expect(replaced.hashCode, ValueMap<int, int>({1: 5}).hashCode);
      expect({hash, longer.hashCode, replaced.hashCode}.length, 3);
      expect(map.hashCode, hash);
    });
  });

  test('a map makes its keys once', () {
    final map = ValueMap<int, int>({1: 1, 2: 2});
    final keys = map.keys;
    expect(keys, ValueSet<int>([1, 2]));
    expect(map.keys, same(keys));

    final longer = map.withEntry(3, 3);
    expect(longer.keys, ValueSet<int>([1, 2, 3]));
    expect(longer.keys, same(longer.keys));
    expect(map.keys, same(keys));
  });
}
