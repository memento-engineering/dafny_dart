import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/integers_big/expected.dart' as big;
import '../cases/integers_bounded/expected.dart' as bounded;
import '../cases/lengths/expected.dart' as lengths;
import '../cases/newtype_ranges/expected.dart' as ranges;

/// The largest integer that is exact on every Dart platform: 2^53 - 1.
const maxSafe = 9007199254740991;

void main() {
  group('a bounded newtype', () {
    test('is an int at run time', () {
      final Object cents = bounded.Cents(250);
      expect(cents, isA<int>());
      expect(cents, 250);
      expect(bounded.Cents(250) + 1, 251);
      expect(bounded.Cents(250).toString(), '250');
    });

    test('accepts exactly its range', () {
      expect(bounded.Rate(-100), -100);
      expect(bounded.Rate(100), 100);
      expect(() => bounded.Rate(101), throwsRangeError);
      expect(() => bounded.Rate(-101), throwsRangeError);
      expect(bounded.Cents(maxSafe), maxSafe);
      expect(bounded.Cents(-maxSafe), -maxSafe);
      expect(() => bounded.Cents(maxSafe + 1), throwsRangeError);
      expect(() => bounded.Cents(-maxSafe - 1), throwsRangeError);
    });

    test('takes no NaN and no infinity, which an overflow makes of an int on '
        'JavaScript', () {
      var infinity = int.parse('1');
      for (var i = 0; i < 1100; i++) {
        infinity *= 2;
      }
      final nan = infinity - infinity;
      expect([infinity, nan].toString(), '[Infinity, NaN]');
      for (final value in [nan, infinity, -infinity]) {
        expect(() => bounded.Rate(value), throwsRangeError);
        expect(() => bounded.Cents(value), throwsRangeError);
        // A range without a zero.
        expect(() => ranges.Closed(value), throwsRangeError);
      }
    }, testOn: 'js');

    test('does literals, negation, comparison and multiplication', () {
      expect(bounded.nothing(), 0);
      expect(bounded.debt(), -250);
      expect(bounded.negate(bounded.Cents(7)), -7);
      expect(bounded.negate(bounded.Cents(-maxSafe)), maxSafe);
      expect(bounded.isDebt(bounded.Cents(-1)), isTrue);
      expect(bounded.isDebt(bounded.Cents(0)), isFalse);
      expect(bounded.larger(bounded.Cents(3), bounded.Cents(-4)), 3);
      expect(bounded.toCents(bounded.Rate(-5)), -5);
      expect(bounded.product(bounded.Rate(-100), bounded.Rate(100)), -9999);
    });

    test('divides the Euclidean way', () {
      // Dart's ~/ would give -3, 3 and -3 for the first three.
      expect(bounded.quotient(bounded.Cents(-7), bounded.Rate(2)), -4);
      expect(bounded.quotient(bounded.Cents(-7), bounded.Rate(-2)), 4);
      expect(bounded.quotient(bounded.Cents(7), bounded.Rate(-2)), -3);
      expect(bounded.quotient(bounded.Cents(7), bounded.Rate(2)), 3);
      expect(bounded.quotient(bounded.Cents(-8), bounded.Rate(2)), -4);
      expect(bounded.quotient(bounded.Cents(7), bounded.Rate(0)), 0);
      expect(bounded.halve(bounded.Rate(-1)), -1);
      expect(bounded.halve(bounded.Rate(-99)), -50);
      expect(bounded.halve(bounded.Rate(99)), 49);
    });

    test('takes the remainder that is never negative', () {
      expect(bounded.remainder(bounded.Cents(-7), bounded.Rate(2)), 1);
      expect(bounded.remainder(bounded.Cents(-7), bounded.Rate(-2)), 1);
      expect(bounded.remainder(bounded.Cents(7), bounded.Rate(-2)), 1);
      expect(bounded.remainder(bounded.Cents(7), bounded.Rate(2)), 1);
      expect(bounded.remainder(bounded.Cents(-8), bounded.Rate(2)), 0);
      expect(bounded.remainder(bounded.Cents(7), bounded.Rate(0)), 7);
    });

    test('keeps a == (a / b) * b + a % b', () {
      for (final a in [-maxSafe, -101, -7, -1, 0, 1, 7, 101, maxSafe]) {
        for (final b in [-100, -7, -2, -1, 1, 2, 7, 100]) {
          final q = bounded.quotient(bounded.Cents(a), bounded.Rate(b));
          final r = bounded.remainder(bounded.Cents(a), bounded.Rate(b));
          expect(r, inInclusiveRange(0, b.abs() - 1), reason: '$a % $b');
          expect(
            BigInt.from(q) * BigInt.from(b) + BigInt.from(r),
            BigInt.from(a),
            reason: '$a / $b',
          );
        }
      }
    });

    test('converts to and from int', () {
      expect(bounded.widen(bounded.Rate(-3)), BigInt.from(-3));
      expect(bounded.narrow(BigInt.from(100)), 100);
      expect(bounded.narrow(BigInt.from(-100)), -100);
      expect(bounded.narrow(BigInt.from(101)), 0);
      expect(bounded.narrow(BigInt.parse('100000000000000000000')), 0);
    });
  });

  group('int and nat', () {
    test('have exact literals of any size', () {
      expect(big.zero(), BigInt.zero);
      expect(big.one(), BigInt.one);
      expect(big.two(), BigInt.two);
      expect(big.dozen(), BigInt.from(12));
      expect(big.minusFive(), BigInt.from(-5));
      expect(big.limit().toString(), '9007199254740991');
      expect(big.pastLimit().toString(), '9007199254740992');
      expect(big.pastLimit() - big.limit(), BigInt.one);
      expect(big.huge(), BigInt.two.pow(64));
    });

    test('do arithmetic without overflow', () {
      expect(big.twice(big.huge()), BigInt.two.pow(65));
      expect(big.negate(big.huge()), -BigInt.two.pow(64));
      expect(big.abs(BigInt.from(-3)), BigInt.from(3));
      expect(big.abs(BigInt.from(3)), BigInt.from(3));
      expect(
        big.mixed(BigInt.from(10), BigInt.from(2), BigInt.from(3)),
        BigInt.from(2),
      );
      expect(
        big.grouped(BigInt.from(10), BigInt.from(2), BigInt.from(3)),
        BigInt.from(11),
      );
      expect(big.triangle(BigInt.from(4)), BigInt.from(10));
      expect(big.triangle(BigInt.from(-4)), BigInt.zero);
    });

    test('divide the Euclidean way', () {
      BigInt q(int a, int b) => big.quotient(BigInt.from(a), BigInt.from(b));
      BigInt r(int a, int b) => big.remainder(BigInt.from(a), BigInt.from(b));
      // Dart's ~/ would give -3, 3 and -3 for the first three.
      expect(q(-7, 2), BigInt.from(-4));
      expect(q(-7, -2), BigInt.from(4));
      expect(q(7, -2), BigInt.from(-3));
      expect(q(7, 2), BigInt.from(3));
      expect(q(7, 0), BigInt.zero);
      expect(r(-7, 2), BigInt.one);
      expect(r(-7, -2), BigInt.one);
      expect(r(7, -2), BigInt.one);
      expect(r(7, 0), BigInt.from(7));
      for (final a in [-9, -7, -1, 0, 1, 7, 9]) {
        for (final b in [-3, -2, -1, 1, 2, 3]) {
          expect(q(a, b) * BigInt.from(b) + r(a, b), BigInt.from(a));
          expect(r(a, b) >= BigInt.zero, isTrue, reason: '$a % $b');
          expect(r(a, b) < BigInt.from(b.abs()), isTrue, reason: '$a % $b');
        }
      }
      final wide = -BigInt.two.pow(70) - BigInt.one;
      expect(big.quotient(wide, BigInt.two), -BigInt.two.pow(69) - BigInt.one);
      expect(big.remainder(wide, BigInt.two), BigInt.one);
    });

    test('compare', () {
      expect(big.inRange(BigInt.zero), isTrue);
      expect(big.inRange(BigInt.from(99)), isTrue);
      expect(big.inRange(BigInt.from(100)), isFalse);
      expect(big.inRange(BigInt.from(-1)), isFalse);
      expect(big.isEven(BigInt.from(-4)), isTrue);
      expect(big.isEven(BigInt.from(-3)), isFalse);
    });
  });

  group('a length', () {
    final abc = ValueSeq<String>(['a', 'b', 'c']);
    final none = ValueSeq<String>.empty();

    test('is compared without BigInt', () {
      expect(lengths.isEmpty<String>(none), isTrue);
      expect(lengths.isEmpty<String>(abc), isFalse);
      expect(lengths.hasMembers<int>(ValueSet<int>([1])), isTrue);
      expect(lengths.hasMembers<int>(ValueSet<int>.empty()), isFalse);
      expect(lengths.hasEntries(ValueMap<String, String>({'a': 'b'})), isTrue);
      expect(lengths.hasEntries(ValueMap<String, String>.empty()), isFalse);
      expect(lengths.sameLength<String>(abc, abc.sublist(1)), isFalse);
      expect(lengths.sameLength<String>(abc, abc), isTrue);
      expect(lengths.atMostThree<int>(ValueSet<int>([1, 2, 3])), isTrue);
      expect(lengths.atMostThree<int>(ValueSet<int>([1, 2, 3, 4])), isFalse);
      expect(lengths.muchShorter<String>(none, abc), isTrue);
      expect(lengths.muchShorter<String>(abc.sublist(1), abc), isFalse);
    });

    test('is a BigInt where it is a value', () {
      expect(lengths.length<String>(abc), BigInt.from(3));
      expect(
        lengths.combined<String>(abc, ValueSet<String>(['x'])),
        BigInt.from(4),
      );
      expect(
        lengths.padded<String>(abc, BigInt.two.pow(64)).toString(),
        '18446744073709551619',
      );
    });

    test('indexes and slices', () {
      expect(lengths.last(abc), 'c');
      expect(lengths.last(none), '');
      expect(lengths.withoutLast(abc), ValueSeq<String>(['a', 'b']));
      expect(lengths.withoutLast(none), none);
      expect(lengths.nth(abc, BigInt.one), 'b');
      expect(lengths.nth(abc, BigInt.from(3)), '');
      expect(lengths.nth(abc, BigInt.from(-1)), '');
      expect(lengths.nth(abc, BigInt.two.pow(70)), '');
      expect(lengths.after(abc, BigInt.zero), ValueSeq<String>(['b', 'c']));
      expect(lengths.after(abc, BigInt.two), none);
      expect(lengths.after(abc, BigInt.from(5)), none);
      expect(lengths.at(abc, lengths.Count(2)), 'c');
      expect(lengths.at(abc, lengths.Count(3)), '');
    });

    test('converts to a bounded newtype', () {
      expect(lengths.counted<int>(ValueSet<int>([4, 5])), 2);
      expect(lengths.counted<int>(ValueSet<int>.empty()), 0);
    });
  });
}
