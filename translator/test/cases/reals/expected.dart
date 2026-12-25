// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show Rational, ValueSeq;

/// How many of something there are.
extension type const Count._(int _value) implements int {
  /// Creates a [Count] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 1000`.
  factory(int value) {
    if (value >= 0 && value <= 1000) {
      return Count._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 1000, 'value');
  }
}

/// How high something stands.
typedef Level = Rational;

/// A level that was measured [count] times.
final class const Sample(final Count count, final Level level) {
  @override
  bool operator ==(Object other) =>
      other is Sample && other.count == count && other.level == level;

  @override
  int get hashCode => Object.hash(Sample, count, level);

  @override
  String toString() => 'Sample($count, $level)';
}

Rational oneAndAHalf() => Rational(BigInt.from(3), BigInt.two);

Rational two() => Rational(BigInt.two, BigInt.one);

Rational nothing() => Rational(BigInt.zero, BigInt.one);

Rational minusQuarter() => Rational(BigInt.from(-1), BigInt.from(4));

Rational tenth() => Rational(BigInt.one, BigInt.from(10));

/// Its numerator is too large for a Dart int on the web.
Rational fine() => Rational(BigInt.parse('246913578024691357'), BigInt.two);

Rational sum(Rational a, Rational b) => a + b;

Rational difference(Rational a, Rational b) => a - b;

Rational product(Rational a, Rational b) => a * b;

/// [a] divided by [b], and zero when [b] is zero.
Rational quotient(Rational a, Rational b) =>
    b == Rational(BigInt.zero, BigInt.one)
    ? Rational(BigInt.zero, BigInt.one)
    : a / b;

Rational opposite(Rational a) => -a;

bool below(Rational a, Rational b) => a < b;

bool atMost(Rational a, Rational b) => a <= b;

bool above(Rational a, Rational b) => a > b;

bool atLeast(Rational a, Rational b) => a >= b;

bool same(Rational a, Rational b) => a == b;

bool differs(Rational a, Rational b) => a != b;

Rational mixed(Rational a, Rational b, Rational c) =>
    a - b * (c + Rational(BigInt.one, BigInt.one));

Rational grouped(Rational a, Rational b, Rational c) =>
    (a - (b - c)) / Rational(BigInt.two, BigInt.one);

/// Gives [x] back, because nothing is rounded.
Rational thirdTimesThree(Rational x) =>
    x /
    Rational(BigInt.from(3), BigInt.one) *
    Rational(BigInt.from(3), BigInt.one);

/// The [sample] with its level raised by [step].
Sample raised(Sample sample, Rational step) =>
    Sample(sample.count, sample.level + step);

/// The level of each of [samples].
ValueSeq<Rational> levels(ValueSeq<Sample> samples) {
  ValueSeq<Rational> acc = .empty();
  while (true) {
    if (samples.isEmpty) {
      return acc;
    }
    acc += ValueSeq<Rational>([samples[0].level]);
    samples = samples.sublist(1);
  }
}

/// [x] halved [steps] times. A tail call with a real is a loop.
Rational halved(Rational x, Count steps) {
  while (true) {
    if (steps == 0) {
      return x;
    }
    (x, steps) = (x / Rational(BigInt.two, BigInt.one), Count._(steps - 1));
  }
}

/// The sum of [values]. An accumulator over a real stays recursive.
///
/// Recursive: a large input can overflow the stack.
Rational total(ValueSeq<Rational> values) => values.isEmpty
    ? Rational(BigInt.zero, BigInt.one)
    : values[0] + total(values.sublist(1));

Rational fromInt(BigInt n) => Rational.fromBigInt(n);

Rational fromCount(Count count) => Rational.fromInt(count);

Rational unchanged(Rational r) => r;

Rational lengthOf(ValueSeq<Rational> values) =>
    Rational.fromBigInt(BigInt.from(values.length));

/// The largest integer that is not above [r].
BigInt rounded(Rational r) => r.floor();

/// [r] as an integer, and zero when it is not a whole number.
BigInt whole(Rational r) =>
    r == Rational.fromBigInt(r.floor()) ? r.toBigInt() : BigInt.zero;

/// [r] as a count, and zero when it is not one.
Count toCount(Rational r) =>
    r == Rational.fromBigInt(r.floor()) &&
        (Rational(BigInt.zero, BigInt.one) <= r &&
            r <= Rational(BigInt.from(1000), BigInt.one))
    ? Count._(r.toBigInt().toInt())
    : Count._(0);

/// The value at the position [r], rounded down, and zero when there is none.
Rational at(ValueSeq<Rational> values, Rational r) =>
    BigInt.zero <= r.floor() && r.floor() < BigInt.from(values.length)
    ? values[r.floor().toInt()]
    : Rational(BigInt.zero, BigInt.one);
