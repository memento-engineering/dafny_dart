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

  Rational._(this.numerator, this.denominator);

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
