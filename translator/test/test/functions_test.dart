import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/booleans/expected.dart' as booleans;
import '../cases/docs/expected.dart' as docs;
import '../cases/erasure/expected.dart' as erasure;
import '../cases/let_if/expected.dart' as lets;
import '../cases/modules/expected.dart' as modules;
import '../cases/naming/expected.dart' as naming;
import '../cases/tuples/expected.dart' as tuples;

ValueSeq<String> seq(List<String> items) => ValueSeq<String>(items);

void main() {
  group('boolean operators', () {
    const values = [true, false];

    test('agree with their truth tables', () {
      expect(booleans.always(), isTrue);
      for (final a in values) {
        expect(booleans.not(a), !a);
        for (final b in values) {
          expect(booleans.both(a, b), a && b);
          expect(booleans.either(a, b), a || b);
          expect(booleans.neither(a, b), !a && !b);
          expect(booleans.implies(a, b), !a || b, reason: '$a ==> $b');
          expect(booleans.followsFrom(a, b), a || !b, reason: '$a <== $b');
          expect(booleans.same(a, b), a == b);
          expect(booleans.differ(a, b), a != b);
          expect(booleans.unless(a, b), a || b);
          for (final c in values) {
            expect(booleans.mixed(a, b, c), (a || b) && !c);
            expect(booleans.chain(a, b, c), !a || !b || c);
          }
        }
      }
      expect(booleans.agree('a', 'a', 'a'), isTrue);
      expect(booleans.agree('a', 'b', 'c'), isTrue);
      expect(booleans.agree('a', 'a', 'c'), isFalse);
    });

    test('evaluate the guarded side of an implication only when needed', () {
      // Indexing an empty sequence would throw.
      expect(booleans.firstIsNamed(seq([])), isTrue);
      expect(booleans.firstIsNamed(seq([''])), isFalse);
      expect(booleans.firstIsNamed(seq(['a'])), isTrue);
      expect(booleans.firstIsNamedToo(seq([])), isTrue);
      expect(booleans.firstIsNamedToo(seq([''])), isFalse);
      expect(booleans.firstIsNamedToo(seq(['a'])), isTrue);
      expect(booleans.notEmpty(seq([])), isFalse);
      expect(booleans.notEmpty(seq(['a'])), isTrue);
    });
  });

  group('if and let', () {
    test('choose a branch', () {
      expect(lets.pick('a', 'b', true), 'a');
      expect(lets.pick('a', 'b', false), 'b');
      expect(lets.grade(false, false), 'fail');
      expect(lets.grade(false, true), 'fail');
      expect(lets.grade(true, true), 'late pass');
      expect(lets.grade(true, false), 'pass');
    });

    test('bind values once and use them after', () {
      expect(lets.describe(seq([])), 'nobody');
      expect(lets.describe(seq(['ada'])), 'ada');
      expect(lets.describe(seq(['ada', 'bob'])), 'ada and others');
      expect(lets.framed('x'), seq(['+--+', '|x|', '+--+']));
      expect(lets.doubled(seq(['a']), 'b'), seq(['a', 'b', 'a', 'b']));
    });

    test('work inside a match case and inside an expression', () {
      expect(lets.summary(lets.None<ValueSeq<String>>()), 'none');
      expect(lets.summary(lets.Some<ValueSeq<String>>(seq([]))), '!');
      expect(lets.summary(lets.Some<ValueSeq<String>>(seq(['a', 'b']))), 'a!');
      expect(
        lets.wrap(lets.Some<String>('x'), lets.None<String>()),
        seq(['some', '']),
      );
      expect(
        lets.wrap(lets.None<String>(), lets.Some<String>('y')),
        seq(['none', 'y']),
      );
    });
  });

  group('a tuple', () {
    test('is a record: built, read and compared by content', () {
      expect(tuples.swap(('a', true)), (true, 'a'));
      expect(tuples.third(('a', true, 'c')), 'c');
      expect(tuples.same(('a', true), ('a', true)), isTrue);
      expect(tuples.same(('a', true), ('a', false)), isFalse);
      expect(tuples.split(seq(['a', 'b', 'c'])), (seq(['a']), seq(['b', 'c'])));
      expect(tuples.split(seq([])), (seq([]), seq([])));
      expect(
        tuples.split(seq(['a', 'b'])).hashCode,
        (seq(['a']), seq(['b'])).hashCode,
      );
    });

    test('is taken apart by a let and by a match', () {
      expect(tuples.head(seq(['a', 'b'])), 'a');
      expect(tuples.head(seq([])), '');
      expect(tuples.classify((true, true)), 'both');
      expect(tuples.classify((true, false)), 'first');
      expect(tuples.classify((false, true)), 'second');
      expect(tuples.classify((false, false)), 'neither');
    });

    test('is an element of a sequence and of a set', () {
      final pairs = ValueSeq<(String, String)>([('a', '1'), ('b', '2')]);
      expect(tuples.lookup(pairs, 'b'), '2');
      expect(tuples.lookup(pairs, 'c'), '');
      expect(
        tuples.firsts(
          ValueSet<(String, String)>([('a', '1'), ('a', '2'), ('a', '1')]),
        ),
        ValueSet<String>(['a']),
      );
    });
  });

  group('erasure', () {
    test('leaves the compiled fields and parameters', () {
      expect(erasure.make('a'), const erasure.Tagged('a'));
      expect(erasure.nameOf(const erasure.Tagged('a')), 'a');
      expect(erasure.rename(const erasure.Tagged('a'), 'b').name, 'b');
      expect(const erasure.Tagged('a').toString(), 'Tagged(a)');
    });

    test('leaves the compiled behaviour', () {
      expect(erasure.headOr(seq(['a', 'b']), 'none'), 'a');
      expect(erasure.headOr(seq([]), 'none'), 'none');
      expect(erasure.twice(seq(['a', 'b'])), seq(['a', 'b', 'a', 'b']));
    });
  });

  group('documented declarations', () {
    test('behave like any other', () {
      const done = docs.Item('a', docs.Finished());
      final started = docs.Item('b', docs.Started(docs.Page(12)));
      expect(docs.isDone(done), isTrue);
      expect(docs.isDone(started), isFalse);
      expect(docs.judge(done), docs.Verdict.discard);
      expect(docs.judge(started), docs.Verdict.keep);
      expect(docs.titleOf(started), 'b');
      expect(started.toString(), 'Item(b, Started(12))');
      expect(() => docs.Page(0), throwsRangeError);
      // A type synonym is the type it names.
      const docs.Title title = 'c';
      expect(docs.Item(title, const docs.Unread()).title, 'c');
    });
  });

  group('modules', () {
    test('share one library', () {
      final register = modules.Register(
        'main',
        ValueSeq<modules.Path>([
          seq(['a', 'b']),
          seq([]),
        ]),
      );
      expect(modules.join(seq(['a', 'b'])), '/a/b');
      expect(modules.join(seq([])), '');
      expect(modules.isRoot(seq([])), isTrue);
      expect(modules.names(register), seq(['/a/b', '']));
      expect(modules.namesOf(register.paths), seq(['/a/b', '']));
      expect(modules.hasRoot(register), isTrue);
      expect(
        modules.hasRoot(
          modules.Register(
            'main',
            ValueSeq<modules.Path>([
              seq(['a']),
            ]),
          ),
        ),
        isFalse,
      );
    });
  });

  group('names', () {
    test('follow Dart conventions and avoid Dart keywords', () {
      expect(naming.urlOf('example.org'), 'https://example.org');
      expect(naming.id('a'), 'a');
      expect(naming.isHTTPS('https://localhost'), isTrue);
      expect(naming.isHTTPS('http://localhost'), isFalse);
      expect(naming.x(), naming.Mode.final_);
      expect(naming.switch_(naming.Mode.default_), naming.Mode.other);
      expect(naming.switch_(naming.Mode.final_), naming.Mode.default_);
      expect(naming.with_('a', true), 'a');
      expect(naming.with_('a', false), '');
      expect(naming.rows('a'), seq(['a']));
      expect(
        naming.firstRow(
          ValueSeq<ValueSeq<String>>([
            seq(['a']),
          ]),
        ),
        seq(['a']),
      );
      expect(naming.firstRow(ValueSeq<ValueSeq<String>>.empty()), seq(['']));
      expect(naming.longer('ab'), 'abababab');
    });
  });
}
