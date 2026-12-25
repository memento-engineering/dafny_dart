import 'dart:math';

import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

/// Builds random nested values from a domain small enough that two
/// independent draws are often equal.
final class ValueSource {
  ValueSource(int seed) : random = Random(seed);

  final Random random;

  Object next(int depth) {
    final kind = depth == 0 ? 0 : random.nextInt(5);
    final size = random.nextInt(3);
    return switch (kind) {
      0 => switch (random.nextInt(3)) {
        0 => random.nextInt(2),
        1 => 'ab'[random.nextInt(2)],
        _ => Rational(
          BigInt.from(random.nextInt(5) - 2),
          BigInt.from(random.nextInt(4) + 1),
        ),
      },
      1 => ValueSeq<Object>([for (var i = 0; i < size; i++) next(depth - 1)]),
      2 => ValueSet<Object>([for (var i = 0; i < size; i++) next(depth - 1)]),
      3 => ValueMap<Object, Object>({
        for (var i = 0; i < size; i++) next(depth - 1): next(depth - 1),
      }),
      // The elements are 0 and 1, which a sequence often holds too, so that a
      // string which equals such a sequence is caught.
      _ => ValueString.fromCodePoints([
        for (var i = 0; i < size; i++) random.nextInt(2),
      ]),
    };
  }

  /// The same value built another way: sets and maps in a new order,
  /// sequences and strings as slices of longer ones, maps entry by entry,
  /// fractions from parts with a common factor.
  Object rebuilt(Object value) {
    switch (value) {
      case ValueSeq<Object?>():
        final items = [for (final item in value) rebuilt(item!)];
        return ValueSeq<Object>(['before', ...items, 'after'])
            .sublist(1, items.length + 1);
      case ValueSet<Object?>():
        final items = [for (final item in value) rebuilt(item!)];
        return ValueSet<Object>([...items..shuffle(random), ...items]);
      case ValueMap<Object?, Object?>():
        var map = ValueMap<Object, Object>.empty();
        for (final entry in value.entries.toList()..shuffle(random)) {
          final key = rebuilt(entry.key!);
          map = map.withEntry(key, 'old').withEntry(key, rebuilt(entry.value!));
        }
        return map;
      case ValueString():
        return ValueString.fromCodePoints([9, ...value.codePoints, 9])
            .sublist(1, value.length + 1);
      case Rational():
        final size = random.nextInt(5) + 1;
        final factor = BigInt.from(random.nextBool() ? size : 0 - size);
        return Rational(value.numerator * factor, value.denominator * factor);
      default:
        return value;
    }
  }
}

/// A text that two values share exactly when Dafny calls them equal. It uses
/// no `==` or `hashCode` of the library, so it can judge them.
String canonical(Object? value) {
  switch (value) {
    case ValueSeq<Object?>():
      return 'seq(${[for (final v in value) canonical(v)].join(',')})';
    case ValueSet<Object?>():
      final parts = {for (final v in value) canonical(v)}.toList()..sort();
      return 'set(${parts.join(',')})';
    case ValueMap<Object?, Object?>():
      final parts = [
        for (final e in value.entries)
          '${canonical(e.key)}=>${canonical(e.value)}',
      ]..sort();
      return 'map(${parts.join(',')})';
    case ValueString():
      return 'string(${value.codePoints.join(',')})';
    case Rational():
      // Twelfths are whole for the denominators drawn above, reduced or not.
      final twelfths = value.numerator * BigInt.from(12) ~/ value.denominator;
      return 'rational($twelfths)';
    case String():
      return "'$value'";
    default:
      return '$value';
  }
}

List<int> smallInts(Random random) => [
  for (var n = random.nextInt(8); n > 0; n--) random.nextInt(8),
];

