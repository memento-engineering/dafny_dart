import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/reals/expected.dart' as reals;

Rational ratio(int numerator, int denominator) =>
    Rational(BigInt.from(numerator), BigInt.from(denominator));

ValueSeq<Rational> ratios(Iterable<Rational> values) =>
    ValueSeq<Rational>(values);

void main() {
  final half = ratio(1, 2);
  final third = ratio(1, 3);
  final zero = ratio(0, 1);

  group('exact arithmetic', () {
    test('dividing by three and multiplying by three changes nothing', () {
      for (var n = -7; n <= 7; n++) {
        for (var d = 1; d <= 7; d++) {
          expect(reals.thirdTimesThree(ratio(n, d)), ratio(n, d));
        }
      }
      final large = Rational((BigInt.one << 70) + BigInt.one, BigInt.from(3));
      expect(reals.thirdTimesThree(large), large);
    });

    test('a quotient is exact, and guarded against zero', () {
      expect(reals.quotient(ratio(1, 1), ratio(3, 1)), third);
      expect(reals.quotient(half, ratio(-3, 4)), ratio(-2, 3));
      expect(reals.quotient(half, zero), zero);
    });

    test('grouping is kept', () {
      // 1/2 - 1/3 * (2 + 1), and (1/2 - (1/3 - 2)) / 2.
      expect(reals.mixed(half, third, ratio(2, 1)), ratio(-1, 2));
      expect(reals.grouped(half, third, ratio(2, 1)), ratio(13, 12));
    });

    test('the other operators', () {
      expect(reals.sum(half, third), ratio(5, 6));
      expect(reals.difference(third, half), ratio(-1, 6));
      expect(reals.product(half, third), ratio(1, 6));
      expect(reals.opposite(half), ratio(-1, 2));
    });
  });

  test('literals are the numbers they are written as', () {
    void check(Rational literal, BigInt numerator, int denominator) {
      expect(literal.numerator, numerator);
      expect(literal.denominator, BigInt.from(denominator));
    }

    check(reals.oneAndAHalf(), BigInt.from(3), 2);
    check(reals.two(), BigInt.two, 1);
    check(reals.nothing(), BigInt.zero, 1);
    check(reals.minusQuarter(), BigInt.from(-1), 4);
    check(reals.tenth(), BigInt.one, 10);
    check(reals.fine(), BigInt.parse('246913578024691357'), 2);
  });

  test('comparisons', () {
    final low = ratio(-1, 2);
    expect(reals.below(low, third), isTrue);
    expect(reals.below(third, low), isFalse);
    expect(reals.below(third, third), isFalse);
    expect(reals.atMost(low, third), isTrue);
    expect(reals.atMost(third, low), isFalse);
    expect(reals.atMost(third, third), isTrue);
    expect(reals.above(third, low), isTrue);
    expect(reals.above(low, third), isFalse);
    expect(reals.above(low, low), isFalse);
    expect(reals.atLeast(third, low), isTrue);
    expect(reals.atLeast(low, third), isFalse);
    expect(reals.atLeast(low, low), isTrue);
    expect(reals.same(low, ratio(2, -4)), isTrue);
    expect(reals.same(low, third), isFalse);
    expect(reals.differs(low, third), isTrue);
    expect(reals.differs(low, ratio(2, -4)), isFalse);
  });

  group('conversions', () {
    test('Floor rounds down, also below zero', () {
      expect(reals.rounded(ratio(-7, 2)), BigInt.from(-4));
      expect(reals.rounded(ratio(7, 2)), BigInt.from(3));
      expect(reals.rounded(ratio(-3, 1)), BigInt.from(-3));
    });

    test('a double comes back unchanged', () {
      for (final value in [0.1, -2.5, 1e300, 5e-324]) {
        final result = reals.thirdTimesThree(Rational.fromDouble(value));
        expect(result.toDouble(), value);
      }
    });

    test('from integers', () {
      expect(reals.fromInt(BigInt.from(-5)), ratio(-5, 1));
      expect(reals.fromCount(reals.Count(12)), ratio(12, 1));
      expect(reals.unchanged(third), third);
      expect(reals.lengthOf(ratios([half, third])), ratio(2, 1));
    });

    test('to int, when the number is whole', () {
      expect(reals.whole(ratio(-6, 2)), BigInt.from(-3));
      expect(reals.whole(half), BigInt.zero);
    });

    test('to a bounded newtype, when the number is whole and in range', () {
      expect(reals.toCount(ratio(14, 2)), 7);
      expect(reals.toCount(ratio(1000, 1)), 1000);
      expect(reals.toCount(ratio(7, 2)), 0);
      expect(reals.toCount(ratio(1001, 1)), 0);
      expect(reals.toCount(ratio(-1, 1)), 0);
    });

    test('as an index', () {
      final values = ratios([half, third]);
      expect(reals.at(values, ratio(3, 2)), third);
      expect(reals.at(values, ratio(2, 1)), zero);
      expect(reals.at(values, ratio(-1, 2)), zero);
    });
  });

  test('a datatype with a real compares by the number', () {
    final a = reals.Sample(reals.Count(3), ratio(1, 2));
    final b = reals.Sample(reals.Count(3), ratio(2, 4));
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(reals.Sample(reals.Count(3), third)));
    expect(reals.raised(a, third), reals.Sample(reals.Count(3), ratio(5, 6)));
  });

  test('sequences of reals', () {
    final samples = ValueSeq<reals.Sample>([
      reals.Sample(reals.Count(1), half),
      reals.Sample(reals.Count(2), third),
    ]);
    expect(reals.levels(samples), ratios([half, third]));
    expect(reals.total(ratios([half, third, ratio(1, 6)])), ratio(1, 1));
    expect(reals.total(ratios([])), zero);
  });

  test('a loop halves exactly', () {
    expect(reals.halved(third, reals.Count(0)), third);
    expect(
      reals.halved(ratio(1, 1), reals.Count(100)),
      Rational(BigInt.one, BigInt.one << 100),
    );
  });
}
