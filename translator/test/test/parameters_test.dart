import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/default_parameters/expected.dart' as defaults;
import '../cases/named_parameters/expected.dart' as named;
import '../cases/runtime_export/expected.dart' as exported;
import '../cases/shorthands/expected.dart' as shorthands;
import '../cases/shorthands_nested/expected.dart' as nested;

void main() {
  test('Dart leaves out what the Dafny gives a default', () {
    const edge = defaults.Edge('a', 'b');
    expect(edge, const defaults.Edge('a', 'b', .updates, true));
    expect(defaults.describe(edge), 'a -> b');
    expect(defaults.limit(defaults.Rate(99)), 50);
    expect(defaults.limit(defaults.Rate(-99)), -50);
    expect(defaults.admits(.obsoletes), isFalse);
    expect(defaults.wants(.updates), isTrue);
    expect(
      const defaults.Note('x', pinned: true),
      const defaults.Note('x', kind: .obsoletes, pinned: true),
    );
  });

  test('a generated call passes the same values', () {
    const edge = defaults.Edge('a', 'b');
    expect(defaults.link('a', 'b'), edge);
    expect(defaults.dead('a', 'b').live, isFalse);
    expect(defaults.plain(edge), defaults.describe(edge));
    expect(defaults.dashed(edge), 'a--b');
    for (final value in [-99, 0, 99]) {
      final rate = defaults.Rate(value);
      expect(defaults.limited(rate), defaults.limit(rate));
    }
    for (final kind in defaults.Kind.values) {
      expect(defaults.admitsAny(kind), defaults.admits(kind));
      expect(defaults.wantsStrictly(kind), defaults.wants(kind, strict: true));
    }
    expect(defaults.aside('x'), defaults.remark('x'));
    expect(defaults.flagged('x'), const defaults.Note('x', pinned: true));
  });

  test('an empty default is an empty collection, and no call changes it', () {
    const sheet = defaults.Sheet('s');
    expect(
      sheet,
      defaults.Sheet(
        's',
        ValueSeq<String>([]),
        ValueSet<String>([]),
        ValueMap<String, defaults.Rate>({}),
      ),
    );
    expect(defaults.worded(), ValueSeq<String>([]));
    expect(defaults.unpacked(), ValueSeq<String>([]));
    expect(
      defaults.chosen(),
      defaults.Some<ValueSeq<String>>(ValueSeq<String>([])),
    );
    expect(defaults.titled('x'), 'x');

    final rate = defaults.Rate(5);
    final seq = defaults.appended('a');
    final set = defaults.tagged('a');
    final map = defaults.rated('a', rate);
    expect(seq.toList(), ['a']);
    expect(set.toList(), ['a']);
    expect(map.toMap(), {'a': rate});
    expect(defaults.appended('b').toList(), ['b']);
    expect(defaults.tagged('b').toList(), ['b']);
    expect(defaults.rated('b', rate).toMap(), {'b': rate});

    // Adding to the first results does not reach the defaults either.
    expect(defaults.appended('c', seq).toList(), ['a', 'c']);
    expect(defaults.tagged('c', set).toList(), ['a', 'c']);
    expect(defaults.rated('c', rate, map).toMap(), {'a': rate, 'c': rate});
    expect(defaults.appended('d').toList(), ['d']);
    expect(defaults.tagged('d').toList(), ['d']);
    expect(defaults.rated('d', rate).toMap(), {'d': rate});
    expect(const defaults.Sheet('s'), sheet);
    expect(sheet.rows.isEmpty && sheet.tags.isEmpty, isTrue);
    expect(sheet.notes.isEmpty, isTrue);

    expect(defaults.alone('a'), defaults.appended('a'));
    expect(defaults.blank('s'), sheet);
  });

  test('named arguments reach their parameters', () {
    final entry = named.make('s', file: 'f');
    expect(entry, const named.Entry(slug: 's', file: 'f', pinned: false));
    expect(
      named.pin(entry),
      const named.Entry(slug: 's', file: 'f', pinned: true),
    );
    expect(named.slugOr(entry, fallback: 'z'), 'z');
    expect(named.slugOr(named.pin(entry), fallback: 'z'), 's');
    expect(named.loop('s'), const named.Edge('s', 's', live: true));
    expect(
      named.isWide(named.Box(width: named.Side(3), height: named.Side(2))),
      isTrue,
    );
    expect(named.has(ValueSeq<String>(['a', 'b']), wanted: 'b'), isTrue);
  });

  test('the library hands out the collections of its signatures', () {
    final exported.ValueSeq<String> tags = ValueSeq<String>(['t']);
    final entry = exported.Entry('s', tags);
    final exported.ValueMap<String, exported.Entry> single = exported.single(
      entry,
    );
    expect(single['s'], entry);
  });

  test('a shorthand is the value it stands for', () {
    final tagged = shorthands.Lamp('x', .red, ValueSeq<String>(['t']));
    expect(shorthands.isUntagged(shorthands.dark('x')), isTrue);
    expect(shorthands.isUntagged(tagged), isFalse);
    expect(shorthands.warm(.green), ValueSet<shorthands.Light>.empty());
    expect(
      shorthands.settle(.green, ValueSeq<String>(['t']), shorthands.Steps(3)),
      shorthands.Light.red,
    );
    expect(shorthands.holdsRed(shorthands.someRed()), isTrue);
    expect(shorthands.bothRed(.red, .green), isFalse);

    expect(nested.matches(.red, true), isTrue);
    expect(nested.matches(.red, false), isFalse);
    expect(nested.differs(ValueSeq<String>.empty(), true), isFalse);
    expect(nested.isDark(nested.Lamp(.red, .empty()), true), isTrue);
    expect(
      nested.holdsRed(const nested.Some((nested.Light.red, false))),
      isTrue,
    );
    expect(nested.choose(false, .red).light, nested.Light.amber);
    final lamp = nested.Lamp(.red, ValueSeq<String>(['t']));
    expect(
      nested.settle(lamp, false, nested.Steps(1)),
      nested.Lamp(.green, lamp.tags),
    );
    expect(
      nested.settle(lamp, false, nested.Steps(3)),
      nested.Lamp(.green, .empty()),
    );
  });
}
