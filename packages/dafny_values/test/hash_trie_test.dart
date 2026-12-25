/// The index of sets and maps on its own, with hashes that the tests choose.
library;

import 'dart:math';

import 'package:dafny_values/dafny_values.dart';
import 'package:dafny_values/src/hash_trie.dart';
import 'package:test/test.dart';

/// An element that must not be hashed, and that counts its comparisons.
final class Watched {
  Watched(this.id);

  final int id;

  static int comparisons = 0;

  @override
  int get hashCode => throw StateError('hashed');

  @override
  bool operator ==(Object other) {
    comparisons++;
    return other is Watched && other.id == id;
  }
}

/// An object with the hash code it is told to have.
final class Hashed {
  Hashed(this.hashCode);

  @override
  final int hashCode;

  @override
  bool operator ==(Object other) => identical(this, other);
}

void main() {
  const size = 300;
  final random = Random(1);
  final patterns = <String, List<int>>{
    'random': [for (var i = 0; i < size; i++) random.nextInt(1 << 30)],
    'equal in the low bits': [for (var i = 0; i < size; i++) i * 32],
    'different in the top five bits only': [
      for (var i = 0; i < size; i++) ((i % 32) << 25) | 0x155,
    ],
    'constant': [for (var i = 0; i < size; i++) 12345],
    'consecutive': [for (var i = 0; i < size; i++) i],
    'mixed with the extremes': [
      for (var i = 0; i < size; i++)
        switch (i % 4) {
          0 => 0,
          1 => 0x3fffffff,
          2 => i,
          _ => random.nextInt(1 << 30),
        },
    ],
  };

  group('every trie keeps finding exactly its own entries, hashes', () {
    for (final MapEntry(key: name, value: hashes) in patterns.entries) {
      test(name, () {
        final elements = ValueSeq<int>([for (var i = 0; i < size; i++) i]);
        final tries = [const HashTrie.empty()];
        for (var i = 0; i < size; i++) {
          tries.add(tries.last.adding(hashes[i], i));
        }
        for (var length = 0; length <= size; length++) {
          for (var i = 0; i < size; i++) {
            final found = tries[length].find(elements, i, hashes[i]);
            final expected = i < length ? i : -1;
            if (found != expected) {
              fail('length $length, element $i: $found, not $expected');
            }
          }
        }
      });
    }
  });

  group('code of the elements', () {
    int comparisonsOf(void Function() body) {
      Watched.comparisons = 0;
      body();
      return Watched.comparisons;
    }

    // Two share all 30 bits, one shares the lowest 25 and one the lowest five.
    const hashes = [7, 7, 7 | (1 << 25), 7 | (1 << 5), 8];
    final elements = ValueSeq<Watched>([
      for (var i = 0; i < hashes.length; i++) Watched(i),
    ]);
    HashTrie build() {
      var trie = const HashTrie.empty();
      for (var i = 0; i < hashes.length; i++) {
        trie = trie.adding(hashes[i], i);
      }
      return trie;
    }

    test('does not run while an entry is added', () {
      expect(comparisonsOf(build), 0);
    });

    test('compares only elements that have the hash looked for', () {
      final trie = build();
      int comparisons(int id, int hash, int expected) => comparisonsOf(
        () => expect(trie.find(elements, Watched(id), hash), expected),
      );
      expect(comparisons(0, 7, 0), 1);
      expect(comparisons(1, 7, 1), 2);
      expect(comparisons(9, 7, -1), 2);
      for (var i = 2; i < hashes.length; i++) {
        expect(comparisons(i, hashes[i], i), 1);
        expect(comparisons(9, hashes[i], -1), 1);
      }
      for (final absent in [0, 9, 7 | (1 << 10), 7 | (1 << 26), 8 | (1 << 5)]) {
        expect(comparisons(0, absent, -1), 0, reason: 'hash $absent');
      }
    });
  });

  test('of numbers the elements in order', () {
    final elements = ValueSeq<String>(['a', 'b', 'c']);
    final trie = HashTrie.of(elements);
    for (var i = 0; i < 3; i++) {
      final hash = HashTrie.hashOf(elements[i]);
      expect(trie.find(elements, elements[i], hash), i);
    }
    expect(trie.find(elements, 'd', HashTrie.hashOf('d')), -1);
  });

  test('a hash has 30 bits, whatever the hash code', () {
    expect(HashTrie.hashOf(Hashed(0)), 0);
    expect(HashTrie.hashOf(Hashed(5)), 5);
    expect(HashTrie.hashOf(Hashed(0x3fffffff)), 0x3fffffff);
    for (final code in [-1, -5, -0x40000000, 0x40000001, 0x1fffffffffffff]) {
      final hash = HashTrie.hashOf(Hashed(code));
      expect(hash, inInclusiveRange(0, 0x3fffffff), reason: '$code');
    }
    expect(HashTrie.hashOf(Hashed(-1)), 0x3fffffff);
    expect(HashTrie.hashOf(Hashed(0x40000001)), 1);
  });
}
