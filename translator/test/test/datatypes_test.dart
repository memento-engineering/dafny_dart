import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/datatype_enum/expected.dart' as enums;
import '../cases/datatype_generic/expected.dart' as generic;
import '../cases/datatype_record/expected.dart' as records;
import '../cases/datatype_recursive/expected.dart' as recursive;
import '../cases/datatype_sealed/expected.dart' as sealed;
import '../cases/match_patterns/expected.dart' as patterns;
import '../cases/probe/expected.dart' as probe;

/// A string equal to [text] that is not the same object, so that a test
/// compares two separately built values.
String copyOf(String text) => String.fromCharCodes(text.codeUnits);

void main() {
  group('a datatype of nullary constructors', () {
    test('is an enum whose values follow the constructors', () {
      expect(enums.Light.values, [
        enums.Light.red,
        enums.Light.amber,
        enums.Light.green,
      ]);
      expect(enums.Action.values.map((value) => value.name), [
        'stop',
        'default_',
        'continue_',
      ]);
    });

    test('matches, compares and discriminates', () {
      expect(enums.next(enums.Light.red), enums.Light.green);
      expect(enums.next(enums.Light.amber), enums.Light.red);
      expect(enums.next(enums.Light.green), enums.Light.amber);
      expect(enums.actionAt(enums.Light.green), enums.Action.continue_);
      expect(enums.actionAt(enums.Light.amber), enums.Action.stop);
      expect(enums.mayGo(enums.Light.green), isTrue);
      expect(enums.mustWait(enums.Light.green), isFalse);
      expect(enums.isRed(enums.Light.red), isTrue);
      expect(enums.isRed(enums.Light.amber), isFalse);
      expect(enums.fallback(), enums.Action.default_);
    });
  });

  group('a datatype with one constructor', () {
    const home = records.Label('home', false);

    test('is one class with structural equality and hashing', () {
      expect(home, records.Label(copyOf('home'), false));
      expect(home.hashCode, records.Label(copyOf('home'), false).hashCode);
      expect(home, isNot(const records.Label('home', true)));
      expect(home, isNot(const records.Label('away', false)));
      expect(
        <records.Label>{home, records.Label(copyOf('home'), false)},
        {home},
      );
    });

    test('compares nested values by content', () {
      final a = records.Link(home, records.pin(home));
      final b = records.Link(
        const records.Label('home', false),
        const records.Label('home', true),
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(records.reverse(a), isNot(a));
      expect(records.reverse(records.reverse(a)), a);
      expect(records.isLoop(a), isFalse);
      expect(records.isLoop(const records.Link(home, home)), isTrue);
    });

    test('reads fields, matches and prints', () {
      expect(records.pin(home).pinned, isTrue);
      expect(records.pin(home).name, 'home');
      expect(records.sourceName(const records.Link(home, home)), 'home');
      expect(records.isLabel(home), isTrue);
      expect(home.toString(), 'Label(home, false)');
      expect(
        const records.Link(home, home).toString(),
        'Link(Label(home, false), Label(home, false))',
      );
    });
  });

  group('a datatype with several constructors', () {
    test('compares by constructor and fields', () {
      expect(const sealed.Local('a'), sealed.Local(copyOf('a')));
      expect(
        const sealed.Local('a').hashCode,
        sealed.Local(copyOf('a')).hashCode,
      );
      expect(const sealed.Local('a'), isNot(const sealed.Local('b')));
      expect(const sealed.Local('a'), isNot(const sealed.Remote('r', 'a')));
      // A constructor without fields is equal to itself however it was made.
      expect(sealed.Accepted(), sealed.Accepted());
      expect(sealed.Accepted().hashCode, sealed.Accepted().hashCode);
      expect(const sealed.Accepted(), isNot(const sealed.Rejected()));
      expect(sealed.reject(), sealed.Rejected());
      expect(
        sealed.same(
          sealed.supersede(const sealed.Local('a')),
          const sealed.Superseded(sealed.Local('a')),
        ),
        isTrue,
      );
      expect(
        sealed.same(const sealed.Accepted(), const sealed.Rejected()),
        isFalse,
      );
    });

    test('shares a field that every constructor has', () {
      const sealed.Target local = sealed.Local('here');
      const sealed.Target remote = sealed.Remote('other', 'there');
      expect(local.text, 'here');
      expect(remote.text, 'there');
      expect(sealed.textOf(remote), 'there');
    });

    test('discriminates and matches', () {
      expect(sealed.isRemote(const sealed.Remote('r', 't')), isTrue);
      expect(sealed.isRemote(const sealed.Local('t')), isFalse);
      expect(sealed.isLive(const sealed.Accepted()), isTrue);
      expect(sealed.isLive(const sealed.Rejected()), isFalse);
      expect(
        sealed.isLive(const sealed.Superseded(sealed.Local('x'))),
        isFalse,
      );
      expect(sealed.describe(const sealed.Accepted()), 'accepted');
      expect(sealed.describe(const sealed.Rejected()), 'rejected');
      expect(
        sealed.describe(const sealed.Superseded(sealed.Remote('r', 'x'))),
        'superseded by x',
      );
    });

    test('prints the constructor and its fields', () {
      expect(const sealed.Accepted().toString(), 'Accepted()');
      expect(
        const sealed.Superseded(sealed.Remote('r', 'x')).toString(),
        'Superseded(Remote(r, x))',
      );
    });

    test('works as a set member and a map key', () {
      final statuses = ValueSet<sealed.Status>([
        const sealed.Accepted(),
        sealed.Accepted(),
        const sealed.Superseded(sealed.Local('a')),
        sealed.Superseded(sealed.Local(copyOf('a'))),
      ]);
      expect(statuses.length, 2);
      final byTarget = ValueMap<sealed.Target, String>({
        const sealed.Local('a'): 'first',
      });
      expect(byTarget[sealed.Local(copyOf('a'))], 'first');
    });
  });

  group('a generic datatype', () {
    test('compares by content, whatever its type argument', () {
      expect(generic.Some<int>(1), generic.Some<int>(1));
      expect(generic.Some<int>(1).hashCode, generic.Some<int>(1).hashCode);
      expect(generic.Some<int>(1), isNot(generic.Some<int>(2)));
      expect(generic.Some<int>(1), isNot(generic.None<int>()));
      expect(generic.None<int>(), generic.None<int>());
      expect(generic.Some<int>(1), generic.Some<Object>(1));
      expect(generic.Some<Object>(1), generic.Some<int>(1));
      expect(generic.Some<int>(1).hashCode, generic.Some<Object>(1).hashCode);
      expect(generic.None<int>(), generic.None<String>());
      expect(generic.None<int>().hashCode, generic.None<String>().hashCode);
      expect(generic.Ok<int, String>(1), isNot(generic.Err<int, String>('1')));
      expect(generic.Box<String>('a'), generic.Box<String>('a'));
    });

    test('keeps its type parameters through functions', () {
      expect(generic.getOr<int>(generic.Some<int>(1), 0), 1);
      expect(generic.getOr<int>(generic.None<int>(), 0), 0);
      expect(
        generic.flatten<String>(
          generic.Some<generic.Option<String>>(generic.Some<String>('a')),
        ),
        generic.Some<String>('a'),
      );
      expect(
        generic.flatten<String>(
          generic.Some<generic.Option<String>>(generic.None<String>()),
        ),
        generic.None<String>(),
      );
      expect(
        generic.flatten<String>(generic.None<generic.Option<String>>()),
        generic.None<String>(),
      );
      expect(
        generic.okOr<int>(generic.Some<int>(1), 'missing'),
        generic.Ok<int, String>(1),
      );
      expect(
        generic.okOr<int>(generic.None<int>(), 'missing'),
        generic.Err<int, String>('missing'),
      );
      expect(generic.unbox<int>(generic.Box<int>(7)), 7);
      expect(
        generic.rebox<int>(generic.Some<generic.Box<int>>(generic.Box<int>(7))),
        generic.Box<generic.Option<int>>(generic.Some<int>(7)),
      );
      expect(
        generic.rebox<int>(generic.None<generic.Box<int>>()),
        generic.Box<generic.Option<int>>(generic.None<int>()),
      );
      expect(generic.isSome<int>(generic.Some<int>(1)), isTrue);
      expect(generic.isSome<int>(generic.None<int>()), isFalse);
      expect(generic.accepted(), generic.Some<String>('accepted'));
      expect(generic.acceptedOrEmpty(true), 'accepted');
      expect(generic.acceptedOrEmpty(false), '');
    });
  });

  group('a recursive datatype', () {
    final stack = recursive.Push<String>(
      'a',
      recursive.Push<String>('b', recursive.Empty<String>()),
    );
    const tree = recursive.Node(
      recursive.Node(recursive.Leaf(), 'a', recursive.Leaf()),
      'b',
      recursive.Node(recursive.Leaf(), 'c', recursive.Leaf()),
    );

    test('compares at every depth', () {
      expect(
        stack,
        recursive.Push<String>(
          'a',
          recursive.Push<String>('b', recursive.Empty<String>()),
        ),
      );
      expect(
        stack,
        isNot(
          recursive.Push<String>(
            'a',
            recursive.Push<String>('c', recursive.Empty<String>()),
          ),
        ),
      );
      expect(recursive.mirror(recursive.mirror(tree)), tree);
      expect(recursive.mirror(tree), isNot(tree));
      expect(recursive.mirror(tree).hashCode, isNot(tree.hashCode));
    });

    test('recurses and matches nested patterns', () {
      expect(recursive.depth<String>(stack), BigInt.two);
      expect(recursive.depth<String>(recursive.Empty<String>()), BigInt.zero);
      expect(recursive.second<String>(stack, 'none'), 'b');
      expect(
        recursive.second<String>(
          recursive.Push<String>('a', recursive.Empty<String>()),
          'none',
        ),
        'none',
      );
      expect(recursive.holds(tree, 'c'), isTrue);
      expect(recursive.holds(tree, 'd'), isFalse);
      expect(recursive.labels(tree), ValueSeq<String>(['a', 'b', 'c']));
      expect(
        recursive.labels(recursive.mirror(tree)),
        ValueSeq<String>(['c', 'b', 'a']),
      );
    });
  });

  group('match', () {
    test('takes literal patterns', () {
      expect(patterns.ofBool(true), 'yes');
      expect(patterns.ofBool(false), 'no');
      expect(patterns.ofLevel(patterns.Level(0)), 'off');
      expect(patterns.ofLevel(patterns.Level(9)), 'full');
      expect(patterns.ofLevel(patterns.Level(4)), 'partial');
      expect(patterns.ofText('red'), patterns.Light.red);
      expect(patterns.ofText('amber'), patterns.Light.amber);
      expect(patterns.ofText('other'), patterns.Light.green);
    });

    test('takes alternatives, binders and tuples', () {
      expect(patterns.warns(patterns.Light.red), isTrue);
      expect(patterns.warns(patterns.Light.amber), isTrue);
      expect(patterns.warns(patterns.Light.green), isFalse);
      expect(
        patterns.echo(const patterns.Missing()),
        patterns.Measured(patterns.Level(0)),
      );
      expect(
        patterns.echo(const patterns.Named('a', patterns.Light.red)),
        const patterns.Named('a', patterns.Light.red),
      );
      expect(patterns.agree(patterns.Light.red, patterns.Light.red), isTrue);
      expect(patterns.agree(patterns.Light.red, patterns.Light.green), isFalse);
    });

    test('takes the first case that fits', () {
      expect(patterns.summary(const patterns.Missing()), 'missing');
      expect(patterns.summary(patterns.Measured(patterns.Level(0))), 'off');
      expect(patterns.summary(patterns.Measured(patterns.Level(3))), 'on');
      expect(
        patterns.summary(const patterns.Named('main', patterns.Light.red)),
        'main is red',
      );
      expect(
        patterns.summary(const patterns.Named('side', patterns.Light.red)),
        'side',
      );
      expect(
        patterns.summary(const patterns.Named('main', patterns.Light.green)),
        'fine',
      );
    });
  });

  group('the probe', () {
    test('matches a shape', () {
      expect(probe.isEmpty(const probe.Empty()), isTrue);
      expect(probe.isEmpty(probe.Square(probe.Side(0))), isTrue);
      expect(probe.isEmpty(probe.Square(probe.Side(2))), isFalse);
      expect(probe.isEmpty(probe.Rect(probe.Side(2), probe.Side(0))), isTrue);
      expect(probe.isEmpty(probe.Rect(probe.Side(2), probe.Side(3))), isFalse);
      expect(probe.Square(probe.Side(2)), probe.Square(probe.Side(2)));
      expect(probe.Square(probe.Side(2)).toString(), 'Square(2)');
    });
  });
}
