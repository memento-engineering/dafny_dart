import 'package:dafny_values/dafny_values.dart';
import 'package:test/test.dart';

import '../cases/exports_extend/expected.dart' as exports;
import '../cases/ghost_members/expected.dart' as ghosts;
import '../cases/match_known_constructor/expected.dart' as matches;

void main() {
  final one = BigInt.one;

  test('a match after a test of the same value takes the right case', () {
    expect(matches.show(const matches.None()), 'none');
    expect(matches.show(const matches.Some(true)), 'yesyes');
    expect(matches.show(const matches.Some(false)), 'no');
    expect(matches.built(one), BigInt.two);
  });

  test('a switch statement whose last case covers the rest', () {
    expect(matches.label(const matches.Row('a', true)), 'a!a!');
    expect(matches.label(const matches.Row('a', false)), 'a');
    expect(matches.labelPair('a', true), 'a!a!');
    expect(matches.labelPair('a', false), 'a');
  });

  test('a switch statement over a record that Dart checks', () {
    expect(matches.both(matches.Some(one), true), BigInt.from(3));
    expect(matches.both(matches.Some(one), false), one);
    expect(matches.both(const matches.None(), true), BigInt.zero);
  });

  test('a test that tells Dart nothing leaves both cases alive', () {
    expect(matches.either(matches.Some(BigInt.from(7)), true), one);
    expect(matches.either(matches.Some(BigInt.from(7)), false), BigInt.from(7));
    expect(matches.either(const matches.None(), true), BigInt.two);
  });

  test('a variable that the Dart does not need', () {
    expect(matches.any(ValueSeq<matches.Row>.empty()), isEmpty);
    expect(
      matches.any(ValueSeq<matches.Row>([const matches.Row('a', true)])),
      ValueSet<bool>([true]),
    );
    expect(matches.dropped(const matches.Row('a', true)), isTrue);
  });

  test('extended export sets and ghost members change nothing', () {
    expect(exports.first('a'), 'a-');
    expect(exports.second('a'), 'a');
    expect(ghosts.isLarge(ghosts.Large(BigInt.from(11))), isTrue);
    expect(ghosts.isLarge(ghosts.Small(BigInt.from(10))), isFalse);
  });
}
