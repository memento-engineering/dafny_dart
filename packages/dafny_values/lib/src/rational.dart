import 'euclidean.dart';

/// An exact fraction of two integers, which can hold Dafny's `real`.
///
/// Dafny's `real` is an exact number: `1.0 / 3.0 * 3.0 == 1.0` is a theorem.
/// A [double] is not exact, so it cannot stand in for one. The arithmetic and
/// the comparisons here are exact, whatever the size of the integers.
///
/// A value has one representation: lowest terms with a positive
/// [denominator]. So two equal numbers have equal parts, and `==` and
/// [hashCode] follow the number. A [Rational] is not equal to a [BigInt], an
/// [int] or a [double] of the same value.
///
/// The integers can grow with every operation, and a long computation can
/// grow slow with them.
final class Rational implements Comparable<Rational> {
  /// Creates the fraction [numerator] / [denominator], in lowest terms.
  ///
  /// `Rational(BigInt.from(6), BigInt.from(-4))` is `-3/2`. Throws an
  /// [ArgumentError] when [denominator] is zero.
  factory Rational(BigInt numerator, BigInt denominator) {
    if (denominator == BigInt.zero) {
      throw ArgumentError.value(denominator, 'denominator', 'must not be zero');
    }
    final gcd = numerator.gcd(denominator);
    final divisor = denominator.isNegative ? -gcd : gcd;
    return Rational._(numerator ~/ divisor, denominator ~/ divisor);
  }

  /// Creates the fraction that is the integer [value].
  Rational.fromBigInt(BigInt value) : this._(value, BigInt.one);

  /// Creates the fraction that is the integer [value].
  Rational.fromInt(int value) : this.fromBigInt(BigInt.from(value));

  /// Creates the fraction that is exactly [value].
  ///
  /// Every finite double is a fraction whose denominator is a power of two,
  /// and the result is that fraction. It is not the decimal the double was
  /// written as: `Rational.fromDouble(0.1)` is
  /// `3602879701896397/36028797018963968` and not one tenth, which is
  /// `Rational(BigInt.one, BigInt.from(10))`.
  ///
  /// Negative zero gives zero. Throws an [ArgumentError] when [value] is not
  /// a number or is infinite.
  factory Rational.fromDouble(double value) {
    if (!value.isFinite) {
      throw ArgumentError.value(value, 'value', 'must be finite');
    }
    if (value == value.truncateToDouble()) {
      return Rational.fromBigInt(BigInt.from(value));
    }
    // Multiplying by a power of two only moves the exponent, so both products
    // are exact. Every finite double times 2^1074 is an integer, and one that
    // needs the second product is below 2^-480, so it cannot overflow.
    final scaled = value * _scale.toDouble();
    if (scaled == scaled.truncateToDouble()) {
      return Rational(BigInt.from(scaled), _scale);
    }
    return Rational(BigInt.from(scaled * _scale.toDouble()), _scale * _scale);
  }

  Rational._(this.numerator, this.denominator);

  /// 2^537. Its square is 2^1074, the denominator of the smallest double.
  static final BigInt _scale = BigInt.one << 537;

  /// The integer above the line. It carries the sign of the fraction.
  final BigInt numerator;

  /// The integer below the line. It is positive and has no factor in common
  /// with [numerator], so it is one when that is zero.
  final BigInt denominator;

  /// The exact sum of this fraction and [other].
  Rational operator +(Rational other) => Rational(
    numerator * other.denominator + other.numerator * denominator,
    denominator * other.denominator,
  );

  /// The exact difference of this fraction and [other].
  Rational operator -(Rational other) => Rational(
    numerator * other.denominator - other.numerator * denominator,
    denominator * other.denominator,
  );

  /// The exact product of this fraction and [other].
  Rational operator *(Rational other) =>
      Rational(numerator * other.numerator, denominator * other.denominator);

  /// The exact quotient of this fraction by [other].
  ///
  /// Throws an [ArgumentError] when [other] is zero.
  Rational operator /(Rational other) {
    if (other.numerator == BigInt.zero) {
      throw ArgumentError.value(other, 'other', 'must not be zero');
    }
    return Rational(
      numerator * other.denominator,
      denominator * other.numerator,
    );
  }

