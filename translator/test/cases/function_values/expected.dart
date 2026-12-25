// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueMap, ValueSeq;

typedef _Step = BigInt Function(BigInt);

sealed class const _Option<T>();

final class const _None<T>() extends _Option<T> {
  @override
  bool operator ==(Object other) => other is _None<Object?>;

  @override
  int get hashCode => (_None).hashCode;

  @override
  String toString() => '_None()';
}

final class const _Some<T>(final T value) extends _Option<T> {
  @override
  bool operator ==(Object other) =>
      other is _Some<Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(_Some, value);

  @override
  String toString() => '_Some($value)';
}

final class const _Scale(final BigInt factor) {
  @override
  bool operator ==(Object other) => other is _Scale && other.factor == factor;

  @override
  int get hashCode => Object.hash(_Scale, factor);

  @override
  String toString() => '_Scale($factor)';

  BigInt _of(BigInt x) => x * factor;

  static T _same<T>(T x) => x;
}

ValueSeq<B> _map<A, B>(B Function(A) f, ValueSeq<A> s) {
  ValueSeq<B> acc = .empty();
  for (final item in s) {
    acc += ValueSeq<B>([f(item)]);
  }
  return acc;
}

ValueSeq<A> _filter<A>(bool Function(A) keep, ValueSeq<A> s) {
  ValueSeq<A> acc = .empty();
  for (final item in s) {
    if (keep(item)) {
      acc += ValueSeq<A>([item]);
      continue;
    }
  }
  return acc;
}

B _fold<A, B>(B Function(B, A) f, B start, ValueSeq<A> s) {
  for (final item in s) {
    start = f(start, item);
  }
  return start;
}

B _checked<A, B>(B Function(A) f, A x) => f(x);

BigInt _add(BigInt a, BigInt b) => a + b;

BigInt _increment(BigInt x) => x + BigInt.one;

ValueSeq<T> _single<T>(T x) => ValueSeq<T>([x]);

_Step _adder(BigInt n) =>
    (BigInt x) => x + n;

BigInt Function(BigInt) _pick(bool up) =>
    up ? _increment : ((BigInt x) => x - BigInt.one);

BigInt _probeAt(BigInt Function(BigInt Function(BigInt)) g) =>
    g((BigInt x) => x + BigInt.one);

/// Recursive: a large input can overflow the stack.
BigInt Function(BigInt) _chain(
  BigInt step,
  BigInt count,
  BigInt Function(BigInt) f,
) => count == BigInt.zero
    ? f
    : _chain(step + BigInt.one, count - BigInt.one, (BigInt x) => f(x) + step);

/// Recursive: a large input can overflow the stack.
BigInt _depth(BigInt n) => n == BigInt.zero
    ? BigInt.zero
    : BigInt.one +
          _checked<BigInt, BigInt>((BigInt m) => _depth(m), n - BigInt.one);

BigInt _sumTamed(ValueSeq<BigInt> s) {
  BigInt acc = BigInt.zero;
  for (final item in s) {
    final BigInt first = item;
    acc += _checked<BigInt, BigInt>((BigInt x) {
      final BigInt square = x * x;
      if (square > BigInt.from(9)) {
        return BigInt.from(9);
      }
      return square;
    }, first);
  }
  return acc;
}

/// Recursive: a large input can overflow the stack.
BigInt _countHidden(ValueSeq<BigInt> s, BigInt index) {
  if (s.isEmpty) {
    return BigInt.zero;
  }
  final BigInt first = s[0];
  return (_checked<BigInt, bool>(
            (BigInt x) =>
                ValueSeq<BigInt>([x - BigInt.one, x])
                    .any((y) => _increment(y) == index),
            first,
          )
          ? BigInt.one
          : BigInt.zero) +
      _countHidden(s.sublist(1), index + BigInt.one);
}

BigInt _nudge(BigInt x, [bool up = true]) =>
    up ? x + BigInt.one : x - BigInt.one;

BigInt _lower(BigInt Function(BigInt, bool) f, BigInt x) => f(x, false);

BigInt _force(BigInt Function() f) => f();

/// Adds one more than `n` to every element.
ValueSeq<BigInt> shifted(ValueSeq<BigInt> s, BigInt n) {
  final BigInt offset = n + BigInt.one;
  return _map<BigInt, BigInt>((BigInt x) => x + offset, s);
}

/// Doubles every element.
ValueSeq<BigInt> doubled(ValueSeq<BigInt> s) {
  BigInt twice(BigInt x) => BigInt.two * x;
  return _map<BigInt, BigInt>(twice, s);
}

/// The square of every element, and 100 for a larger one.
ValueSeq<BigInt> capped(ValueSeq<BigInt> s) => _map<BigInt, BigInt>((BigInt x) {
  final BigInt square = x * x;
  if (square > BigInt.from(100)) {
    return BigInt.from(100);
  }
  return square;
}, s);

