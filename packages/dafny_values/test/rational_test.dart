import 'dart:math';
import 'dart:typed_data';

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

/// 2^[exponent], for an exponent of either sign.
Rational power(int exponent) => exponent < 0
    ? Rational(BigInt.one, BigInt.two.pow(0 - exponent))
    : Rational.fromBigInt(BigInt.two.pow(exponent));

/// 2^32, spelled out because `1 << 32` is not that on node.
const int wordSize = 4294967296;

/// The double with these two halves of its 64 bits. Node has no access to a
/// 64-bit integer.
double fromBits(int high, int low) {
  final data = ByteData(8)
    ..setUint32(0, high)
    ..setUint32(4, low);
  return data.getFloat64(0);
}

/// The two halves of the 64 bits of [value].
(int, int) bitsOf(double value) {
  final data = ByteData(8)..setFloat64(0, value);
  return (data.getUint32(0), data.getUint32(4));
}

/// A random double, zero or positive, whose biased exponent is from [low] to
/// [high]. The exponent 0 gives a subnormal or zero, and 2046 is the largest.
double nextDouble(Random random, int low, int high) => fromBits(
  (low + random.nextInt(high - low + 1)) * 1048576 + random.nextInt(1048576),
  random.nextInt(wordSize),
);

/// The next double above [value], which is finite and not negative.
double above(double value) {
  final (high, low) = bitsOf(value);
  return low == wordSize - 1 ? fromBits(high + 1, 0) : fromBits(high, low + 1);
}

/// The next double below [value], which is finite and positive.
double below(double value) {
  final (high, low) = bitsOf(value);
  return low == 0 ? fromBits(high - 1, wordSize - 1) : fromBits(high, low - 1);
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

  group('fromDouble', () {
    test('is exact', () {
      final tenth = Rational.fromDouble(0.1);
      expect(tenth.numerator, BigInt.parse('3602879701896397'));
      expect(tenth.denominator, BigInt.parse('36028797018963968'));
      expect(Rational.fromDouble(0.5), ratio(1, 2));
      expect(Rational.fromDouble(-2.75), ratio(-11, 4));
      expect(Rational.fromDouble(3), ratio(3, 1));
      expect(Rational.fromDouble(double.minPositive), power(-1074));
      expect(Rational.fromDouble(-double.minPositive), -power(-1074));
      expect(Rational.fromDouble(double.maxFinite), power(1024) - power(971));
    });

    test('is exact for decimals far from one', () {
      // The expected value is read off the bits: a 53-bit integer times a
      // power of two.
      for (final value in [1e300, 1e-300]) {
        final (high, low) = bitsOf(value);
        final significand =
            BigInt.from(high % 1048576 + 1048576) * BigInt.from(wordSize) +
            BigInt.from(low);
        final exponent = high ~/ 1048576 - 1075;
        expect(
          Rational.fromDouble(value),
          Rational.fromBigInt(significand) * power(exponent),
        );
      }
    });

    test('rejects what is not a finite number', () {
      for (final value in [
        double.nan,
        double.infinity,
        double.negativeInfinity,
      ]) {
        expect(() => Rational.fromDouble(value), throwsArgumentError);
      }
    });

    test('loses the sign of negative zero', () {
      expect(Rational.fromDouble(-0.0), zero);
      expect(Rational.fromDouble(-0.0).toDouble() == 0, isTrue);
      expect(Rational.fromDouble(-0.0).toDouble().isNegative, isFalse);
    });
  });

  group('toDouble', () {
    test('gives back every double that fromDouble took', () {
      final random = Random(34);
      void check(double value) {
        for (final signed in [value, -value]) {
          expect(Rational.fromDouble(signed).toDouble() == signed, isTrue);
        }
      }

      for (var i = 0; i < 2000; i++) {
        check(nextDouble(random, 0, 2046));
        check(nextDouble(random, 0, 0));
        check(nextDouble(random, 963, 1083));
      }
      check(double.minPositive);
      check(double.maxFinite);
      check(0);
    });

    test('rounds a tie to even and anything else to the nearer double', () {
      final random = Random(35);
      final step = power(-1200);
      for (var i = 0; i < 1500; i++) {
        final low = switch (i % 3) {
          0 => nextDouble(random, 0, 2045),
          1 => nextDouble(random, 0, 0),
          _ => nextDouble(random, 963, 1083),
        };
        final high = above(low);
        final middle =
            (Rational.fromDouble(low) + Rational.fromDouble(high)) *
            ratio(1, 2);
        final even = bitsOf(low).$2.isEven ? low : high;
        for (final (value, nearest) in [
          (middle, even),
          (middle - step, low),
          (middle + step, high),
        ]) {
          final reason = 'between $low and $high';
          expect(value.toDouble() == nearest, isTrue, reason: reason);
          expect((-value).toDouble() == -nearest, isTrue, reason: reason);
        }
      }
    });

    test('rounds known ties to even', () {
      final edge = power(53);
      expect((edge + one).toDouble(), 9007199254740992.0);
      expect((edge + ratio(3, 1)).toDouble(), 9007199254740996.0);
      expect((one + power(-53)).toDouble(), 1.0);
      expect(
        (one + ratio(3, 1) * power(-53)).toDouble(),
        1.0 + 4.440892098500626e-16,
      );
      // A tie between the largest subnormal and the smallest normal double.
      expect(((edge - one) * power(-1075)).toDouble(), 2.2250738585072014e-308);
    });

    test('overflows from half a step above the largest double', () {
      final cutoff = power(1024) - power(970);
      expect((cutoff - one).toDouble(), double.maxFinite);
      expect(cutoff.toDouble(), double.infinity);
      expect((cutoff + one).toDouble(), double.infinity);
      expect((-(cutoff - one)).toDouble(), -double.maxFinite);
      expect((-cutoff).toDouble(), double.negativeInfinity);
      expect((-(cutoff + one)).toDouble(), double.negativeInfinity);
      expect(power(5000).toDouble(), double.infinity);
    });

    test('underflows to a zero that keeps the sign', () {
      final cutoff = power(-1075);
      expect(cutoff.toDouble() == 0, isTrue);
      expect(cutoff.toDouble().isNegative, isFalse);
      expect((-cutoff).toDouble() == 0, isTrue);
      expect((-cutoff).toDouble().isNegative, isTrue);
      expect((cutoff + power(-1200)).toDouble(), double.minPositive);
      expect((ratio(3, 1) * cutoff).toDouble(), double.minPositive * 2);
      expect(power(-5000).toDouble() == 0, isTrue);
      expect(zero.toDouble() == 0, isTrue);
      expect(zero.toDouble().isNegative, isFalse);
    });

    test('takes parts that are too large for a double', () {
      final huge = BigInt.from(10).pow(400);
      final third = Rational(huge, BigInt.from(3) * huge + BigInt.one);
      expect(third.toDouble(), 1 / 3);
      expect(Rational(huge + BigInt.one, huge).toDouble(), 1.0);
    });

    test('is at least as near as both neighbouring doubles', () {
      final random = Random(36);
      Rational distance(Rational a, double b) {
        final difference = a - Rational.fromDouble(b);
        return difference < zero ? -difference : difference;
      }

      for (var i = 0; i < 1000; i++) {
        final value = nextRational(random);
        if (value == zero) continue;
        final result = value.toDouble();
        expect(result.isNegative, value < zero, reason: '$value');
        final size = value < zero ? -value : value;
        final near = distance(size, result.abs());
        for (final other in [above(result.abs()), below(result.abs())]) {
          expect(near <= distance(size, other), isTrue, reason: '$value');
        }
      }
    });
  });
}
