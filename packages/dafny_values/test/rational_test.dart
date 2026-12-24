import 'dart:math';

import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

/// The fraction [numerator] / [denominator] of two small integers.
Rational ratio(int numerator, int denominator) =>
    Rational(BigInt.from(numerator), BigInt.from(denominator));

/// A random integer of up to [maxBits] bits, of either sign.
BigInt nextBig(Random random, int maxBits) {
  var n = BigInt.zero;
  for (var bits = random.nextInt(maxBits + 1); bits > 0; bits--) {
    n = n * BigInt.two + BigInt.from(random.nextInt(2));
  }
  return random.nextBool() ? n : -n;
}

/// A random fraction whose parts have up to 200 bits.
Rational nextRational(Random random) {
  final denominator = nextBig(random, 200);
  return Rational(
    nextBig(random, 200),
    denominator == BigInt.zero ? BigInt.one : denominator,
  );
}

/// Checks that [actual] is [numerator] / [denominator], by cross-multiplying,
/// and that it is in lowest terms with a positive denominator.
void expectFraction(Rational actual, BigInt numerator, BigInt denominator) {
  final reason = '$actual should be $numerator/$denominator';
  expect(
    actual.numerator * denominator,
    numerator * actual.denominator,
    reason: reason,
  );
  expect(actual.denominator > BigInt.zero, isTrue, reason: reason);
  expect(actual.numerator.gcd(actual.denominator), BigInt.one, reason: reason);
}

void main() {
  final zero = Rational.fromInt(0);
  final one = Rational.fromInt(1);

  group('construction', () {
    test('reduces and moves the sign above the line', () {
      final value = ratio(6, -4);
      expect(value.numerator, BigInt.from(-3));
      expect(value.denominator, BigInt.two);
      expect(value, ratio(-3, 2));
      expect(value.hashCode, ratio(-3, 2).hashCode);
      expect(ratio(-6, -4), ratio(3, 2));
      expect(ratio(0, -5).numerator, BigInt.zero);
      expect(ratio(0, -5).denominator, BigInt.one);
    });

    test('takes integers', () {
      for (final n in [-3, 0, 1, 7]) {
        expect(Rational.fromInt(n).numerator, BigInt.from(n));
        expect(Rational.fromInt(n).denominator, BigInt.one);
        expect(Rational.fromBigInt(BigInt.from(n)), Rational.fromInt(n));
      }
      final big = BigInt.two.pow(200);
      expect(Rational.fromBigInt(big).numerator, big);
      expect(Rational.fromBigInt(big).denominator, BigInt.one);
    });

    test('rejects a zero denominator', () {
      expect(() => ratio(1, 0), throwsArgumentError);
      expect(() => ratio(0, 0), throwsArgumentError);
    });
  });

  test('equality and hashing look at both parts', () {
    expect(ratio(1, 3) == ratio(2, 3), isFalse);
    expect(ratio(1, 3) == ratio(1, 2), isFalse);
    expect(one == Object(), isFalse);
    final hashes = {
      for (final (n, d) in [(1, 2), (1, 3), (1, 5), (2, 3), (2, 5), (-1, 2)])
        ratio(n, d).hashCode,
    };
    expect(hashes.length, greaterThan(1));
  });

  group('arithmetic', () {
    test('is exact: one third times three is one', () {
      final third = one / Rational.fromInt(3);
      expect(third * Rational.fromInt(3), one);
      expect(third + third + third, one);
    });

    test('agrees with cross-multiplied integers', () {
      final random = Random(30);
      for (var i = 0; i < 1500; i++) {
        final a = nextRational(random);
        final b = nextRational(random);
        final (n, d) = (a.numerator, a.denominator);
        final (m, e) = (b.numerator, b.denominator);
        expectFraction(a, n, d);
        expectFraction(a + b, n * e + m * d, d * e);
        expectFraction(a - b, n * e - m * d, d * e);
        expectFraction(a * b, n * m, d * e);
        expectFraction(-a, -n, d);
        if (m != BigInt.zero) expectFraction(a / b, n * e, d * m);
      }
    });

    test('obeys the field laws', () {
      final random = Random(31);
      for (var i = 0; i < 1000; i++) {
        final a = nextRational(random);
        final b = nextRational(random);
        final c = nextRational(random);
        expect(a + b, b + a);
        expect(a * b, b * a);
        expect((a + b) + c, a + (b + c));
        expect((a * b) * c, a * (b * c));
        expect(a * (b + c), a * b + a * c);
        expect(a + zero, a);
        expect(a * one, a);
        expect(a + -a, zero);
        expect(a - b, a + -b);
        if (b != zero) {
          expect(b * (one / b), one);
          expect(a / b * b, a);
        }
      }
    });

    test('rejects a zero divisor', () {
      expect(() => one / zero, throwsArgumentError);
      expect(() => zero / zero, throwsArgumentError);
    });
  });

  group('order', () {
    test('has each operator right below, at and above a value', () {
      final half = ratio(1, 2);
      for (final (other, sign) in [
        (ratio(1, 3), 1),
        (ratio(2, 4), 0),
        (ratio(2, 3), -1),
        (ratio(-2, 3), 1),
      ]) {
        final reason = '1/2 against $other';
        expect(half.compareTo(other).sign, sign, reason: reason);
        expect(half < other, sign < 0, reason: reason);
        expect(half <= other, sign <= 0, reason: reason);
        expect(half > other, sign > 0, reason: reason);
        expect(half >= other, sign >= 0, reason: reason);
      }
    });

    test('agrees with cross-multiplied integers', () {
      final random = Random(32);
      for (var i = 0; i < 1500; i++) {
        final a = nextRational(random);
        final b = i % 10 == 0 ? a : nextRational(random);
        final sign = (a.numerator * b.denominator)
            .compareTo(b.numerator * a.denominator)
            .sign;
        expect(a.compareTo(b).sign, sign);
        expect(b.compareTo(a).sign, 0 - sign);
        expect(a < b, sign < 0);
        expect(a <= b, sign <= 0);
        expect(a > b, sign > 0);
        expect(a >= b, sign >= 0);
        expect(a == b, sign == 0);
      }
    });
  });

  group('integers', () {
    test('floor rounds down', () {
      for (final (value, floor) in [
        (ratio(-7, 2), -4),
        (ratio(7, 2), 3),
        (ratio(-4, 1), -4),
        (ratio(-1, 3), -1),
        (zero, 0),
      ]) {
        expect(value.floor(), BigInt.from(floor), reason: '$value');
      }
    });

    test('floor is the largest integer that is not above the value', () {
      final random = Random(33);
      for (var i = 0; i < 1000; i++) {
        final value = nextRational(random);
        final floor = Rational.fromBigInt(value.floor());
        expect(floor <= value, isTrue, reason: '$value');
        expect(floor + one > value, isTrue, reason: '$value');
      }
    });

    test('toBigInt gives an integer and rejects a fraction', () {
      expect(ratio(-6, 2).toBigInt(), BigInt.from(-3));
      expect(() => ratio(1, 2).toBigInt(), throwsStateError);
    });

    test('isInteger and toString tell the two forms apart', () {
      expect(ratio(-7, 2).isInteger, isFalse);
      expect('${ratio(-7, 2)}', '-7/2');
      expect(ratio(3, 1).isInteger, isTrue);
      expect('${ratio(3, 1)}', '3');
    });
  });
}
