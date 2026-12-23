/// Euclidean division for [int], as Dafny's `/` defines it.
extension EuclideanInt on int {
  /// The Euclidean quotient of this integer by [divisor].
  ///
  /// It is the one integer `q` for which `this == q * divisor + r` holds
  /// with `0 <= r < divisor.abs()`. That `r` is what Dart's `%` already
  /// returns, so `a == a.euclideanDiv(b) * b + a % b` for every non-zero `b`.
  ///
  /// Dart's `~/` rounds toward zero and so differs when this integer is
  /// negative and [divisor] does not divide it: `-7 ~/ 2` is `-3`, and
  /// `(-7).euclideanDiv(2)` is `-4`.
  ///
  /// The result is exact on every platform when both operands and the result
  /// lie within ±(2^53−1). Throws when [divisor] is zero, as `~/` does.
  int euclideanDiv(int divisor) {
    final quotient = this ~/ divisor;
    if (remainder(divisor) >= 0) return quotient;
    return divisor > 0 ? quotient - 1 : quotient + 1;
  }
}

/// Euclidean division for [BigInt], as Dafny's `/` defines it.
extension EuclideanBigInt on BigInt {
  /// The Euclidean quotient of this integer by [divisor].
  ///
  /// It is the one integer `q` for which `this == q * divisor + r` holds
  /// with `0 <= r < divisor.abs()`. That `r` is what Dart's `%` already
  /// returns, so `a == a.euclideanDiv(b) * b + a % b` for every non-zero `b`.
  ///
  /// Dart's `~/` rounds toward zero and so differs when this integer is
  /// negative and [divisor] does not divide it.
  ///
  /// Throws when [divisor] is zero, as `~/` does.
  BigInt euclideanDiv(BigInt divisor) => (this - this % divisor) ~/ divisor;
}

/// Keeps the zero of a compiled product a plain zero.
extension NegativeZeroInt on int {
  /// This integer, with JavaScript's negative zero turned into zero.
  ///
  /// Compiled to JavaScript a Dart [int] is a double, and `0 * -5` is `-0.0`.
  /// That is equal to `0`, but it prints as `-0.0`, it is [isNegative], and
  /// [compareTo] puts it below `0`. On every other platform this changes
  /// nothing.
  ///
  /// Adding zero is no substitute: the compiler to JavaScript removes it.
  int get withoutNegativeZero => this == 0 ? 0 : this;
}
