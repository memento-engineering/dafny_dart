import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/exports_provides/expected.dart' as provided;

void main() {
  provided.Graph graph([provided.Kind kind = .updates]) =>
      provided.build(ValueSeq<String>(['a', 'b']), kind);

  group('a hidden class with one constructor', () {
    test('compares by its fields', () {
      expect(graph(), graph());
      expect(graph().hashCode, graph().hashCode);
      expect(graph(), isNot(graph(.obsoletes)));
      expect(graph(), isNot(provided.build(ValueSeq<String>(['a']), .updates)));
      expect(graph(), isNot(provided.tag(graph(), 'x')));
      expect(graph(), isNot(provided.settle(graph())));
      expect(provided.settle(graph()), provided.settle(graph()));
    });

    test('is read by functions of the library', () {
      final built = provided.tag(graph(), 'x');
      expect(provided.nodesOf(built), ValueSeq<String>(['a', 'b']));
      expect(provided.kindOf(built), provided.Kind.updates);
      expect(provided.kindOf(graph(.obsoletes)), provided.Kind.obsoletes);
      expect(provided.isFinal(built), isFalse);
      expect(provided.isFinal(provided.settle(built)), isTrue);
      expect(provided.hasTag(built, 'x'), isTrue);
      expect(provided.hasTag(built, 'y'), isFalse);
      expect(provided.hasTag(provided.settle(built), 'x'), isTrue);
      expect(provided.hasTag(graph(), 'x'), isFalse);
    });

    test('does not remember the order of a set in a hidden field', () {
      final one = provided.tag(provided.tag(graph(), 'x'), 'y');
      final other = provided.tag(provided.tag(graph(), 'y'), 'x');
      expect(one, other);
      expect(one.hashCode, other.hashCode);
    });

    test('prints its name and its fields', () {
      final nodes = ValueSeq<String>(['a', 'b']);
      final tags = ValueSet<String>(['x']);
      expect(
        provided.tag(graph(), 'x').toString(),
        'Graph($nodes, Kind.updates, false, $tags)',
      );
    });

    test('is an element of a set by its content', () {
      final graphs = ValueSet<provided.Graph>([graph(), graph()]);
      expect(graphs.length, 1);
      expect(graphs.contains(graph()), isTrue);
    });
  });

  group('a hidden class for each constructor', () {
    test('compares by constructor and by field', () {
      expect(provided.round('a', true), provided.round('a', true));
      expect(
        provided.round('a', true).hashCode,
        provided.round('a', true).hashCode,
      );
      expect(provided.round('a', true), isNot(provided.round('b', true)));
      expect(provided.round('a', true), isNot(provided.round('a', false)));
      expect(provided.boxed('a', '!'), provided.boxed('a', '!'));
      expect(provided.boxed('a', '!'), isNot(provided.boxed('a', '?')));
      expect(provided.boxed('a', '!'), isNot(provided.boxed('b', '!')));
      expect(provided.round('a', true), isNot(provided.boxed('a', '')));
    });

    test('is read and matched by functions of the library', () {
      expect(provided.nameOf(provided.round('a', true)), 'a');
      expect(provided.nameOf(provided.boxed('b', '!')), 'b');
      expect(provided.isRound(provided.round('a', true)), isTrue);
      expect(provided.isRound(provided.boxed('b', '!')), isFalse);
      expect(provided.describe(provided.round('a', true)), 'a');
      expect(provided.describe(provided.round('a', false)), 'ring a');
      expect(provided.describe(provided.boxed('b', '!')), 'b!');
    });
  });

  group('constructors without arguments', () {
    final red = provided.start();
    final green = provided.next(red);
    final amber = provided.next(green);

    test('go round', () {
      expect(green, isNot(red));
      expect(amber, isNot(red));
      expect(amber, isNot(green));
      expect(provided.next(amber), red);
      expect(provided.next(amber).hashCode, red.hashCode);
    });

    test('are told apart', () {
      expect([red, amber, green].map(provided.isGo), [false, false, true]);
      expect([red, amber, green].map(provided.isStop), [true, false, false]);
    });

    test('go into a revealed datatype, which Dart builds by hand', () {
      final stamp = provided.Stamp(green, .updates);
      expect(stamp, provided.stamped(green, .updates));
      expect(stamp, isNot(provided.stamped(red, .updates)));
      expect(stamp, isNot(provided.stamped(green, .obsoletes)));
      expect(provided.lightOf(stamp), green);
      expect(stamp.light, green);
    });

    test('work for one constructor alone', () {
      expect(provided.issue(), provided.issue());
      expect(provided.issue().hashCode, provided.issue().hashCode);
      expect(provided.punch(provided.issue()), 'punched');
    });
  });

  test('a generic hidden class holds what it was given', () {
    expect(provided.unwrap<String>(provided.wrap<String>('a')), 'a');
    expect(provided.wrap<String>('a'), provided.wrap<String>('a'));
    expect(provided.wrap<String>('a'), isNot(provided.wrap<String>('b')));
    expect(
      provided.wrap<ValueSeq<String>>(ValueSeq<String>(['a'])),
      provided.wrap<ValueSeq<String>>(ValueSeq<String>(['a'])),
    );
  });
}
