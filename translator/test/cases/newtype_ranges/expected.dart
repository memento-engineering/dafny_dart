// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

extension type Closed._(int _value) implements int {
  /// Creates a [Closed] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `1 <= value <= 1000`.
  Closed(int value)
    : this._(RangeError.checkValueInInterval(value, 1, 1000, 'value'));
}

extension type HalfOpen._(int _value) implements int {
  /// Creates a [HalfOpen] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 255`.
  HalfOpen(int value)
    : this._(RangeError.checkValueInInterval(value, 0, 255, 'value'));
}

extension type Strict._(int _value) implements int {
  /// Creates a [Strict] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `-4 <= value <= 4`.
  Strict(int value)
    : this._(RangeError.checkValueInInterval(value, -4, 4, 'value'));
}

extension type LeftOpen._(int _value) implements int {
  /// Creates a [LeftOpen] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `-4 <= value <= 5`.
  LeftOpen(int value)
    : this._(RangeError.checkValueInInterval(value, -4, 5, 'value'));
}

extension type Conjunction._(int _value) implements int {
  /// Creates a [Conjunction] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `-10 <= value <= 9`.
  Conjunction(int value)
    : this._(RangeError.checkValueInInterval(value, -10, 9, 'value'));
}

Conjunction smallest() => Conjunction._(-10);

HalfOpen middle(HalfOpen n) =>
    n > 200 ? HalfOpen._(n - 100) : HalfOpen._(n + 1);

String signed(Strict n) => switch (n) {
  -1 => 'minus one',
  0 => 'zero',
  _ => 'other',
};

Closed same(Closed n) => n;

BigInt size(HalfOpen n) => BigInt.from(n);

BigInt total(HalfOpen a, BigInt b) => BigInt.from(a) + b;

LeftOpen clamp(BigInt n) {
  if (n <= BigInt.zero) {
    return LeftOpen._(0);
  }
  if (n >= BigInt.from(5)) {
    return LeftOpen._(5);
  }
  return LeftOpen._(n.toInt());
}

BigInt absolute(BigInt n) => n < BigInt.zero ? -n : n;

bool inStep(HalfOpen a, Strict b) => a.toInt() != b;
