import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/loops_for_in/expected.dart' as walks;
import '../cases/loops_for_in_name/expected.dart' as marks;

/// Whether ints are doubles, as they are in JavaScript.
const isJavaScript = identical(0, 0.0);

/// More steps than a stack has frames, on the VM and under node.
const many = isJavaScript ? 200000 : 1000000;

ValueSeq<BigInt> ints(Iterable<int> values) =>
    ValueSeq<BigInt>(values.map(BigInt.from));

ValueSeq<String> strings(Iterable<String> values) => ValueSeq<String>(values);

/// The options with these texts, where null stands for `None`.
ValueSeq<walks.Option<String>> options(Iterable<String?> texts) =>
    ValueSeq<walks.Option<String>>([
      for (final text in texts)
        if (text == null)
          const walks.None<String>()
        else
          walks.Some<String>(text),
    ]);

ValueSeq<ValueSet<String>> sets(Iterable<Iterable<String>> values) =>
    ValueSeq<ValueSet<String>>(values.map(ValueSet<String>.new));

void main() {
  final zero = BigInt.zero;
  final noNames = strings([]);
  final noOptions = options([]);

  group('a for-in loop', () {
    test('keeps the last value that it was given', () {
      expect(walks.lastNamed(noNames, 'z'), 'z');
      expect(walks.lastNamed(strings(['a', '', 'b', '']), 'z'), 'b');
      expect(walks.lastNamed(strings(['', '']), 'z'), 'z');
    });

    test('collects a sum', () {
      expect(walks.total(ints([])), zero);
      expect(walks.total(ints([5, -7, 40])), BigInt.from(38));
    });

    test('changes a second parameter on each step', () {
      expect(walks.spend(ints([]), BigInt.from(9)), BigInt.from(9));
      expect(walks.spend(ints([1, 2, 10]), BigInt.from(9)), BigInt.from(-4));
    });

    test('reads the parameters as its own step found them', () {
      expect(walks.rises(ints([]), zero, true), isTrue);
      expect(walks.rises(ints([]), zero, false), isFalse);
      expect(walks.rises(ints([1, 3, 2]), zero, true), isFalse);
      expect(walks.rises(ints([1, 2, 2]), zero, true), isTrue);
      expect(walks.rises(ints([1, 2, 2]), BigInt.two, true), isFalse);
      expect(walks.rises(ints([1, 2, 2]), zero, false), isFalse);
    });

    test('appends in the order of the elements', () {
      expect(walks.doubled(ints([])), ints([]));
      expect(walks.doubled(ints([3, -1, 2])), ints([6, -2, 4]));
      expect(walks.joined(noNames), '');
      expect(walks.joined(strings(['a', 'b', 'c'])), 'abc');
    });

    test('returns from inside', () {
      final names = strings(['a', 'b', 'c']);
      expect(walks.has(noNames, 'a'), isFalse);
      expect(walks.has(names, 'a'), isTrue);
      expect(walks.has(names, 'b'), isTrue);
      expect(walks.has(names, 'c'), isTrue);
      expect(walks.has(names, 'd'), isFalse);
    });

    test('counts elements that it does not read', () {
      expect(walks.howMany<String>(noNames), zero);
      expect(walks.howMany<int>(ValueSeq<int>([4, 4, 4])), BigInt.from(3));
    });

    test('takes no argument for a ghost parameter', () {
      final BigInt Function(ValueSeq<String>) named = walks.named;
      expect(named(noNames), zero);
      expect(named(strings(['a', '', 'b', ''])), BigInt.two);
    });

    test('matches on the element', () {
      expect(walks.texts(noOptions), noNames);
      expect(
        walks.texts(options(['b', null, 'a', null, 'c'])),
        strings(['b', 'a', 'c']),
      );
    });

    test('matches on the element after a failed test', () {
      final some = options([null, 'a', 'b']);
      expect(walks.firstText(noOptions), '');
      expect(walks.firstText(options([null, null])), '');
      expect(walks.firstText(some), 'a');
      expect(walks.textUnless(noOptions, false), '');
      expect(walks.textUnless(some, false), 'a');
      expect(walks.textUnless(some, true), '');
    });

    test('leaves the sequence as it was', () {
      final values = ints([1, 2, 3]);
      final names = strings(['a', '', 'b']);
      walks.total(values);
      walks.spend(values, zero);
      walks.doubled(values);
      walks.lastNamed(names, '');
      walks.has(names, 'a');
      expect(values, ints([1, 2, 3]));
      expect(names, strings(['a', '', 'b']));
    });

    test('starts at the first element of a slice', () {
      final names = strings(['a', 'b', 'c']).sublist(1);
      expect(walks.joined(names), 'bc');
      expect(walks.has(names, 'a'), isFalse);
      expect(walks.howMany<String>(names), BigInt.two);
      expect(walks.total(ints([10, 20, 30]).sublist(1)), BigInt.from(50));
    });
  });

  group('a for-in loop of many steps', () {
    final count = BigInt.from(many);
    final ones = ints(List.filled(many, 1));
    final empties = strings([...List.filled(many, ''), 'a', 'b']);
    final nones = options([...List<String?>.filled(many, null), 'a', 'b']);

    test('over numbers', () {
      expect(walks.total(ones), count);
      expect(walks.spend(ones, count), zero);
      expect(walks.rises(ones, zero, true), isTrue);
      expect(walks.howMany<BigInt>(ones), count);
      final doubled = walks.doubled(ones);
      expect(doubled.length, many);
      expect(doubled[many - 1], BigInt.two);
    });

    test('over strings', () {
      expect(walks.lastNamed(empties, 'z'), 'b');
      expect(walks.has(empties, 'b'), isTrue);
      expect(walks.has(empties, 'c'), isFalse);
      expect(walks.joined(empties), 'ab');
      expect(walks.named(empties), BigInt.two);
    });

    test('over options', () {
      expect(walks.texts(nones), strings(['a', 'b']));
      expect(walks.firstText(nones), 'a');
      expect(walks.textUnless(nones, false), 'a');
      expect(walks.textUnless(nones, true), '');
    });
  });

  group('a loop that keeps the while form', () {
    final names = strings(['a', 'b', 'c']);

    test('because of what it does with the sequence', () {
      expect(walks.pairings(noNames), zero);
      expect(walks.pairings(names), BigInt.two);
      expect(walks.emptied(noNames), noNames);
      expect(walks.emptied(names), noNames);
      expect(walks.lengths(noNames), zero);
      expect(walks.lengths(names), BigInt.from(6));
      expect(walks.repeated(noNames, walks.Small(2)), zero);
      expect(walks.repeated(names, walks.Small(2)), BigInt.from(8));
      expect(walks.everyOther(noNames), noNames);
      expect(walks.everyOther(names), noNames);
      expect(
        walks.everyOther(strings(['a', 'b', 'c', 'd'])),
        strings(['a', 'c']),
      );
    });

    test('because of a variable or a type parameter named item', () {
      expect(walks.hasLet(noNames, 'c'), isFalse);
      expect(walks.hasLet(names, 'c'), isTrue);
      expect(walks.hasLet(names, 'd'), isFalse);
      expect(walks.hasAny(noNames, names), isFalse);
      expect(walks.hasAny(names, strings(['x', 'c'])), isTrue);
      expect(walks.hasAny(names, strings(['x'])), isFalse);
      final kept = ValueSet<String>(['a', 'b', 'c']);
      expect(walks.common(sets([]), kept), kept);
      expect(
        walks.common(
          sets([
            ['a', 'b'],
            ['b', 'c'],
          ]),
          kept,
        ),
        ValueSet<String>(['b']),
      );
      expect(walks.fallback(noNames, 'z'), 'z');
      expect(walks.fallback(names, 'z'), 'z');
      expect(walks.held(noOptions), zero);
      expect(walks.held(options(['a', null, 'b'])), BigInt.two);
      expect(walks.lastOr<int>(ValueSeq<int>([]), 7), 7);
      expect(walks.lastOr<int>(ValueSeq<int>([1, 2]), 7), 2);
    });

    test('because Dart would know the constructor of a variable', () {
      final some = options([null, 'a', 'b']);
      expect(walks.headText(noOptions), '');
      expect(walks.headText(some), 'a');
      expect(walks.textIf(noOptions, true), '');
      expect(walks.textIf(some, true), 'a');
      expect(walks.textIf(some, false), '');
      expect(walks.textWhen(noOptions), '');
      expect(walks.textWhen(some), 'a');
    });

    test('because the library has a function item', () {
      expect(marks.item('a'), 'a!');
      expect(marks.marked(noNames), '');
      expect(marks.marked(names), 'a!b!c!');
    });
  });
}
