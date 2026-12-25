// GENERATED CODE - DO NOT MODIFY BY HAND
//
// Source: input.dfy
// Translator: dafny_dart 0.1.0
// Dafny: 4.11.0
//
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:dafny_values/dafny_values.dart';

export 'package:dafny_values/dafny_values.dart' show ValueSeq, ValueSet;

extension type const Steps._(int _value) implements int {
  /// Creates a [Steps] from an integer in its range.
  ///
  /// Throws a [RangeError] unless `0 <= value <= 1000`.
  factory(int value) {
    if (value >= 0 && value <= 1000) {
      return Steps._(value.withoutNegativeZero);
    }
    throw RangeError.range(value, 0, 1000, 'value');
  }
}

enum Light {
  red,
  amber,
  green;

  /// The light that follows this one.
  Light next() => switch (this) {
    .red => .green,
    .amber => .red,
    .green => .amber,
  };

  bool isRed() => this == .red;

  static Light start() => .red;
}

final class const Label(final String name, final bool pinned) {
  @override
  bool operator ==(Object other) =>
      other is Label && other.name == name && other.pinned == pinned;

  @override
  int get hashCode => Object.hash(Label, name, pinned);

  @override
  String toString() => 'Label($name, $pinned)';

  Label renamed(String name) => name == '' ? this : Label(name, pinned);

  bool isNamed(String name) => this.name == name;

  String title() => pinned ? '* ' + name : name;

  String line() => title() + ';';

  String headed(String title) => title + ': ' + this.title();

  String tagged(String tag) {
    if (this.name == '') {
      return tag;
    }
    final String name = this.name + ' ' + tag;
    return name;
  }

  bool allNamed(ValueSeq<String> names) =>
      names.every((name) => name == this.name);

  ValueSet<String> others(ValueSeq<String> names) => ValueSet<String>([
    for (final name in names)
      if (name != this.name) name,
  ]);

  static Label plain(String name) => Label(name, false);

  static Label blank() => Label.plain('');
}

sealed class const Result<T>() {
  /// The value, or [fallback] for an error.
  T getOr(T fallback) => switch (this) {
    Ok(:final value) => value,
    Err() => fallback,
  };

  Result<(T, U)> both<U>(Result<U> other) => switch (this) {
    Err(:final error) => Err<(T, U)>(error),
    Ok(value: final first) => switch (other) {
      Err(:final error) => Err<(T, U)>(error),
      Ok(value: final second) => Ok<(T, U)>((first, second)),
    },
  };

  Result<(T, T)> twin() => both<T>(this);

  String kind() {
    if (this is Ok<T>) {
      return switch (this) {
        Ok() => 'ok',
        Err() => 'error',
      };
    }
    return 'error';
  }

  static (Result<T>, U) of<T, U>(T value, U note) => (Ok<T>(value), note);

  static Result<T> last<T>(ValueSeq<Result<T>> results, Result<T> last) {
    for (final item in results) {
      last = item;
    }
    return last;
  }

  /// Recursive: a large input can overflow the stack.
  static Steps nest<T>(T item, Steps depth) => depth == 0
      ? Steps._(0)
      : Result.nest<ValueSeq<T>>(ValueSeq<T>([item]), Steps._(depth - 1));
}

final class const Ok<T>(final T value) extends Result<T> {
  @override
  bool operator ==(Object other) =>
      other is Ok<Object?> && other.value == value;

  @override
  int get hashCode => Object.hash(Ok, value);

  @override
  String toString() => 'Ok($value)';
}

final class const Err<T>(final String error) extends Result<T> {
  @override
  bool operator ==(Object other) =>
      other is Err<Object?> && other.error == error;

  @override
  int get hashCode => Object.hash(Err, error);

  @override
  String toString() => 'Err($error)';
}

sealed class const Stack<T>() {
  /// The number of elements.
  ///
  /// Recursive: a large input can overflow the stack.
  BigInt length() => switch (this) {
    Empty() => BigInt.zero,
    Push(:final rest) => BigInt.one + rest.length(),
  };
}

final class const Empty<T>() extends Stack<T> {
  @override
  bool operator ==(Object other) => other is Empty<Object?>;

  @override
  int get hashCode => (Empty).hashCode;

  @override
  String toString() => 'Empty()';
}

final class const Push<T>(final T top, final Stack<T> rest) extends Stack<T> {
  @override
  bool operator ==(Object other) =>
      other is Push<Object?> && other.top == top && other.rest == rest;

  @override
  int get hashCode => Object.hash(Push, top, rest);

  @override
  String toString() => 'Push($top, $rest)';
}

sealed class const Size() {
  BigInt get amount;

  BigInt twice() => amount * BigInt.two;

  BigInt plus(Size other) => switch (other) {
    Small(:final amount) => this.amount - amount,
    Large(:final amount, extra: final twice) =>
      this.amount - amount + this.twice() * twice,
  };

  BigInt beyond(Size other) {
    switch (other) {
      case Small(:final amount):
        final BigInt gap = this.amount - amount;
        if (gap < BigInt.zero) {
          return BigInt.zero;
        }
        return gap;
      case Large(extra: final twice):
        final BigInt gap = amount - twice;
        if (gap < BigInt.zero) {
          return this.twice();
        }
        return gap;
    }
  }
}

final class const Small(@override final BigInt amount) extends Size {
  @override
  bool operator ==(Object other) => other is Small && other.amount == amount;

  @override
  int get hashCode => Object.hash(Small, amount);

  @override
  String toString() => 'Small($amount)';
}

