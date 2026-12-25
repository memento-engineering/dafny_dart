import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/datatype_recursive/expected.dart' as recursive;
import '../cases/integers_bounded/expected.dart' as bounded;
import '../cases/loops/expected.dart' as loops;
import '../cases/loops_accumulator_name/expected.dart' as ledger;
import '../cases/loops_accumulators/expected.dart' as sums;
import '../cases/loops_closures/expected.dart' as closures;
import '../cases/loops_concat/expected.dart' as lists;
import '../cases/loops_nested/expected.dart' as nested;
import '../cases/loops_set_accumulators/expected.dart' as sets;
import '../cases/modules/expected.dart' as modules;
import '../cases/recursion_kept/expected.dart' as kept;

/// Whether ints are doubles, as they are in JavaScript.
const isJavaScript = identical(0, 0.0);

/// More steps than a stack has frames, on the VM and under node.
const many = isJavaScript ? 200000 : 1000000;

ValueSeq<BigInt> ints(Iterable<int> values) =>
    ValueSeq<BigInt>(values.map(BigInt.from));

ValueSeq<String> strings(Iterable<String> values) => ValueSeq<String>(values);

/// A value that writes down when it is hashed, and can refuse to be.
class Probe {
  Probe(this.name, this.log, {this.throws = false});

  final String name;
  final List<String> log;
  final bool throws;

  @override
  bool operator ==(Object other) => other is Probe && other.name == name;

  @override
  int get hashCode {
    log.add(name);
    return throws ? throw StateError(name) : name.hashCode;
  }
}

/// What the Dafny of `Repeats` says, as recursion.
bool repeats(ValueSeq<Probe> items, ValueSet<Probe> seen, bool again) =>
    items.isEmpty
    ? again
    : repeats(
        items.sublist(1),
        seen.union(ValueSet<Probe>([items[0]])),
        again || seen.contains(items[0]),
      );

