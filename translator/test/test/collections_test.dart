import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/maps/expected.dart' as maps;
import '../cases/quantifiers/expected.dart' as quantifiers;
import '../cases/sequences/expected.dart' as sequences;
import '../cases/sets/expected.dart' as sets;

ValueSeq<String> seq(List<String> items) => ValueSeq<String>(items);

ValueSet<String> set(List<String> items) => ValueSet<String>(items);

void main() {
  group('a sequence', () {
    test('is built from a literal', () {
      expect(sequences.nothing(), seq([]));
      expect(sequences.nothing().length, 0);
      expect(sequences.two('a', 'b').toList(), ['a', 'b']);
    });

    test('is indexed and sliced', () {
      final abcd = seq(['a', 'b', 'c', 'd']);
      expect(sequences.first(abcd), 'a');
      expect(sequences.first(seq([])), '');
      expect(sequences.rest(abcd), seq(['b', 'c', 'd']));
      expect(sequences.rest(seq([])), seq([]));
      expect(sequences.firstTwo(abcd), seq(['a', 'b']));
      expect(sequences.firstTwo(seq(['a'])), seq(['a']));
      expect(sequences.inner(abcd), seq(['b', 'c']));
      expect(sequences.inner(seq(['a', 'b'])), seq([]));
      expect(sequences.inner(seq(['a'])), seq([]));
    });

    test('is joined, searched and compared by content', () {
      expect(sequences.join(seq(['a']), seq(['b', 'c'])), seq(['a', 'b', 'c']));
      expect(sequences.join(seq([]), seq([])), seq([]));
      expect(sequences.has(seq(['a', 'b']), 'b'), isTrue);
      expect(sequences.has(seq(['a', 'b']), 'c'), isFalse);
      expect(sequences.lacks(seq(['a', 'b']), 'c'), isTrue);
      expect(sequences.lacks(seq(['a', 'b']), 'a'), isFalse);
      expect(sequences.same(seq(['a', 'b']), seq(['a', 'b'])), isTrue);
      expect(sequences.same(seq(['a', 'b']), seq(['b', 'a'])), isFalse);
      expect(sequences.same(seq(['a']), seq(['a', 'a'])), isFalse);
      // A slice equals a sequence built separately with the same elements.
      expect(
        sequences.same(sequences.rest(seq(['x', 'a', 'b'])), seq(['a', 'b'])),
        isTrue,
      );
    });

    test('is walked by a recursive function that peels its head', () {
      expect(sequences.reversed(seq(['a', 'b', 'c'])), seq(['c', 'b', 'a']));
      expect(sequences.reversed(seq([])), seq([]));
      final long = seq([for (var i = 0; i < 2000; i++) '$i']);
      final back = sequences.reversed(long);
      expect(back.length, 2000);
      expect(back[0], '1999');
      expect(back[1999], '0');
    });

    test('nests, and compares at every depth', () {
      final grid = sequences.grid(seq(['a']), seq(['b']));
      expect(
        grid,
        ValueSeq<ValueSeq<String>>([
          seq(['a']),
          seq(['b']),
          seq(['a', 'b']),
        ]),
      );
      expect(grid.hashCode, sequences.grid(seq(['a']), seq(['b'])).hashCode);
      expect(sequences.flat(grid), seq(['a', 'b', 'a', 'b']));
    });
  });

  group('a set', () {
    test('is built from a literal, without repeats', () {
      expect(sets.nothing(), set([]));
      expect(sets.both('a', 'b'), set(['b', 'a']));
      expect(sets.both('a', 'a'), set(['a']));
      expect(sets.both('a', 'a').length, 1);
    });

    test('answers membership', () {
      expect(sets.has(set(['a', 'b']), 'a'), isTrue);
      expect(sets.has(set(['a', 'b']), 'c'), isFalse);
      expect(sets.lacks(set(['a', 'b']), 'c'), isTrue);
      expect(sets.lacks(set(['a', 'b']), 'a'), isFalse);
    });

    test('unites, intersects and subtracts', () {
      final ab = set(['a', 'b']);
      final bc = set(['b', 'c']);
      expect(sets.either(ab, bc), set(['a', 'b', 'c']));
      expect(sets.shared(ab, bc), set(['b']));
      expect(sets.without(ab, bc), set(['a']));
      expect(sets.onlyOne(ab, bc), set(['a', 'c']));
      expect(sets.either(ab, set([])), ab);
      expect(sets.shared(ab, set([])), set([]));
      expect(sets.without(ab, ab), set([]));
    });

    test('tests inclusion, equality and size', () {
      expect(sets.within(set(['a']), set(['a', 'b'])), isTrue);
      expect(sets.within(set(['a', 'b']), set(['a', 'b'])), isTrue);
      expect(sets.within(set(['a', 'c']), set(['a', 'b'])), isFalse);
      expect(sets.within(set([]), set([])), isTrue);
      expect(sets.same(set(['a', 'b']), set(['b', 'a'])), isTrue);
      expect(sets.same(set(['a', 'b']), set(['a'])), isFalse);
      expect(sets.isPair(set(['a', 'b'])), isTrue);
      expect(sets.isPair(set(['a'])), isFalse);
      expect(sets.size(set(['a', 'b', 'a'])), BigInt.two);
    });

    test('nests: a set of sets drops members that are equal sets', () {
      final groups = sets.groups(set(['a', 'b']), set(['b', 'a']));
      expect(groups.length, 1);
      expect(groups.contains(set(['a', 'b'])), isTrue);
      final three = sets.groups(set(['a']), set(['b']));
      expect(three.length, 3);
      expect(three.contains(set(['b', 'a'])), isTrue);
      expect(
        three,
        ValueSet<ValueSet<String>>([
          set(['b', 'a']),
          set(['b']),
          set(['a']),
        ]),
      );
      expect(
        three.hashCode,
        ValueSet<ValueSet<String>>([
          set(['b', 'a']),
          set(['b']),
          set(['a']),
        ]).hashCode,
      );
    });

    test('grows to a fixed point', () {
      expect(sets.grow(set(['a']), set(['a'])), set(['a']));
      expect(sets.grow(set(['a']), set(['b'])), set(['a', 'b']));
    });

    test('iterates in the order it was built', () {
      expect(sets.either(set(['c', 'a']), set(['b', 'a'])).toList(), [
        'c',
        'a',
        'b',
      ]);
      expect(sets.without(set(['c', 'a', 'b']), set(['a'])).toList(), [
        'c',
        'b',
      ]);
    });
  });

  group('a map', () {
    final ab = ValueMap<String, String>({'a': '1', 'b': '2'});

    test('is built from a literal', () {
      expect(maps.nothing(), ValueMap<String, String>.empty());
      expect(maps.one('k', 'v'), ValueMap<String, String>({'k': 'v'}));
      expect(maps.answers()['yes'], isTrue);
      expect(maps.answers()['no'], isFalse);
      expect(maps.answers().length, 2);
    });

    test('answers membership and lookup', () {
      expect(maps.has(ab, 'a'), isTrue);
      expect(maps.has(ab, 'c'), isFalse);
      expect(maps.lacks(ab, 'c'), isTrue);
      expect(maps.lacks(ab, 'a'), isFalse);
      expect(maps.get(ab, 'b'), '2');
      expect(maps.get(ab, 'c'), '');
    });

    test('is updated without changing the original', () {
      final updated = maps.put(ab, 'a', '9');
      expect(updated['a'], '9');
      expect(ab['a'], '1');
      expect(maps.put(ab, 'c', '3').length, 3);
      expect(maps.put(ab, 'a', '1'), ab);
    });

    test('lists its keys, counts and compares by content', () {
      expect(maps.keysOf(ab), set(['b', 'a']));
      expect(maps.keysOf(ab).toList(), ['a', 'b']);
      expect(maps.size(ab), BigInt.two);
      expect(maps.same(ab, maps.put(maps.one('b', '2'), 'a', '1')), isTrue);
      expect(maps.same(ab, maps.put(ab, 'a', '2')), isFalse);
      expect(maps.same(ab, maps.one('a', '1')), isFalse);
    });

    test('takes datatypes and sequences as keys', () {
      final byKey = ValueMap<maps.Key, String>({
        const maps.Key('app', 'name'): 'found',
      });
      expect(maps.find(byKey, 'app', 'name'), 'found');
      expect(maps.find(byKey, 'app', 'other'), '');
      final byPath = ValueMap<ValueSeq<String>, String>({
        seq(['a', 'b']): 'found',
      });
      expect(maps.byPath(byPath, seq(['x', 'a', 'b']).sublist(1)), 'found');
      expect(maps.byPath(byPath, seq(['b', 'a'])), '');
    });

    test('is threaded through a recursive function', () {
      final seen = maps.mark(
        seq(['a', 'b', 'a']),
        ValueMap<String, bool>.empty(),
      );
      expect(seen, ValueMap<String, bool>({'a': true, 'b': false}));
      expect(seen.keys.toList(), ['a', 'b']);
    });
  });

  group('a quantifier over a collection', () {
    const live = quantifiers.Edge('a', 'b', true);
    const dead = quantifiers.Edge('b', 'c', false);

    test('holds for all or for some', () {
      expect(
        quantifiers.allAllowed(seq(['a', 'b']), set(['a', 'b', 'c'])),
        isTrue,
      );
      expect(
        quantifiers.allAllowed(seq(['a', 'd']), set(['a', 'b', 'c'])),
        isFalse,
      );
      expect(quantifiers.allAllowed(seq([]), set([])), isTrue);
      expect(quantifiers.anyBlank(seq(['a', ''])), isTrue);
      expect(quantifiers.anyBlank(seq(['a'])), isFalse);
      expect(quantifiers.anyBlank(seq([])), isFalse);
      expect(quantifiers.disjoint(set(['a']), set(['b'])), isTrue);
      expect(quantifiers.disjoint(set(['a', 'b']), set(['b'])), isFalse);
      expect(
        quantifiers.anyLive(ValueSet<quantifiers.Edge>([dead, live])),
        isTrue,
      );
      expect(quantifiers.anyLive(ValueSet<quantifiers.Edge>([dead])), isFalse);
    });

    test('ranges over the keys of a map', () {
      final filled = ValueMap<String, String>({'a': 'x', 'b': 'y'});
      final gap = ValueMap<String, String>({'a': 'x', 'b': ''});
      expect(quantifiers.allFilled(filled), isTrue);
      expect(quantifiers.allFilled(gap), isFalse);
      expect(quantifiers.keysKnown(filled, set(['a', 'b'])), isTrue);
      expect(quantifiers.keysKnown(filled, set(['a'])), isFalse);
    });

    test('nests', () {
      expect(quantifiers.covers(seq(['a', 'b', 'c']), seq(['c', 'a'])), isTrue);
      expect(quantifiers.covers(seq(['a', 'b']), seq(['c'])), isFalse);
      expect(quantifiers.covers(seq([]), seq([])), isTrue);
    });
  });

  group('a set comprehension', () {
    const live = quantifiers.Edge('a', 'b', true);
    const dead = quantifiers.Edge('b', 'c', false);
    const again = quantifiers.Edge('x', 'b', true);
    final edges = ValueSeq<quantifiers.Edge>([live, dead, again]);

    test('maps, filters and drops repeats', () {
      expect(quantifiers.targets(edges), set(['b', 'c']));
      expect(quantifiers.liveTargets(edges), set(['b']));
      expect(
        quantifiers.kept(set(['a', 'b', 'c']), set(['b'])),
        set(['a', 'c']),
      );
      expect(
        quantifiers.reversed(ValueSet<quantifiers.Edge>([live, dead])),
        ValueSet<quantifiers.Edge>([
          const quantifiers.Edge('c', 'b', false),
          const quantifiers.Edge('b', 'a', true),
        ]),
      );
    });

    test('iterates in the order of its source', () {
      expect(quantifiers.targets(edges).toList(), ['b', 'c']);
      expect(quantifiers.kept(set(['c', 'b', 'a']), set(['b'])).toList(), [
        'c',
        'a',
      ]);
    });
  });
}