  /// This fraction with the opposite sign.
  Rational operator -() => Rational._(-numerator, denominator);

  /// Compares the two numbers: negative when this fraction is below [other],
  /// zero when they are equal and positive when it is above.
  @override
  int compareTo(Rational other) =>
      (numerator * other.denominator).compareTo(other.numerator * denominator);

  /// Whether this fraction is below [other].
  bool operator <(Rational other) => compareTo(other) < 0;

  /// Whether this fraction is below [other] or equal to it.
  bool operator <=(Rational other) => compareTo(other) <= 0;

  /// Whether this fraction is above [other].
  bool operator >(Rational other) => compareTo(other) > 0;

  /// Whether this fraction is above [other] or equal to it.
  bool operator >=(Rational other) => compareTo(other) >= 0;

  /// The largest integer that is not above this fraction: Dafny's `r.Floor`.
  ///
  /// It rounds down and not toward zero: the floor of `-7/2` is `-4`.
  BigInt floor() => numerator.euclideanDiv(denominator);

  /// Whether this fraction is a whole number.
  bool get isInteger => denominator == BigInt.one;

  /// This fraction as an integer.
  ///
  /// Throws a [StateError] unless [isInteger]. Use [floor] to round down.
  BigInt toBigInt() {
    if (!isInteger) throw StateError('$this is not an integer');
    return numerator;
  }

  /// The double nearest to this fraction.
  ///
  /// It rounds once, as IEEE 754 does: to the nearest double, and to the one
  /// with an even significand when two are equally near. So
  /// `Rational.fromDouble(d).toDouble()` is `d`, except that negative zero
  /// comes back as `0.0`.
  ///
  /// The result can be an infinity or a zero for a fraction that is neither:
  /// infinity at 2^1024 - 2^970 and above, and zero at 2^-1075 and below.
  /// Negative fractions mirror this, and a negative one that rounds to zero
  /// gives `-0.0`. Zero itself gives `0.0`.
  double toDouble() {
    if (numerator == BigInt.zero) return 0;
    final magnitude = _nearestDouble(numerator.abs(), denominator);
    return numerator.isNegative ? -magnitude : magnitude;
  }

  /// The double nearest to [n] / [d], for a positive [n] and [d].
  static double _nearestDouble(BigInt n, BigInt d) {
    // The largest power of two that is not above n / d: 2^k or 2^(k - 1).
    final k = n.bitLength - d.bitLength;
    final reachesK = k < 0 ? n << -k >= d : n >= d << k;
    final exponent = reachesK ? k : k - 1;

    // The result is q * 2^e, where q has 53 bits, or fewer for a subnormal.
    final e = exponent < -1022 ? -1074 : exponent - 52;
    final dividend = e < 0 ? n << -e : n;
    final divisor = e < 0 ? d : d << e;
    final quotient = dividend ~/ divisor;
    final rest = dividend.remainder(divisor);
    final half = (rest << 1).compareTo(divisor);
    final roundsUp = half > 0 || (half == 0 && quotient.isOdd);
    final q = roundsUp ? quotient + BigInt.one : quotient;

    // The largest double is just below 2^1024, so a value that rounds to
    // 2^1024 or more overflows.
    if (q.bitLength + e > 1024) return double.infinity;
    if (e >= 0) return (q << e).toDouble();
    // Two exact steps, because 2^1074 itself is not a finite double.
    final a = -e ~/ 2;
    final b = -e - a;
    return q.toDouble() /
        (BigInt.one << a).toDouble() /
        (BigInt.one << b).toDouble();
  }

  /// Whether [other] is a [Rational] of the same value.
  @override
  bool operator ==(Object other) =>
      other is Rational &&
      other.numerator == numerator &&
      other.denominator == denominator;

  @override
  int get hashCode => Object.hash(numerator, denominator);

  /// The fraction as `numerator/denominator`, or the numerator alone for an
  /// integer: `-7/2`, `3`.
  @override
  String toString() => isInteger ? '$numerator' : '$numerator/$denominator';
}
