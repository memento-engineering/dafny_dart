import 'package:test/test.dart';

import '../cases/function_values/expected.dart';

/// More steps than a stack has frames, if each of them took one.
const many = 100000;

BigInt big(int value) => BigInt.from(value);

ValueSeq<BigInt> ints(Iterable<int> values) =>
    ValueSeq<BigInt>(values.map(BigInt.from));

void main() {
  final empty = ints([]);

  group('a function parameter', () {
    test('is applied to every element', () {
      expect(shifted(ints([1, 2, 3]), BigInt.one), ints([3, 4, 5]));
      expect(doubled(ints([3, -1])), ints([6, -2]));
      expect(capped(ints([3, 20])), ints([9, 100]));
      expect(stepped(ints([1, -1])), ints([2, 0]));
      expect(clamped(ints([3, -2, 0])), ints([3, 0, 0]));
      expect(squared(ints([3, -2])), ints([9, 4]));
    });

    test('selects elements', () {
      expect(positive(ints([-1, 0, 2])), ints([2]));
    });

    test('folds a long sequence without a stack overflow', () {
      expect(total(empty), BigInt.zero);
      expect(total(ints(Iterable.generate(many, (_) => 1))), big(many));
    });

    test('takes a lambda with two parameters', () {
      expect(weighted(ints([1, 2, 3]), big(10)), big(60));
    });

    test('gives the base value for an empty sequence', () {
      expect(shifted(empty, BigInt.one), empty);
      expect(doubled(empty), empty);
      expect(capped(empty), empty);
      expect(stepped(empty), empty);
      expect(clamped(empty), empty);
      expect(squared(empty), empty);
      expect(tamed(empty), BigInt.zero);
      expect(hidden(empty), BigInt.zero);
      expect(weighted(empty, big(3)), BigInt.zero);
      expect(positive(empty), empty);
      expect(wrapped(empty), ValueSeq<ValueSeq<BigInt>>([]));
      expect(scaledBy(empty, BigInt.two), empty);
      expect(lifted(empty, big(7)), big(7));
      expect(liftedLater(empty, big(7)), big(7));
    });
  });

  group('a named function as a value', () {
    test('can be generic', () {
      expect(
        wrapped(ints([1, 2])),
        ValueSeq<ValueSeq<BigInt>>([
          ints([1]),
          ints([2]),
        ]),
      );
    });

    test('can have a parameter with a default value', () {
      expect(nudged(big(5)), big(4));
    });

    test('can be a method and a static method', () {
      expect(scaledBy(ints([1, 2]), big(3)), ints([3, 6]));
    });
  });

  test('a function that returns a function is called in two steps', () {
    expect(added(BigInt.two, big(5)), big(7));
    expect(moved(big(5), true), big(6));
    expect(moved(big(5), false), big(4));
  });

  test('a function takes a function that takes a function', () {
    expect(probed(big(5)), big(7));
  });

  test('a lambda is called where it stands', () {
    expect(atOnce(BigInt.one), BigInt.two);
    expect(joined(BigInt.two, big(3)), big(5));
    expect(found(big(4)), big(4));
    expect(found(big(-4)), BigInt.zero);
  });

  test('a lambda without parameters keeps what it captured', () {
    expect(constant(big(8)), big(8));
  });

  test('a lambda with a block returns its own value inside a loop', () {
    // With the sum so far in its result, the second element would count twice.
    expect(tamed(ints([1, 2, 5])), big(14));
    final ones = ints(Iterable.generate(many, (_) => 1));
    expect(tamed(ones), big(many));
  });

  group('a partial function', () {
    test('is called only where its precondition holds', () {
      expect(share(BigInt.zero), BigInt.zero);
      expect(share(big(7)), big(14));
      expect(share(big(-7)), big(-14));
    });

    test('looks up a key that is there', () {
      final prices = ValueMap<BigInt, BigInt>({BigInt.one: big(30)});
      expect(priceOr(prices, BigInt.one, big(9)), big(30));
      expect(priceOr(prices, BigInt.two, big(9)), big(9));
    });
  });

  group('a lambda that would see a parameter change', () {
    test('keeps the values of its own step', () {
      // A loop that captured its variables would read the last step in each lambda.
      expect(chained(big(10)), big(16));
      expect(lifted(ints([1, 2]), BigInt.zero), big(5));
    });

    test('reads it in a quantifier', () {
      expect(hidden(ints([0, 0, 7, 3])), big(3));
    });

    test('goes through a function that calls itself', () {
      expect(levels(), big(4));
    });

    test('is a loop with the element bound first', () {
      expect(liftedLater(ints([1, 2]), BigInt.zero), big(5));
      final zeros = ints(Iterable.generate(many, (_) => 0));
      expect(liftedLater(zeros, BigInt.zero), big(many));
    });
  });
}
