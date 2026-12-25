import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/datatype_methods/expected.dart' as methods;

void main() {
  BigInt big(int value) => BigInt.from(value);
  ValueSeq<String> texts(List<String> values) => ValueSeq<String>(values);

  group('methods of an enum', () {
    test('match on this', () {
      expect(methods.Light.red.next(), methods.Light.green);
      expect(methods.Light.green.next(), methods.Light.amber);
      expect(methods.Light.amber.next(), methods.Light.red);
      expect(methods.afterRed(), methods.Light.amber);
    });

    test('test this', () {
      expect(methods.Light.red.isRed(), isTrue);
      expect(methods.Light.green.isRed(), isFalse);
    });

    test('can be static, and then ignore the value in the Dafny call', () {
      expect(methods.Light.start(), methods.Light.red);
      expect(methods.startOf(.green), methods.Light.red);
    });
  });

  group('methods of a final class', () {
    const label = methods.Label('field', true);

    test('read a field next to a parameter of the same name', () {
      expect(label.isNamed('field'), isTrue);
      expect(label.isNamed('other'), isFalse);
      expect(label.renamed('other'), const methods.Label('other', true));
      expect(label.renamed(''), same(label));
    });

    test('call each other, also next to a parameter of the same name', () {
      expect(label.title(), '* field');
      expect(const methods.Label('field', false).title(), 'field');
      expect(label.line(), '* field;');
      expect(label.headed('head'), 'head: * field');
    });

    test('read a field in front of a variable of the same name', () {
      expect(label.tagged('tag'), 'field tag');
      expect(const methods.Label('', false).tagged('tag'), 'tag');
    });

    test('read a field next to the variable of a closure', () {
      expect(label.allNamed(texts(['field', 'field'])), isTrue);
      expect(label.allNamed(texts(['field', 'other'])), isFalse);
      expect(
        label.others(texts(['field', 'other'])),
        ValueSet<String>(['other']),
      );
    });

    test('can be static', () {
      expect(methods.Label.plain('a'), const methods.Label('a', false));
      expect(methods.Label.blank(), const methods.Label('', false));
      expect(methods.Tally.zero(), methods.Tally(BigInt.zero));
    });
  });

  group('methods of a sealed class', () {
    const methods.Result<String> ok = methods.Ok<String>('a');
    const methods.Result<String> err = methods.Err<String>('e');

    test('match on this', () {
      expect(ok.getOr('b'), 'a');
      expect(err.getOr('b'), 'b');
      expect(methods.valueOr(ok), 'a');
      expect(methods.valueOr(err), 'none');
      expect(ok.kind(), 'ok');
      expect(err.kind(), 'error');
    });

    test('have type parameters of their own', () {
      const other = methods.Ok<bool>(true);
      expect(
        ok.both<bool>(other),
        const methods.Ok<(String, bool)>(('a', true)),
      );
      expect(err.both<bool>(other), const methods.Err<(String, bool)>('e'));
      expect(
        ok.both<bool>(const methods.Err<bool>('f')),
        const methods.Err<(String, bool)>('f'),
      );
      expect(ok.twin(), const methods.Ok<(String, String)>(('a', 'a')));
    });

    test('can be static in a generic class', () {
      expect(methods.Result.of<String, int>('a', 1), (ok, 1));
      expect(methods.paired('a', big(2)), (ok, big(2)));
      expect(methods.Result.last<String>(ValueSeq([err, ok]), err), ok);
      expect(methods.Result.last<String>(ValueSeq.empty(), err), err);
      expect(methods.Result.nest<String>('a', methods.Steps(5)), 0);
    });

    test('read a field next to a pattern variable of the same name', () {
      final size = methods.Small(big(10));
      expect(size.plus(methods.Small(big(3))), big(7));
      expect(size.plus(methods.Large(big(3), big(2))), big(47));
      expect(size.beyond(methods.Small(big(3))), big(7));
      expect(size.beyond(methods.Small(big(11))), BigInt.zero);
      expect(size.beyond(methods.Large(big(1), big(4))), big(6));
      expect(size.beyond(methods.Large(big(1), big(12))), big(20));
    });

    test('read a field that every constructor has', () {
      expect(methods.Small(big(3)).twice(), big(6));
      expect(methods.Large(big(4), big(1)).twice(), big(8));
      expect(methods.extra(methods.Small(big(3))), big(6));
      expect(methods.total(methods.Reading(big(7))), big(7));
    });

    // Dart's class generics are covariant, so the class checks the argument
    // when it runs. The static types of the last call are fine.
    test('check an argument of the type parameter on an upcast value', () {
      const methods.Result<Object> upcast = methods.Ok<String>('a');
      expect(upcast.getOr('b'), 'a');
      expect(() => upcast.getOr(1), throwsA(isA<TypeError>()));
    });
  });

  group('recursive methods', () {
    test('on this are loops', () {
      expect(
        methods.Scale(big(3)).climb(big(1), methods.Steps(1000)),
        big(3001),
      );
      const count = 100000;
      final ones = ValueSeq<BigInt>(List.filled(count, BigInt.one));
      expect(methods.Meter(big(5)).sum(ones), big(count + 5));
    });

    test('read a field next to the variable of a for-in loop', () {
      const tag = methods.Tag('a', 'm');
      expect(tag.within(texts(['b', 'a'])), isTrue);
      expect(tag.within(texts(['b', 'c'])), isFalse);
      expect(const methods.Tag('', 'm').within(texts(['b'])), isTrue);
      expect(tag.closing(texts(['b', 'm'])), 'a');
      expect(tag.closing(texts(['b'])), 'm.');
    });

    test('keep a type parameter with the name of the loop variable', () {
      final bag = methods.Bag<String>(big(1));
      expect(
        bag.fits(
          ValueSeq([
            texts([]),
            texts(['a']),
          ]),
        ),
        isTrue,
      );
      expect(
        bag.fits(
          ValueSeq([
            texts([]),
            texts(['a', 'b']),
          ]),
        ),
        isFalse,
      );
    });

    test('on another receiver go down the value', () {
      const stack = methods.Push<String>(
        'a',
        methods.Push('b', methods.Push('c', methods.Empty())),
      );
      expect(stack.length(), big(3));
      expect(const methods.Empty<String>().length(), BigInt.zero);
    });
  });

  group('methods with an export set', () {
    test('call a private method', () {
      expect(methods.Order(big(2), big(3)).due(), big(5));
    });

    test('call private methods that are not total', () {
      expect(methods.Order(big(7), big(2)).shares(big(2)), big(9));
      expect(methods.Order(big(7), big(2)).shares(big(-1)), BigInt.zero);
      expect(methods.Shelf.leftOf(big(4)), big(5));
      expect(methods.Shelf.leftOf(big(-4)), BigInt.zero);
    });

    test('read the hidden fields of a class', () {
      final stock = methods.Stock.of(texts(['a']));
      expect(stock.count(), big(1));
      expect(stock.holds('a'), isTrue);
      expect(stock.holds('b'), isFalse);
      expect(stock.with_(texts(['b'])), methods.Stock.of(texts(['a', 'b'])));
      expect(
        stock.merged(methods.Stock.of(texts(['c']))),
        methods.Stock.of(texts(['a', 'c'])),
      );
    });

    test('tell the hidden constructors apart', () {
      expect(methods.Phase.first().isIdle(), isTrue);
      expect(methods.Phase.first().toggled().isIdle(), isFalse);
      expect(methods.Phase.first().toggled().toggled(), methods.Phase.first());
    });
  });
}
