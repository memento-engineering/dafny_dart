import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

/// The product, computed where the compiler cannot fold it.
int times(int a, int b) => int.parse('$a') * int.parse('$b');

void main() {
  test('a zero product prints, sorts and tests as zero on every platform', () {
    for (final (a, b) in [(0, -5), (-5, 0), (0, 5), (0, 0)]) {
      final zero = times(a, b).withoutNegativeZero;
      expect(zero, 0);
      expect(zero.isNegative, isFalse);
      expect(zero.compareTo(0), 0);
      expect([zero].toString(), '[0]');
    }
  });

  test('every other integer stays as it is', () {
    for (final value in [1, -1, 25, -9007199254740991, 9007199254740991]) {
      expect(value.withoutNegativeZero, value);
    }
  });
}
