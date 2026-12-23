import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/arguments/expected.dart' as arguments;
import '../cases/comparison_lists/expected.dart' as comparisons;
import '../cases/ghost_field_patterns/expected.dart' as ghosts;
import '../cases/imports/expected.dart' as imports;
import '../cases/includes/expected.dart' as includes;
import '../cases/naming_main/expected.dart' as naming;
import '../cases/negative_zero/expected.dart' as zeros;
import '../cases/opaque_functions/expected.dart' as opaque;
import '../cases/strings_empty/expected.dart' as strings;

/// A zero that nothing can tell from the literal `0`, on JavaScript too.
void expectPlainZero(int value) {
  expect(value, 0);
  expect(value.isNegative, isFalse);
  expect(value.compareTo(0), 0);
  // An interpolated int is printed another way than an element of a list.
  expect([value].toString(), '[0]');
}

void main() {
  group('a zero of a bounded newtype is never negative', () {
    final zero = zeros.Rate(0);
    final five = zeros.Rate(5);
    final minusFive = zeros.Rate(-5);

    test('after a negation', () {
      expectPlainZero(zeros.negate(zero));
      expectPlainZero(zeros.negateZero());
      expect(zeros.negate(five), -5);
      expect(zeros.negate(minusFive), 5);
    });

    test('after a product', () {
      expectPlainZero(zeros.product(zero, minusFive));
      expectPlainZero(zeros.product(minusFive, zero));
      expectPlainZero(zeros.lessNothing(zero, minusFive));
      expectPlainZero(zeros.doubled(zero));
      expectPlainZero(zeros.area(zeros.Count(0), zeros.Count(3)));
      expectPlainZero(zeros.converted(minusFive, zero));
      expect(zeros.product(five, minusFive), -25);
      expect(zeros.lessNothing(five, minusFive), -25);
      expect(zeros.oneMore(zero, minusFive), 1);
      expect(zeros.doubled(minusFive), -10);
    });

    test('inside a collection', () {
      zeros.listed(zero, minusFive).forEach(expectPlainZero);
      zeros.listed(zero, five).forEach(expectPlainZero);
      expect(zeros.listed(five, five).toList(), [-5, 25, -25]);
    });
  });

  test('two comparisons in one list stay two items', () {
    final one = BigInt.one;
    final two = BigInt.two;
    final minus = -BigInt.one;
    // 1 < 2 holds, and -1 > (1 + 2) * -1 holds.
    expect(comparisons.call(one, two, minus), isTrue);
    expect(comparisons.call(two, one, minus), isFalse);
    expect(comparisons.call(one, two, one), isFalse);
    expect(comparisons.plain(one, two, two), isTrue);
    expect(comparisons.reversed(one, two, minus), isTrue);
    expect(comparisons.deeper(one, two, minus, false), isFalse);
    expect(comparisons.deeper(one, two, one, true), isTrue);
    expect(
      comparisons.elements(one, two, minus),
      ValueSeq<bool>([true, false, true]),
    );
    expect(comparisons.pair(one, two, two, true), (true, true));
    expect(
      comparisons.entries(two, one, one),
      ValueMap<bool, bool>({true: false, false: false}),
    );
    expect(
      comparisons.slice(ValueSeq<String>(['a', 'b']), one, two, minus),
      ValueSeq<String>(['a']),
    );
  });

  test('named arguments arrive at their parameters', () {
    expect(arguments.swapped(), 'x/y');
    expect(arguments.three(), BigInt.from(3));
    expect(arguments.made(), const arguments.Link('x', 'y'));
    expect(arguments.mixed(), 'x/y');
  });

  test('a ghost field that a case names changes nothing', () {
    expect(ghosts.show(const ghosts.Tagged('a', true)), 'a');
    expect(ghosts.show(const ghosts.Tagged('a', false)), '(a)');
    expect(ghosts.isSet(ghosts.Mark.set_), isTrue);
    expect(ghosts.isSet(ghosts.Mark.clear), isFalse);
  });

  test('an empty display of type string is the empty string', () {
    expect(strings.nothing(), '');
    expect(strings.isEmpty(''), isTrue);
    expect(strings.isEmpty('a'), isFalse);
    expect(strings.same('a'), 'a');
    expect(strings.typed(), '\u{1F600}\u{E9}');
    expect(strings.verbatim(), '\u{1F600} \\U{41} \u{E9}');
  });

  test('imports, includes, opacity and the name Main change nothing', () {
    expect(imports.same(imports.Color.red, imports.Color.red), isTrue);
    expect(imports.nameOf(imports.Color.green), 'green');
    expect(includes.title(ValueSeq<String>(['a'])), '# a');
    expect(includes.title(ValueSeq<String>.empty()), '# ');
    expect(opaque.two(), BigInt.two);
    expect(opaque.count(ValueSeq<String>(['a'])), BigInt.one);
    expect(naming.again('a'), 'a');
  });
}