/// The elements above zero.
ValueSeq<BigInt> positive(ValueSeq<BigInt> s) =>
    _filter<BigInt>((BigInt num) => num > BigInt.zero, s);

/// The sum of the elements.
BigInt total(ValueSeq<BigInt> s) => _fold<BigInt, BigInt>(_add, BigInt.zero, s);

/// Every element in a sequence of its own.
ValueSeq<ValueSeq<BigInt>> wrapped(ValueSeq<BigInt> s) =>
    _map<BigInt, ValueSeq<BigInt>>(_single<BigInt>, s);

/// Multiplies every element by `factor`.
ValueSeq<BigInt> scaledBy(ValueSeq<BigInt> s, BigInt factor) {
  final _Scale scale = _Scale(factor);
  return _map<BigInt, BigInt>(
    scale._of,
    _map<BigInt, BigInt>(_Scale._same<BigInt>, s),
  );
}

/// The sum of two numbers.
BigInt added(BigInt n, BigInt x) => _adder(n)(x);

/// The next number, or the one before.
BigInt moved(BigInt n, bool up) => _pick(up)(n);

/// Two more than `n`.
BigInt probed(BigInt n) => _probeAt((BigInt Function(BigInt) f) => f(f(n)));

/// A hundred divided by `parts`, and 0 for no parts.
BigInt share(BigInt parts) => parts == BigInt.zero
    ? BigInt.zero
    : _checked<BigInt, BigInt>(
        (BigInt d) => BigInt.from(100).euclideanDiv(d),
        parts,
      );

/// The price of a key, or `fallback` when it has none.
BigInt priceOr(ValueMap<BigInt, BigInt> prices, BigInt key, BigInt fallback) =>
    prices.containsKey(key)
    ? _checked<BigInt, BigInt>((BigInt k) => prices[k], key)
    : fallback;

/// Six more than `n`, through a chain of functions that add 1, 2 and 3.
BigInt chained(BigInt n) =>
    _chain(BigInt.one, BigInt.from(3), (BigInt x) => x)(n);

/// The depth of a recursion that goes through a function value.
BigInt levels() => _depth(BigInt.from(4));

/// Adds every element and one more for each to `total`. The lambda mentions the sequence.
///
/// Recursive: a large input can overflow the stack.
BigInt lifted(ValueSeq<BigInt> s, BigInt total_) => s.isEmpty
    ? total_
    : lifted(
        s.sublist(1),
        total_ + _checked<BigInt, BigInt>((BigInt x) => x + s[0], BigInt.one),
      );

/// The same, with the element bound in front of the lambda.
BigInt liftedLater(ValueSeq<BigInt> s, BigInt total_) {
  for (final item in s) {
    final BigInt first = item;
    total_ =
        total_ + _checked<BigInt, BigInt>((BigInt x) => x + first, BigInt.one);
  }
  return total_;
}

/// One more than `n`.
BigInt atOnce(BigInt n) => ((BigInt m) => m + BigInt.one)(n);

/// The sum of the squares, each of them at most 9.
BigInt tamed(ValueSeq<BigInt> s) => _sumTamed(s);

/// How many elements are equal to their index, or one less.
BigInt hidden(ValueSeq<BigInt> s) => _countHidden(s, BigInt.zero);

/// The sum of the elements, each times `weight`.
BigInt weighted(ValueSeq<BigInt> s, BigInt weight) => _fold<BigInt, BigInt>(
  (BigInt sum, BigInt x) => sum + x * weight,
  BigInt.zero,
  s,
);

/// The next number of every element. The type of the parameter is inferred.
ValueSeq<BigInt> stepped(ValueSeq<BigInt> s) {
  final BigInt Function(BigInt) step = _increment;
  return _map<BigInt, BigInt>((BigInt x) => step(x), s);
}

/// One less than `x`, through a function with a default value for its second parameter.
BigInt nudged(BigInt x) => _lower(_nudge, x);

/// Every element, and 0 for a negative one.
ValueSeq<BigInt> clamped(ValueSeq<BigInt> s) {
  BigInt clamp(BigInt x) {
    final BigInt least = BigInt.zero;
    if (x < least) {
      return least;
    }
    return x;
  }

  return _map<BigInt, BigInt>(clamp, s);
}

/// `n`, from a lambda without parameters.
BigInt constant(BigInt n) => _force(() => n);

/// The square of every element. The library has a function with the name of the parameter.
ValueSeq<BigInt> squared(ValueSeq<BigInt> s) =>
    _map<BigInt, BigInt>((BigInt total_) => total_ * total_, s);

/// The sum of two numbers.
BigInt joined(BigInt a, BigInt b) =>
    ((BigInt double, BigInt pragma) => double + pragma)(a, b);

/// `n` when it is above zero, and 0 otherwise. The lambda can return either constructor.
BigInt found(BigInt n) =>
    switch (((BigInt m) =>
        m > BigInt.zero ? _Some<BigInt>(m) : const _None<BigInt>())(n)) {
      _None() => BigInt.zero,
      _Some(:final value) => value,
    };
