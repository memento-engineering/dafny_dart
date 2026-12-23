import 'dart:math';

import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

/// The largest integer that a double, and so JavaScript, holds exactly.
const int maxSafe = 9007199254740991;

/// Checks the defining law of Euclidean division in [BigInt], where nothing
/// can overflow or round. The law has exactly one solution, so it is a
/// complete specification of both results.
void expectLaw(BigInt a, BigInt b, BigInt q, BigInt r) {
  expect(q * b + r, a, reason: '$a / $b = $q rest $r');
  expect(r >= BigInt.zero && r < b.abs(), isTrue, reason: '$a % $b = $r');
}

void checkInt(int a, int b) {
  final q = a.euclideanDiv(b);
  final r = a % b;
  expectLaw(BigInt.from(a), BigInt.from(b), BigInt.from(q), BigInt.from(r));
  // On the web a zero can carry a sign, which isNegative and compareTo show.
  expect(q == 0 && q.isNegative, isFalse, reason: '$a / $b is -0');
  expect(r == 0 && r.isNegative, isFalse, reason: '$a % $b is -0');
}

void checkBig(BigInt a, BigInt b) => expectLaw(a, b, a.euclideanDiv(b), a % b);

/// A random integer within ±(2^53−1) whose magnitude has a random size.
int nextSafe(Random random) {
  var n = 0;
  for (var bits = random.nextInt(54); bits > 0; bits--) {
    n = n * 2 + random.nextInt(2);
  }
  return random.nextBool() ? n : 0 - n;
}

BigInt nextBig(Random random) {
  var n = BigInt.zero;
  for (var bits = random.nextInt(300); bits > 0; bits--) {
    n = n * BigInt.two + BigInt.from(random.nextInt(2));
  }
  return random.nextBool() ? n : -n;
}

void main() {
  test('gives the quotients and remainders Dafny defines', () {
    for (final (a, b, q, r) in [
      (7, 2, 3, 1),
      (7, -2, -3, 1),
      (-7, 2, -4, 1),
      (-7, -2, 4, 1),
      (6, 2, 3, 0),
      (6, -2, -3, 0),
      (-6, 2, -3, 0),
      (-6, -2, 3, 0),
      (1, 5, 0, 1),
      (1, -5, 0, 1),
      (-1, 5, -1, 4),
      (-1, -5, 1, 4),
      (0, 5, 0, 0),
      (0, -5, 0, 0),
    ]) {
      expect(a.euclideanDiv(b), q, reason: '$a / $b');
      expect(a % b, r, reason: '$a % $b');
      final (bigA, bigB) = (BigInt.from(a), BigInt.from(b));
      expect(bigA.euclideanDiv(bigB), BigInt.from(q), reason: 'big $a / $b');
      expect(bigA % bigB, BigInt.from(r), reason: 'big $a % $b');
    }
  });

  test('holds for every small pair', () {
    for (var a = -25; a <= 25; a++) {
      for (var b = -12; b <= 12; b++) {
        if (b == 0) continue;
        checkInt(a, b);
        checkBig(BigInt.from(a), BigInt.from(b));
      }
    }
  });

  test('holds at the edges of the safe, 32-bit and 31-bit ranges', () {
    const edges = [
      1,
      2,
      3,
      10,
      94906265,
      94906266,
      1073741823,
      1073741824,
      2147483647,
      2147483648,
      2147483649,
      4294967295,
      4294967296,
      4503599627370495,
      4503599627370496,
      4503599627370497,
      maxSafe - 2,
      maxSafe - 1,
      maxSafe,
    ];
    for (final x in [0, ...edges]) {
      for (final y in edges) {
        for (final (a, b) in [(x, y), (0 - x, y), (x, 0 - y), (0 - x, 0 - y)]) {
          checkInt(a, b);
          checkBig(BigInt.from(a), BigInt.from(b));
        }
      }
    }
  });

  test('holds just below and above exact multiples near the edge', () {
    // Here a double quotient lies closest to a whole number, which is where
    // JavaScript's division would round the wrong way if it could.
    final random = Random(20);
    for (var i = 0; i < 3000; i++) {
      final b = nextSafe(random);
      if (b == 0) continue;
      final top = (maxSafe - 1) ~/ b.abs();
      final a = (top - random.nextInt(3)) * b;
      for (final near in [a - 1, a, a + 1]) {
        if (near.abs() > maxSafe) continue;
        checkInt(near, b);
        checkInt(0 - near, b);
      }
    }
  });

  test('holds for random int operands', () {
    final random = Random(21);
    for (var i = 0; i < 5000; i++) {
      final a = nextSafe(random);
      final b = nextSafe(random);
      if (b != 0) checkInt(a, b);
    }
  });

  test('holds for random BigInt operands of up to 300 bits', () {
    final random = Random(22);
    for (var i = 0; i < 3000; i++) {
      final a = nextBig(random);
      final b = nextBig(random);
      if (b == BigInt.zero) continue;
      checkBig(a, b);
      checkBig(a * b, b);
      checkBig(a * b - BigInt.one, b);
    }
  });

  test('throws on division by zero', () {
    for (final a in [-1, 0, 1]) {
      expect(() => a.euclideanDiv(0), throwsUnsupportedError);
      expect(
        () => BigInt.from(a).euclideanDiv(BigInt.zero),
        throwsUnsupportedError,
      );
    }
  });
}
