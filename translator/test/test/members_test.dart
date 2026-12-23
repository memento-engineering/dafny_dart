import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/docs_members/expected.dart' as docs;
import '../cases/erasure_statements/expected.dart' as erasure;
import '../cases/inequality/expected.dart' as inequality;
import '../cases/match_statements/expected.dart' as statements;
import '../cases/naming_members/expected.dart' as members;
import '../cases/newtype_ranges/expected.dart' as ranges;
import '../cases/quantifier_ranges/expected.dart' as quantifiers;

ValueSeq<String> seq(List<String> items) => ValueSeq<String>(items);

ValueSet<String> set(List<String> items) => ValueSet<String>(items);

ValueMap<String, String> map(Map<String, String> entries) =>
    ValueMap<String, String>(entries);

void main() {
  group('a field named like something Dart declares', () {
    test('takes part in equality', () {
      expect(const members.Pair('a', 'b'), members.Pair('ab'[0], 'b'));
      expect(
        const members.Pair('a', 'b'),
        isNot(const members.Pair('a', 'c')),
        reason: 'the field `other` is not compared with itself',
      );
      expect(
        const members.Digest('h', 's', 'g'),
        isNot(const members.Digest('x', 's', 'g')),
      );
    });

    test('is read, matched and printed', () {
      expect(members.get(const members.Cache('k')), 'k');
      expect(members.get(const members.Network('n', true)), 'n');
      expect(members.codeOf(const members.Digest('h', 's', 'g')), 'hg');
      expect(members.label(const members.Network('n', true)), 'n?');
      expect(const members.Digest('h', 's', 'g').toString(), 'Digest(h, s, g)');
      expect(
        members.swap(const members.Pair('a', 'b')),
        const members.Pair('b', 'a'),
      );
    });
  });

  group('a match in statement form', () {
    const none = statements.None<String>();

    test('takes every path of nested switches', () {
      expect(
        statements.resolve('', 'b', none),
        const statements.Err<String>('empty'),
      );
      expect(
        statements.resolve('a', '', none),
        const statements.Err<String>('second: empty'),
      );
      expect(
        statements.resolve('a', 'b', none),
        const statements.Ok<String>('a/b'),
      );
      expect(
        statements.resolve('a', 'b', const statements.Some<String>('c')),
        const statements.Ok<String>('a/b@c'),
      );
    });

    test('takes every path of an if inside a case', () {
      const lenient = statements.Mode.lenient;
      expect(
        statements.admit('a', lenient, set(['a'])),
        const statements.Err<String>('blocked'),
      );
      expect(
        statements.admit('a', statements.Mode.strict, set([])),
        const statements.Err<String>('strict'),
      );
      expect(
        statements.admit('a', lenient, set(['b'])),
        const statements.Ok<String>('a'),
      );
    });

    test('works after a let and over enums, booleans and strings', () {
      final items = ValueSeq<statements.Item>([
        const statements.Item('one', none, statements.Mode.strict),
        const statements.Item(
          'two',
          statements.Some<String>('2'),
          statements.Mode.strict,
        ),
      ]);
      expect(statements.aliases(items, map({})), map({'2': 'two'}));
      expect(
        statements.explain(statements.Mode.strict, true, 'x'),
        'strict xstrict x',
      );
      expect(statements.explain(statements.Mode.lenient, true, 'x'), 'x!x!');
      expect(statements.explain(statements.Mode.lenient, false, ''), 'nothing');
      expect(statements.explain(statements.Mode.lenient, false, 'x'), 'xx');
    });
  });

  test('a range written after a bar is the same quantifier', () {
    const loop = quantifiers.Edge('a', 'a', false);
    const live = quantifiers.Edge('a', 'b', true);
    final edges = ValueSeq<quantifiers.Edge>([loop, live]);
    expect(quantifiers.allKnown(seq(['a']), set(['a', 'b'])), isTrue);
    expect(quantifiers.allKnown(seq(['c']), set(['a', 'b'])), isFalse);
    expect(quantifiers.someLoop(edges), isTrue);
    expect(quantifiers.someLoop(edges.sublist(1)), isFalse);
    expect(quantifiers.noneLive(edges), isFalse);
    expect(quantifiers.liveFrom(ValueSet(edges), 'a'), set(['b']));
    expect(quantifiers.looseTargets(edges, 'a'), set(['b', 'a']));
    expect(quantifiers.filled(map({'a': '', 'b': 'x'})), set(['b']));
    expect(quantifiers.values(map({'a': 'x', 'b': 'x'})), set(['x']));
    expect(quantifiers.rest(seq(['a', 'b', 'a'])), set(['b']));
  });

  test('a newtype checks the bounds its constraint was written with', () {
    expect(() => ranges.Closed(0), throwsRangeError);
    expect(ranges.Closed(1000), 1000);
    expect(ranges.HalfOpen(255), 255);
    expect(() => ranges.HalfOpen(256), throwsRangeError);
    expect(() => ranges.Strict(-5), throwsRangeError);
    expect(() => ranges.Strict(5), throwsRangeError);
    expect(ranges.LeftOpen(5), 5);
    expect(() => ranges.LeftOpen(-5), throwsRangeError);
    expect(ranges.Conjunction(-10), ranges.smallest());
    expect(() => ranges.Conjunction(10), throwsRangeError);
    expect(ranges.clamp(BigInt.parse('99999999999999999999')), 5);
    expect(ranges.clamp(BigInt.from(3)), 3);
    expect(ranges.absolute(BigInt.from(-3)), BigInt.from(3));
    expect(ranges.signed(ranges.Strict(-1)), 'minus one');
  });

  test('!= compares contents', () {
    const point = inequality.Point('x', 'y');
    expect(inequality.seqs(seq(['a']), seq(['a'])), isFalse);
    expect(inequality.seqs(seq(['a', 'b']), seq(['b', 'a'])), isTrue);
    expect(inequality.sets(set(['a', 'b']), set(['b', 'a'])), isFalse);
    expect(inequality.maps(map({'a': 'b'}), map({'a': 'c'})), isTrue);
    expect(inequality.records(point, inequality.Point('x', 'xy'[1])), isFalse);
    expect(
      inequality.shapes(const inequality.Dot(), inequality.Line(point, point)),
      isTrue,
    );
  });

  test('a named result and verifier attributes change nothing', () {
    const visit = docs.Visit(docs.Lake('Como'), docs.Season.summer);
    expect(docs.describe(visit), 'Como, in the sun');
  });

  test('erased proof steps leave the results alone', () {
    expect(erasure.reveals(seq(['a'])), seq(['a']));
    expect(erasure.reveals(seq(['a', 'b'])), seq([]));
    expect(erasure.calls(seq(['a', 'b'])), 'a');
    expect(erasure.picks(set(['a'])), isTrue);
    expect(erasure.drops(seq(['a'])), seq(['a']));
    expect(erasure.joined('a'), seq(['a', 'a', 'a']));
  });
}
