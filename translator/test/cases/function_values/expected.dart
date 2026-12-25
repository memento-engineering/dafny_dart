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
