import 'dart:collection';

import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

void main() {
  group('construction', () {
    test('copies a map', () {
      final source = {'a': 1, 'b': 2};
      final map = ValueMap<String, int>(source);
      final hash = map.hashCode;
      source['a'] = 9;
      source.remove('b');
      source['c'] = 3;
      expect(map.toMap(), {'a': 1, 'b': 2});
      expect(map.keys.toList(), ['a', 'b']);
      expect(map.hashCode, hash);
      expect(ValueMap<String, int>({'b': 2, 'a': 1}).hashCode, hash);
    });

    test('drops the equality of a map with its own', () {
      final identity = Map<ValueSeq<int>, int>.identity()
        ..[ValueSeq<int>([1])] = 1
        ..[ValueSeq<int>([1])] = 2;
      expect(identity.length, 2);
      final map = ValueMap<ValueSeq<int>, int>(identity);
      expect(map.length, 1);
      expect(map[ValueSeq<int>([1])], 2);

      final caseless = SplayTreeMap<String, int>(
        (a, b) => a.toLowerCase().compareTo(b.toLowerCase()),
      )..['A'] = 1;
      expect(caseless.containsKey('a'), isTrue);
      expect(ValueMap<String, int>(caseless).containsKey('a'), isFalse);
    });

    test('an empty map has nothing in it', () {
      for (final empty in [
        ValueMap<String, int>.empty(),
        ValueMap<String, int>({}),
      ]) {
        expect(empty.length, 0);
        expect(empty.isEmpty, isTrue);
        expect(empty.isNotEmpty, isFalse);
        expect(empty.containsKey('a'), isFalse);
        expect(empty.lookup('a'), isNull);
        expect(() => empty['a'], throwsArgumentError);
        expect(empty.keys, ValueSet<String>.empty());
        expect(empty.values, isEmpty);
        expect(empty.entries, isEmpty);
        expect(empty.toString(), '{}');
        expect(empty, ValueMap<String, int>.empty());
        expect(empty.hashCode, ValueMap<String, int>.empty().hashCode);
      }
      final one = ValueMap<String, int>.empty().withEntry('a', 1);
      expect(one.isEmpty, isFalse);
      expect(one.isNotEmpty, isTrue);
      expect(ValueMap<String, int>.empty().isEmpty, isTrue);
    });

    test('gives exactly the type it names', () {
      final map = ValueMap<Object, num>(<String, int>{'a': 1});
      expect(map.withEntry(3, 1.5).toMap(), {'a': 1, 3: 1.5});
      expect(map.keys.union(ValueSet<Object>([3])).toList(), ['a', 3]);
    });
  });

  group('lookup', () {
    test('tells a null value from a missing key', () {
      final map = ValueMap<String, int?>({'a': null});
      expect(map['a'], isNull);
      expect(map.containsKey('a'), isTrue);
      expect(map.lookup('a'), isNull);
      expect(() => map['b'], throwsArgumentError);
      expect(() => map[null], throwsArgumentError);
    });

    test('finds nested values by content', () {
      final map = ValueMap<ValueSet<ValueSeq<int>>, String>({
        ValueSet<ValueSeq<int>>([
          ValueSeq<int>([1]),
          ValueSeq<int>([2, 3]),
        ]): 'found',
      });
      final key = ValueSet<ValueSeq<int>>([
        ValueSeq<int>([1, 2, 3]).sublist(1),
        ValueSeq<int>([1]),
      ]);
      expect(map[key], 'found');
      expect(map.lookup(key), 'found');
      expect(map.containsKey(key), isTrue);
    });

    test('has no trouble with names JavaScript objects have', () {
      const names = ['__proto__', 'constructor', 'hasOwnProperty', '1', ''];
      var map = ValueMap<String, int>.empty();
      for (final name in names) {
        expect(map.containsKey(name), isFalse, reason: name);
      }
      for (var i = 0; i < names.length; i++) {
        map = map.withEntry(names[i], i);
      }
      for (var i = 0; i < names.length; i++) {
        expect(map[names[i]], i);
      }
      expect(map.keys.toList(), names);
    });
  });

  group('withEntry', () {
    test('replaces in place and appends at the end', () {
      final map = ValueMap<String, int>({'c': 1, 'a': 2});
      expect(map.withEntry('c', 9).toString(), '{c: 9, a: 2}');
      expect(map.withEntry('b', 9).toString(), '{c: 1, a: 2, b: 9}');
      expect(map.toString(), '{c: 1, a: 2}');
    });

    test('does not disturb the cached keys and hash of the original', () {
      final map = ValueMap<String, int>({'a': 1});
      final hash = map.hashCode;
      expect(map.keys.toList(), ['a']);
      final updated = map.withEntry('b', 2);
      expect(updated.keys.toList(), ['a', 'b']);
      expect(
        updated.hashCode,
        ValueMap<String, int>({'b': 2, 'a': 1}).hashCode,
      );
      expect(map.keys.toList(), ['a']);
      expect(map.hashCode, hash);
    });

    test('treats equal keys as one', () {
      final map = ValueMap<ValueSeq<int>, int>.empty()
          .withEntry(ValueSeq<int>([1]), 1)
          .withEntry(ValueSeq<int>([1]), 2);
      expect(map.length, 1);
      expect(map[ValueSeq<int>([1])], 2);
    });
  });

  test('views follow iteration order and toMap is a fresh copy', () {
    final map = ValueMap<String, int>({'b': 2, 'a': 1});
    expect(map.keys.toList(), ['b', 'a']);
    expect(map.values.toList(), [2, 1]);
    expect(map.entries.map((e) => '${e.key}${e.value}').toList(), ['b2', 'a1']);
    map.toMap()
      ..clear()
      ..['z'] = 1;
    map.values.toList().clear();
    map.entries.toList().clear();
    expect(map.toString(), '{b: 2, a: 1}');
    expect(map.keys, isNot(isA<Set<String>>()));
    expect(map.values, isNot(isA<List<int>>()));
  });

  group('equality', () {
    test('ignores type arguments and order', () {
      final a = ValueMap<String, int>({'x': 1, 'y': 2});
      final b = ValueMap<Object, Object?>({'y': 2, 'x': 1});
      expect(a == b, isTrue);
      expect(b == a, isTrue);
      expect(a.hashCode, b.hashCode);
    });

    test('compares values by content', () {
      final a = ValueMap<String, ValueSeq<int>>({
        'x': ValueSeq<int>([1, 2]),
      });
      final b = ValueMap<String, ValueSeq<int>>({
        'x': ValueSeq<int>([0, 1, 2]).sublist(1),
      });
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('separates a null value from a missing key', () {
      final a = ValueMap<String, int?>({'x': null});
      final b = ValueMap<String, int?>({'y': null});
      final c = ValueMap<String, int?>({'x': 1});
      expect(a == b, isFalse);
      expect(a == c, isFalse);
      expect(c == a, isFalse);
      expect(a, ValueMap<String, int?>({'x': null}));
    });

    test('separates swapped values and swapped roles', () {
      final a = ValueMap<int, int>({1: 2, 3: 4});
      expect(a == ValueMap<int, int>({1: 4, 3: 2}), isFalse);
      expect(a == ValueMap<int, int>({2: 1, 4: 3}), isFalse);
      final Object dartMap = {1: 2, 3: 4};
      expect(a == dartMap, isFalse);
    });

    test('hashes both the keys and the values', () {
      final hash = ValueMap<String, int>({'a': 1, 'b': 2}).hashCode;
      expect(ValueMap<String, int>({'a': 1, 'b': 3}).hashCode, isNot(hash));
      expect(ValueMap<String, int>({'a': 1, 'c': 2}).hashCode, isNot(hash));
    });
  });

  test('a lookup of a missing key names the key', () {
    final map = ValueMap<String, int>({'a': 1});
    expect(
      () => map['b'],
      throwsA(
        isA<ArgumentError>()
            .having((error) => error.invalidValue, 'invalidValue', 'b')
            .having((error) => error.name, 'name', 'key')
            .having((error) => error.message, 'message', isNotNull),
      ),
    );
  });
}