void main() {
  test('plain recursion of this depth does overflow', () {
    final names = ValueSeq<String>(List.filled(many, 'a'));
    expect(() => kept.all(names, 'a'), throwsA(anything));
  });

  group('many steps', () {
    final values = List.generate(many, (i) => (i * 7919) % 201 - 100);
    final sequence = ints(values);
    final sum = BigInt.from(values.fold<int>(0, (a, b) => a + b));

    test('of a tail call', () {
      final names = strings(List.generate(many, (i) => 'n$i'));
      expect(loops.has(names, 'n${many - 1}'), isTrue);
      expect(loops.has(names, 'n$many'), isFalse);
      expect(loops.afterDashes(names, ''), 'n0');
      expect(loops.drain(loops.Small(many)), 0);
      expect(loops.empties(loops.Small(many)), 0);
    });

    test('through a switch', () {
      var stack = const recursive.Empty<int>() as recursive.Stack<int>;
      var other = const loops.Empty<int>() as loops.Stack<int>;
      for (var i = 0; i < many; i++) {
        stack = recursive.Push<int>(i, stack);
        other = loops.Push<int>(i + 1, other);
      }
      expect(recursive.depth<int>(stack), BigInt.from(many));
      expect(loops.bottom<int>(other, 0), 1);
    });

    test('of sums, on either side of the call', () {
      expect(sums.sum(sequence), sum);
      expect(sums.sumFrom(sequence, BigInt.from(12)), sum + BigInt.from(12));
      expect(sums.balance(sequence), sum);
      expect(
        sums.halves(sequence),
        BigInt.from(values.fold<int>(0, (a, b) => a + (b / 2).floor())),
      );
      var others = 0;
      for (var i = 0; i < many; i += 2) {
        others += values[i];
      }
      expect(sums.alternate(sequence, true), BigInt.from(others));
      expect(ledger.acc(sequence), sum);
    });

    test('of a difference', () {
      expect(sums.less(sequence, BigInt.from(12)), BigInt.from(12) - sum);
    });

    test('of a product', () {
      final factors = List.generate(many, (i) => i % 50000 == 0 ? -3 : 1);
      final count = factors.where((f) => f == -3).length;
      expect(sums.product(ints(factors)), BigInt.from(-3).pow(count));
      expect(count, greaterThan(3));
    });

    // Appending copies, so most steps of these add nothing.
    test('of appended and prepended sequences', () {
      final rows = List.generate(
        many,
        (i) => strings(i % 50000 == 0 ? ['a$i', 'b$i'] : []),
      );
      final table = ValueSeq<ValueSeq<String>>(rows);
      final last = strings(['z']);
      expect(
        lists.flat(table, last),
        strings([for (final row in rows) ...row, 'z']),
      );
      expect(
        lists.stacked(table, last),
        strings(['z', for (final row in rows.reversed) ...row]),
      );
      final edges = List.generate(
        many,
        (i) => lists.Edge(i % 50000 == 0 ? 'a' : 'b', '$i'),
      );
      expect(
        lists.from(ValueSeq<lists.Edge>(edges), 'a'),
        ValueSeq<lists.Edge>(edges.where((e) => e.source == 'a')),
      );
    });

    test('of prepended strings', () {
      final names = List.generate(many, (i) => i % 50000 == 0 ? '<$i>' : '');
      expect(lists.backwards(strings(names)), names.reversed.join());
    });

    test('of a loop with closures', () {
      final groups = ValueSeq<ValueSet<String>>(
        List.generate(many, (i) => ValueSet<String>(['${i % 7}', '${i % 11}'])),
      );
      var covering = 0;
      for (var i = 0; i < many; i++) {
        covering += i % 7 == 3 || i % 11 == 3 ? 1 : 0;
      }
      expect(closures.covering(groups, strings(['3'])), BigInt.from(covering));
      expect(
        closures.firstCovering(groups, strings(['none'])),
        ValueSet<String>.empty(),
      );
    });
  });

  group('a set collected in a loop', () {
    test('iterates as the recursion does, left operand first', () {
      final names = strings(['b', 'a', 'b', 'c', 'a']);
      expect(sets.distinct(names).toList(), ['b', 'a', 'c']);
      final others = ValueSet<String>(['z', 'a']);
      expect(sets.distinctAnd(names, others).toList(), ['b', 'a', 'c', 'z']);
      final start = ValueSet<String>(['d', 'b', 'a', 'c', 'e']);
      expect(sets.without(strings(['c', 'b', 'c']), start).toList(), [
        'd',
        'a',
        'e',
      ]);
    });

    test('of 100,000 distinct elements', () {
      final names = List.generate(100000, (i) => 'n$i');
      expect(sets.distinct(strings(names)).toList(), names);
      final start = ValueSet<String>(['first', ...names, 'last']);
      expect(sets.without(strings(names), start).toList(), ['first', 'last']);
    });
  });

  group('each new value reads the parameters of its own step', () {
    test('when they read each other', () {
      expect(loops.gcd(loops.Small(48), loops.Small(18)), 6);
      expect(loops.gcd(loops.Small(18), loops.Small(48)), 6);
      expect(loops.gcd(loops.Small(7), loops.Small(0)), 7);
      expect(loops.halvings(BigInt.from(40), BigInt.zero), BigInt.from(5));
      expect(
        loops.number(
          strings(['a', 'b', 'c']),
          loops.Small(5),
          ValueMap<String, loops.Small>.empty(),
        ),
        loops.Some<ValueMap<String, loops.Small>>(
          ValueMap<String, loops.Small>({
            'a': loops.Small(5),
            'b': loops.Small(6),
            'c': loops.Small(7),
          }),
        ),
      );
      expect(
        loops.number(
          strings(['a', 'a']),
          loops.Small(5),
          ValueMap<String, loops.Small>.empty(),
        ),
        const loops.None<ValueMap<String, loops.Small>>(),
      );
      // l0 r0 l1 r1 l2, and then the right side is empty.
      expect(
        nested.alternate(
          strings(['l0', 'l1', 'l2']),
          strings(['r0', 'r1']),
          '',
        ),
        'l2',
      );
    });

    test('in a closure', () {
      ValueSet<String> set(List<String> names) => ValueSet<String>(names);
      final chain = ValueSeq<ValueSet<String>>([
        set(['a']),
        set(['a', 'b']),
        set(['b', 'c']),
      ]);
      expect(closures.chained(chain, set(['a']), true), isTrue);
      expect(closures.chained(chain, set(['q']), true), isFalse);
      final broken = ValueSeq<ValueSet<String>>([
        set(['a']),
        set(['b']),
      ]);
      expect(closures.chained(broken, set(['a']), true), isFalse);
      expect(closures.unbanned(set(['a', 'b', 'c', 'd']), chain), set(['d']));
      expect(
        closures.firstCovering(chain, strings(['b', 'a'])),
        set(['a', 'b']),
      );
    });
  });

  group('new values are computed in the order of the recursion', () {
    ({Object? result, List<String> log}) run(
      bool Function(ValueSeq<Probe>, ValueSet<Probe>, bool) function,
      List<String> names, {
      String? broken,
    }) {
      final log = <String>[];
      final items = ValueSeq<Probe>([
        for (final name in names) Probe(name, log, throws: name == broken),
      ]);
      Object? result;
      try {
        result = function(items, ValueSet<Probe>.empty(), false);
      } on StateError catch (error) {
        result = error.message;
      }
      return (result: result, log: log);
    }

    test('without an error', () {
      for (final (names, expected) in [
        (['a', 'b', 'c'], false),
        (['a', 'b', 'a', 'c'], true),
      ]) {
        final loop = run(nested.repeats<Probe>, names);
        expect(loop.result, expected);
        expect(loop.log, isNotEmpty);
        expect(loop.log, run(repeats, names).log);
      }
    });

    test('up to an argument that throws', () {
      final loop = run(nested.repeats<Probe>, ['a', 'b', 'c'], broken: 'b');
      expect(loop.result, 'b');
      expect(loop.log, contains('a'));
      expect(loop.log, isNot(contains('c')));
      expect(loop.log, run(repeats, ['a', 'b', 'c'], broken: 'b').log);
    });
  });

  group('nested bodies agree with the recursion', () {
    test('early returns and defaults', () {
      int find(List<String> names, String wanted, [bool strict = false]) {
        if (names.isEmpty) return 0;
        final rest = names.sublist(1);
        if (names[0] == wanted) {
          if (!strict) return 2;
          return names.length == 1 ? 1 : find(rest, wanted, true);
        }
        return rest.isEmpty ? 3 : find(rest, wanted);
      }

      for (final text in ['', 'a', 'b', 'ab', 'ba', 'aab', 'aba', 'aa']) {
        for (final strict in [true, false]) {
          expect(
            nested.find(strings(text.split('')), 'a', strict),
            find(text.split(''), 'a', strict),
            reason: '$text $strict',
          );
        }
      }
    });

    test('accumulators', () {
      int recursiveRun(List<nested.Sign> signs, int step) {
        if (signs.isEmpty) return step * 100;
        final rest = signs.sublist(1);
        return switch (signs[0]) {
          .plus => step + recursiveRun(rest, step + 1),
          .minus => recursiveRun(rest, step + 1) + -step,
          .stop => step > 5 ? 0 : step - 1,
        };
      }

      for (final signs in <List<nested.Sign>>[
        [],
        [.plus, .plus, .minus],
        [.minus, .stop, .plus],
        [.plus, .stop],
      ]) {
        for (final step in [-3, 0, 5]) {
          expect(
            nested.run(ValueSeq<nested.Sign>(signs), BigInt.from(step)),
            BigInt.from(recursiveRun(signs, step)),
          );
        }
      }

      int until(List<int> values, int limit) => values.isEmpty
          ? 1
          : (values[0] < limit ? until(values.sublist(1), limit) : limit + 1) -
                (values[0] + 1);
      int factors(List<int> values) {
        if (values.isEmpty) return 2;
        final next = values.sublist(1);
        return (values[0] + 1) * (next.isEmpty ? values[0] - 1 : factors(next));
      }

      for (final values in [
        <int>[],
        [4],
        [2, 3, 9, 1],
        [1, -5, 2],
      ]) {
        expect(
          nested.until(ints(values), BigInt.from(4)),
          BigInt.from(until(values, 4)),
        );
        expect(nested.factors(ints(values)), BigInt.from(factors(values)));
      }
    });

    test('the order of sequences and strings', () {
      expect(nested.reverse(strings(['a', 'b', 'c']), 'x'), 'c,b,a,');
      expect(nested.reverse(strings(['a', 'b', 'c']), 'b'), '<bb,a,');
      expect(
        lists.reversed(strings(['1', '2', '3'])),
        strings(['3', '2', '1']),
      );
      expect(lists.path(strings(['a', 'b'])), 'a/b/.');
      expect(
        lists.sources(
          ValueSeq<lists.Edge>([
            const lists.Edge('a', 'b'),
            const lists.Edge('c', 'd'),
          ]),
        ),
        strings(['a', 'c']),
      );
      expect(modules.join(strings(['a', 'b'])), '/a/b');
      expect(
        modules.namesOf(
          ValueSeq<modules.Path>([
            strings(['a', 'b']),
            strings([]),
          ]),
        ),
        strings(['/a/b', '']),
      );
    });

    test('recursion that stays', () {
      expect(kept.tally(ValueSeq<bool>([true, false, true])), 3);
      expect(
        kept.distinct(strings(['a', 'b', 'a'])),
        ValueSet<String>(['a', 'b']),
      );
      expect(kept.nest<int>(1, kept.Count(5)), 0);
      expect(nested.depth<int>(1, nested.Small(5)), BigInt.from(5));
      expect(kept.down(kept.Count(10)), BigInt.zero);
      expect(kept.isEven(kept.Count(10)), isTrue);
    });
  });

  test('a newtype constructor takes the sign off a negative zero', () {
    final zero = int.parse('0');
    // On JavaScript the argument is a negative zero; on the VM there is none.
    expect((zero * -5).isNegative, isJavaScript);
    final rate = bounded.Rate(zero * -5);
    expect(rate.isNegative, isFalse);
    expect([rate].toString(), '[0]');
    expect(rate.compareTo(0), 0);
    expect(() => bounded.Rate(101), throwsRangeError);
    expect(() => bounded.Rate(-101), throwsRangeError);
  });
}