void main() {
  group('equality and hashing', () {
    test('agree with a canonical form on every pair of random values', () {
      final source = ValueSource(1);
      final values = [for (var i = 0; i < 400; i++) source.next(3)];
      final names = [for (final value in values) canonical(value)];
      var equalPairs = 0;
      for (var i = 0; i < values.length; i++) {
        for (var j = 0; j < values.length; j++) {
          final equal = values[i] == values[j];
          if (equal != (names[i] == names[j])) {
            fail('${names[i]} == ${names[j]} gave $equal');
          }
          if (!equal) continue;
          if (i != j &&
              values[i] is! int &&
              values[i] is! String &&
              values[i] is! Rational) {
            equalPairs++;
          }
          if (values[i].hashCode != values[j].hashCode) {
            fail('${names[i]} has two hash codes');
          }
        }
      }
      // Guards the test itself: the domain must produce equal collections.
      expect(equalPairs, greaterThan(100));
    });

    test('do not depend on how a value was built', () {
      final source = ValueSource(2);
      for (var i = 0; i < 2000; i++) {
        final value = source.next(4);
        final other = source.rebuilt(value);
        final reason = canonical(value);
        expect(value == other, isTrue, reason: reason);
        expect(other == value, isTrue, reason: reason);
        expect(other.hashCode, value.hashCode, reason: reason);
        expect(ValueSet<Object>([value]).contains(other), isTrue);
        expect(ValueMap<Object, int>({value: 1}).lookup(other), 1);
      }
    });

    test('make sets of values hold each value once', () {
      final source = ValueSource(3);
      for (var i = 0; i < 200; i++) {
        final values = [for (var n = 0; n < 30; n++) source.next(2)];
        final set = ValueSet<Object>(values);
        expect(set.length, values.map(canonical).toSet().length);
      }
    });
  });

  test('sequences behave like lists', () {
    final random = Random(4);
    for (var i = 0; i < 2000; i++) {
      var list = smallInts(random);
      var seq = ValueSeq<int>(list);
      for (var step = 0; step < 5; step++) {
        if (random.nextBool()) {
          final start = random.nextInt(list.length + 1);
          final end = start + random.nextInt(list.length - start + 1);
          list = list.sublist(start, end);
          seq = seq.sublist(start, end);
        } else {
          final more = smallInts(random);
          final front = random.nextBool();
          list = front ? [...more, ...list] : [...list, ...more];
          final other = ValueSeq<int>(more);
          seq = front ? other + seq : seq + other;
        }
        expect(seq.toList(), list);
        expect(seq.length, list.length);
        expect(seq.isEmpty, list.isEmpty);
        expect([for (var n = 0; n < seq.length; n++) seq[n]], list);
        for (var n = 0; n < 8; n++) {
          expect(seq.contains(n), list.contains(n));
        }
        expect(seq, ValueSeq<int>(list));
        expect(seq.hashCode, ValueSeq<int>(list).hashCode);
      }
    }
  });

  test('concatenation and slicing obey their laws', () {
    final random = Random(5);
    for (var i = 0; i < 2000; i++) {
      final a = ValueSeq<int>(smallInts(random));
      final b = ValueSeq<int>(smallInts(random));
      final c = ValueSeq<int>(smallInts(random));
      final cut = random.nextInt(a.length + 1);
      expect((a + b) + c, a + (b + c));
      expect(a + ValueSeq<int>.empty(), a);
      expect(ValueSeq<int>.empty() + a, a);
      expect((a + b).length, a.length + b.length);
      expect(a.sublist(0, cut) + a.sublist(cut), a);
      expect((a + b).sublist(0, a.length), a);
      expect((a + b).sublist(a.length), b);
    }
  });

  test('strings behave like lists of code points', () {
    const alphabet = [0x61, 0x62, 0x1F600];
    final random = Random(9);
    List<int> draw() => [
      for (var n = random.nextInt(8); n > 0; n--) alphabet[random.nextInt(3)],
    ];
    bool isPrefix(List<int> a, List<int> b) {
      if (a.length > b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (a[i] != b[i]) return false;
      }
      return true;
    }

    void check(ValueString string, List<int> list) {
      expect(string.codePoints.toList(), list);
      expect(string.length, list.length);
      expect([for (var n = 0; n < string.length; n++) string[n]], list);
      for (final codePoint in alphabet) {
        expect(string.contains(codePoint), list.contains(codePoint));
      }
      final copy = ValueString(string.toString());
      expect(copy == string, isTrue);
      expect(copy.hashCode, string.hashCode);
    }

    var properPrefixes = 0;
    for (var i = 0; i < 2000; i++) {
      final x = draw();
      final a = ValueString.fromCodePoints(x);
      final start = random.nextInt(x.length + 1);
      final end = start + random.nextInt(x.length - start + 1);
      final more = draw();
      final (b, y) = switch (random.nextInt(3)) {
        0 => (a.sublist(start, end), x.sublist(start, end)),
        1 => (a + ValueString.fromCodePoints(more), [...x, ...more]),
        _ => (ValueString.fromCodePoints(more), more),
      };
      check(a, x);
      check(b, y);
      check(a + b, [...x, ...y]);
      check(b + a, [...y, ...x]);
      for (final (s, t, p, q) in [(a, b, x, y), (b, a, y, x)]) {
        final proper = isPrefix(p, q) && p.length < q.length;
        expect(s.isPrefixOf(t), isPrefix(p, q), reason: '$p, $q');
        expect(s.isProperPrefixOf(t), proper, reason: '$p, $q');
        if (proper) properPrefixes++;
      }
    }
    // Guards the test itself: the draws must often be proper prefixes.
    expect(properPrefixes, greaterThan(100));
  });

  test('sets behave like Dart sets and obey the algebra', () {
    final random = Random(6);
    final empty = ValueSet<int>.empty();
    for (var i = 0; i < 2000; i++) {
      final (x, y) = (smallInts(random).toSet(), smallInts(random).toSet());
      final a = ValueSet<int>(x);
      final b = ValueSet<int>(y);
      final c = ValueSet<int>(smallInts(random));

      expect(a.union(b).toList(), x.union(y).toList());
      expect(a.intersection(b).toList(), [...x.where(y.contains)]);
      expect(a.difference(b).toList(), x.difference(y).toList());
      expect(a.isSubsetOf(b), y.containsAll(x));
      for (var n = 0; n < 8; n++) {
        expect(a.contains(n), x.contains(n));
      }

      expect(a.union(b), b.union(a));
      expect(a.intersection(b), b.intersection(a));
      expect(a.union(b).hashCode, b.union(a).hashCode);
      expect(a.intersection(b).hashCode, b.intersection(a).hashCode);
      expect(a.union(b).union(c), a.union(b.union(c)));
      expect(
        a.intersection(b).intersection(c),
        a.intersection(b.intersection(c)),
      );
      expect(
        a.intersection(b.union(c)),
        a.intersection(b).union(a.intersection(c)),
      );
      expect(a.union(b.intersection(c)), a.union(b).intersection(a.union(c)));
      expect(a.difference(b.union(c)), a.difference(b).difference(c));
      expect(
        a.difference(b.intersection(c)),
        a.difference(b).union(a.difference(c)),
      );
      expect(a.difference(b).union(a.intersection(b)), a);
      expect(a.difference(b).intersection(b), empty);
      expect(a.union(a), a);
      expect(a.intersection(a), a);
      expect(a.difference(a), empty);
      expect(a.union(empty), a);
      expect(empty.union(a), a);
      expect(a.intersection(empty), empty);
      expect(a.difference(empty), a);

      expect(a.isSubsetOf(b), a.union(b) == b);
      expect(a.isSubsetOf(b), a.intersection(b) == a);
      expect(a.isSubsetOf(b) && b.isSubsetOf(a), a == b);
      expect(a.union(b).length + a.intersection(b).length, a.length + b.length);
    }
  });

  test('maps behave like Dart maps', () {
    final random = Random(7);
    for (var i = 0; i < 1000; i++) {
      final model = <int, int>{};
      var map = ValueMap<int, int>.empty();
      for (var step = 0; step < 12; step++) {
        final before = map;
        final beforeText = '$model';
        final (key, value) = (random.nextInt(6), random.nextInt(3));
        model[key] = value;
        map = map.withEntry(key, value);
        expect('$before', beforeText);
        expect(map.length, model.length);
        expect(map.keys.toList(), model.keys.toList());
        expect(map.values.toList(), model.values.toList());
        expect(map.toMap(), model);
        for (var n = 0; n < 6; n++) {
          expect(map.containsKey(n), model.containsKey(n));
          expect(map.keys.contains(n), model.containsKey(n));
          expect(map.lookup(n), model[n]);
          if (model.containsKey(n)) {
            expect(map[n], model[n]);
          } else {
            expect(() => map[n], throwsArgumentError);
          }
        }
      }
    }
  });

  test('map update obeys its laws', () {
    final random = Random(8);
    for (var i = 0; i < 2000; i++) {
      final map = ValueMap<int, int>({
        for (final key in smallInts(random)) key: random.nextInt(3),
      });
      final (j, k) = (random.nextInt(8), random.nextInt(8));
      final (v, w) = (random.nextInt(3), random.nextInt(3));
      expect(map.withEntry(k, v)[k], v);
      expect(map.withEntry(k, v).withEntry(k, w), map.withEntry(k, w));
      expect(map.withEntry(k, v).keys, map.keys.union(ValueSet<int>([k])));
      if (j != k) {
        expect(map.withEntry(k, v).lookup(j), map.lookup(j));
        final one = map.withEntry(j, v).withEntry(k, w);
        final two = map.withEntry(k, w).withEntry(j, v);
        expect(one, two);
        expect(one.hashCode, two.hashCode);
      }
      if (map.containsKey(k)) expect(map.withEntry(k, map[k]), map);
    }
  });

  test('integers up to ±(2^53−1) keep their identity in collections', () {
    const edge = 9007199254740991;
    final ints = [edge, edge - 1, 0 - edge, 1 - edge, 4294967296, 0];
    final set = ValueSet<int>(ints);
    expect(set.length, ints.length);
    expect(ints.every(set.contains), isTrue);
    expect(set, ValueSet<int>(ints.reversed));
    expect(set.hashCode, ValueSet<int>(ints.reversed).hashCode);
    final bigs = ValueSet<BigInt>([
      for (final n in ints) BigInt.from(n),
      BigInt.parse('9007199254740993'),
    ]);
    expect(bigs.length, ints.length + 1);
    expect(bigs.contains(BigInt.parse('9007199254740993')), isTrue);
    expect(bigs.contains(BigInt.parse('9007199254740992')), isFalse);
  });
}