final class const Large(@override final BigInt amount, final BigInt extra)
    extends Size {
  @override
  bool operator ==(Object other) =>
      other is Large && other.amount == amount && other.extra == extra;

  @override
  int get hashCode => Object.hash(Large, amount, extra);

  @override
  String toString() => 'Large($amount, $extra)';
}

final class const Scale(final BigInt step) {
  @override
  bool operator ==(Object other) => other is Scale && other.step == step;

  @override
  int get hashCode => Object.hash(Scale, step);

  @override
  String toString() => 'Scale($step)';

  BigInt climb(BigInt from, Steps times) {
    while (true) {
      if (times == 0) {
        return from;
      }
      (from, times) = (from + step, Steps._(times - 1));
    }
  }
}

final class const Meter(final BigInt acc) {
  @override
  bool operator ==(Object other) => other is Meter && other.acc == acc;

  @override
  int get hashCode => Object.hash(Meter, acc);

  @override
  String toString() => 'Meter($acc)';

  BigInt sum(ValueSeq<BigInt> values) {
    BigInt acc = BigInt.zero;
    for (final item in values) {
      acc += item;
    }
    return acc + this.acc;
  }
}

final class const Tag(final String item, final String mark) {
  @override
  bool operator ==(Object other) =>
      other is Tag && other.item == item && other.mark == mark;

  @override
  int get hashCode => Object.hash(Tag, item, mark);

  @override
  String toString() => 'Tag($item, $mark)';

  bool within(ValueSeq<String> names) {
    for (final item in names) {
      if (item == this.item) {
        return true;
      }
    }
    return item == '';
  }

  String closing(ValueSeq<String> names) {
    for (final item in names) {
      if (item == this.mark) {
        return this.item;
      }
    }
    final String mark = this.mark + '.';
    return mark;
  }
}

final class const Bag<item>(final BigInt size) {
  @override
  bool operator ==(Object other) => other is Bag<Object?> && other.size == size;

  @override
  int get hashCode => Object.hash(Bag, size);

  @override
  String toString() => 'Bag($size)';

  bool fits(ValueSeq<ValueSeq<item>> rows) {
    while (true) {
      if (rows.isEmpty) {
        return true;
      }
      if (BigInt.from(rows[0].length) > size) {
        return false;
      }
      rows = rows.sublist(1);
    }
  }
}

final class const Tally(final BigInt count) {
  @override
  bool operator ==(Object other) => other is Tally && other.count == count;

  @override
  int get hashCode => Object.hash(Tally, count);

  @override
  String toString() => 'Tally($count)';

  static Tally zero() => Tally(BigInt.zero);
}

final class const Reading(final BigInt total) {
  @override
  bool operator ==(Object other) => other is Reading && other.total == total;

  @override
  int get hashCode => Object.hash(Reading, total);

  @override
  String toString() => 'Reading($total)';
}

BigInt total(Reading reading) => reading.total;

BigInt extra(Size size) => size.twice();

Light afterRed() => Light.red.next().next();

Light startOf(Light light) => Light.start();

(Result<String>, BigInt) paired(String text, BigInt number) =>
    Result.of<String, BigInt>(text, number);

/// The value of [result], from [Result.getOr].
String valueOr(Result<String> result) => result.getOr('none');

final class const Order(final BigInt amount, final BigInt fee) {
  @override
  bool operator ==(Object other) =>
      other is Order && other.amount == amount && other.fee == fee;

  @override
  int get hashCode => Object.hash(Order, amount, fee);

  @override
  String toString() => 'Order($amount, $fee)';

  BigInt due() => _parts()['amount'] + _parts()['fee'];

  ValueMap<String, BigInt> _parts() =>
      ValueMap<String, BigInt>({'amount': amount, 'fee': fee});

  BigInt shares(BigInt count) => count <= BigInt.zero
      ? BigInt.zero
      : _share(count) + _repeated(BigInt.from(3));

  BigInt _share(BigInt count) => amount.euclideanDiv(count);

  BigInt _repeated(BigInt times) => fee * times;
}

final class const Shelf(final BigInt count) {
  @override
  bool operator ==(Object other) => other is Shelf && other.count == count;

  @override
  int get hashCode => Object.hash(Shelf, count);

  @override
  String toString() => 'Shelf($count)';

  static BigInt leftOf(BigInt count) =>
      count < BigInt.zero ? BigInt.zero : Shelf(count)._left();

  BigInt _left() => count + BigInt.one;
}

final class const Stock._(final ValueSeq<String> _names) {
  @override
  bool operator ==(Object other) => other is Stock && other._names == _names;

  @override
  int get hashCode => Object.hash(Stock, _names);

  @override
  String toString() => 'Stock($_names)';

  static Stock of(ValueSeq<String> names) => Stock._(names);

  BigInt count() => BigInt.from(_names.length);

  bool holds(String name) => _names.contains(name);

  Stock with_(ValueSeq<String> names) => Stock._(_names + names);

  Stock merged(Stock other) => with_(other._names);
}

sealed class const Phase() {
  static Phase first() => const _Idle();

  Phase toggled() => switch (this) {
    _Idle() => const _Busy(),
    _Busy() => const _Idle(),
  };

  bool isIdle() => this is _Idle;
}

final class const _Idle() extends Phase {
  @override
  bool operator ==(Object other) => other is _Idle;

  @override
  int get hashCode => (_Idle).hashCode;

  @override
  String toString() => '_Idle()';
}

final class const _Busy() extends Phase {
  @override
  bool operator ==(Object other) => other is _Busy;

  @override
  int get hashCode => (_Busy).hashCode;

  @override
  String toString() => '_Busy()';
}
